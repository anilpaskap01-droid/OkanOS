#!/usr/bin/env python3

from __future__ import annotations

import argparse
import concurrent.futures
import lzma
import re
import sys
import urllib.request
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DEFAULT_PACKAGE_LIST = ROOT / "config/package-lists/okanos-base.list.chroot"
COMPONENTS = ("main", "contrib", "non-free-firmware")
PACKAGE_PATTERN = re.compile(r"^Package: (\S+)$", re.MULTILINE)


def requested_packages(package_list: Path) -> set[str]:
    packages: set[str] = set()
    for source_line in package_list.read_text(encoding="utf-8").splitlines():
        package = source_line.split("#", maxsplit=1)[0].strip()
        if package:
            packages.add(package)
    return packages


def fetch_component(mirror: str, distribution: str, component: str, architecture: str) -> set[str]:
    url = f"{mirror.rstrip('/')}/dists/{distribution}/{component}/binary-{architecture}/Packages.xz"
    request = urllib.request.Request(url, headers={"User-Agent": "OkanOS-package-check/0.1"})
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            compressed = response.read()
    except Exception as error:
        raise RuntimeError(f"{component} paket indeksi indirilemedi: {url}: {error}") from error

    try:
        package_text = lzma.decompress(compressed).decode("utf-8")
    except (lzma.LZMAError, UnicodeDecodeError) as error:
        raise RuntimeError(f"{component} paket indeksi açılamadı: {error}") from error
    return set(PACKAGE_PATTERN.findall(package_text))


def parse_arguments() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="OkanOS paketlerinin Debian arşivindeki varlığını denetler.")
    parser.add_argument("--distribution", default="trixie")
    parser.add_argument("--architecture", default="amd64")
    parser.add_argument("--mirror", default="https://deb.debian.org/debian")
    parser.add_argument("--package-list", type=Path, default=DEFAULT_PACKAGE_LIST)
    return parser.parse_args()


def main() -> int:
    arguments = parse_arguments()
    packages = requested_packages(arguments.package_list)
    available: set[str] = set()

    print(
        f"[OkanOS] Debian {arguments.distribution}/{arguments.architecture} paket indeksleri denetleniyor.",
        flush=True,
    )
    with concurrent.futures.ThreadPoolExecutor(max_workers=len(COMPONENTS)) as executor:
        futures = {
            executor.submit(
                fetch_component,
                arguments.mirror,
                arguments.distribution,
                component,
                arguments.architecture,
            ): component
            for component in COMPONENTS
        }
        try:
            for future in concurrent.futures.as_completed(futures):
                component = futures[future]
                component_packages = future.result()
                available.update(component_packages)
                print(f"[OkanOS] {component}: {len(component_packages)} paket adı okundu.")
        except RuntimeError as error:
            print(f"[OkanOS] HATA: {error}", file=sys.stderr)
            return 2

    missing = sorted(packages.difference(available))
    if missing:
        print("[OkanOS] HATA: Arşivde bulunamayan paketler:", file=sys.stderr)
        for package in missing:
            print(f"  - {package}", file=sys.stderr)
        return 1

    print(f"[OkanOS] {len(packages)} seçili paketin tamamı Debian arşivinde bulundu.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
