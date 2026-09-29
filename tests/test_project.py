from __future__ import annotations

import re
import subprocess
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def read(relative_path: str) -> str:
    return (ROOT / relative_path).read_text(encoding="utf-8")


def active_lines(relative_path: str) -> list[str]:
    lines = []
    for source_line in read(relative_path).splitlines():
        line = source_line.split("#", maxsplit=1)[0].strip()
        if line:
            lines.append(line)
    return lines


def shell_files() -> list[Path]:
    candidates = [ROOT / "build.sh", ROOT / "clean.sh", ROOT / "run-vm.sh", ROOT / "auto/config"]
    candidates.extend((ROOT / "scripts").rglob("*.sh"))
    candidates.extend((ROOT / "config/hooks").rglob("*.hook.*"))
    candidates.extend((ROOT / "config/includes.chroot/usr/local/bin").rglob("*"))
    candidates.extend((ROOT / "config/includes.chroot/usr/local/sbin").rglob("*"))
    return sorted(set(candidates))


class ProjectLayoutTests(unittest.TestCase):
    def test_required_files_exist(self) -> None:
        required = [
            ".okanos-root",
            "README.md",
            "LICENSE",
            "auto/config",
            "config/okanos.conf",
            "config/package-lists/okanos-base.list.chroot",
            "config/package-lists/okanos-desktop.list.chroot",
            "config/includes.chroot/etc/environment",
            "config/includes.chroot/etc/os-release",
            "config/includes.chroot/etc/sddm.conf.d/okanos.conf",
            "config/includes.chroot/usr/share/xsessions/okanos-plasma.desktop",
            "config/includes.chroot/etc/skel/.config/kwinrc",
            "config/includes.chroot/etc/skel/.config/baloofilerc",
            "config/includes.chroot/etc/sysctl.d/90-gubios-network.conf",
            "config/includes.chroot/etc/systemd/system/clamav-freshclam.service.d/gubios-live.conf",
            "config/includes.chroot/usr/local/bin/gubios-network-doctor",
            "config/includes.chroot/usr/local/bin/gubios-phone-link",
            "config/includes.chroot/usr/share/applications/gubios-antivirus.desktop",
            "config/includes.chroot/usr/share/applications/gubios-network-doctor.desktop",
            "config/includes.chroot/usr/share/applications/gubios-phone-link.desktop",
            "config/hooks/live/0100-okanos-baseline.hook.chroot",
            "config/hooks/live/0200-okanos-desktop.hook.chroot",
            "config/hooks/live/0300-gubios-plymouth.hook.chroot",
            "config/hooks/live/0990-okanos-image-cleanup.hook.chroot",
            "config/hooks/live/0900-okanos-boot-branding.hook.binary",
            "config/rootfs/excludes",
            "config/includes.chroot/usr/share/wallpapers/OkanOS/contents/images/1920x1080.svg",
            "scripts/test-iso.sh",
            "scripts/check-packages.py",
            "scripts/run-virtualbox.ps1",
        ]
        missing = [path for path in required if not (ROOT / path).is_file()]
        self.assertEqual([], missing)

    def test_shell_files_use_lf_and_have_shebangs(self) -> None:
        for path in shell_files():
            with self.subTest(path=path.relative_to(ROOT)):
                data = path.read_bytes()
                self.assertNotIn(b"\r\n", data)
                self.assertTrue(data.startswith((b"#!/bin/sh\n", b"#!/usr/bin/env bash\n")))

    def test_python_sources_compile(self) -> None:
        for path in sorted((ROOT / "scripts").rglob("*.py")) + sorted((ROOT / "tests").rglob("*.py")):
            with self.subTest(path=path.relative_to(ROOT)):
                source = path.read_text(encoding="utf-8")
                compile(source, str(path), "exec")

    def test_powershell_files_use_utf8_bom_and_crlf(self) -> None:
        for path in sorted(ROOT.rglob("*.ps1")):
            with self.subTest(path=path.relative_to(ROOT)):
                data = path.read_bytes()
                self.assertTrue(data.startswith(b"\xef\xbb\xbf"))
                body = data[3:]
                self.assertNotIn(b"\n", body.replace(b"\r\n", b""))

    def test_git_executable_bits(self) -> None:
        result = subprocess.run(
            ["git", "ls-files", "--stage"],
            cwd=ROOT,
            check=True,
            capture_output=True,
            text=True,
        )
        modes = {}
        for line in result.stdout.splitlines():
            metadata, path = line.split("\t", maxsplit=1)
            modes[path] = metadata.split()[0]
        for path in shell_files():
            relative = path.relative_to(ROOT).as_posix()
            # live-build adds its own untracked hooks below config/hooks while
            # assembling an image. Only repository-owned scripts have a Git
            # executable bit that this test can meaningfully validate.
            if relative not in modes:
                continue
            with self.subTest(path=relative):
                self.assertEqual("100755", modes[relative])


class LiveBuildConfigurationTests(unittest.TestCase):
    def test_boot_architecture_and_distribution(self) -> None:
        config = read("auto/config")
        self.assertIn("--architecture amd64", config)
        self.assertIn("--distribution trixie", config)
        self.assertIn('--bootloaders "grub-pc grub-efi"', config)
        self.assertIn("--binary-image iso-hybrid", config)
        self.assertIn("--uefi-secure-boot disable", config)
        self.assertRegex(config, r"(?m)^\s*--apt-recommends false \\\s*$")
        self.assertRegex(config, r"(?m)^\s*--apt-indices false \\\s*$")
        self.assertRegex(config, r"(?m)^\s*--firmware-chroot false \\\s*$")
        self.assertRegex(config, r"(?m)^\s*--cache-packages true \\\s*$")

    def test_base_packages_are_unique_and_complete(self) -> None:
        package_lines = read("config/package-lists/okanos-base.list.chroot").splitlines()
        packages = [line.split("#", maxsplit=1)[0].strip() for line in package_lines]
        packages = [package for package in packages if package]
        self.assertEqual(len(packages), len(set(packages)))
        required = {
            "live-boot",
            "live-config",
            "live-config-systemd",
            "linux-image-amd64",
            "sudo",
            "user-setup",
            "network-manager",
            "ufw",
            "firmware-atheros",
            "firmware-brcm80211",
            "firmware-iwlwifi",
            "firmware-mediatek",
            "firmware-realtek",
            "plymouth",
            "plymouth-themes",
            "plymouth-label",
            "ethtool",
            "irqbalance",
            "apparmor",
            "apparmor-utils",
            "clamav",
            "clamav-freshclam",
        }
        self.assertEqual(set(), required.difference(packages))

    def test_desktop_packages_and_graphical_login(self) -> None:
        package_lines = read("config/package-lists/okanos-desktop.list.chroot").splitlines()
        packages = [line.split("#", maxsplit=1)[0].strip() for line in package_lines]
        packages = [package for package in packages if package]
        self.assertEqual(len(packages), len(set(packages)))
        required = {
            "kde-plasma-desktop",
            "kwin-x11",
            "sddm",
            "xserver-xorg",
            "plasma-nm",
            "firefox-esr",
            "gwenview",
            "konsole",
            "kwrite",
            "systemsettings",
            "clamtk",
            "kdeconnect",
            "python3",
            "python3-pil",
            "python3-pyqt6",
            "python3-qrcode",
        }
        self.assertEqual(set(), required.difference(packages))

        sddm_config = read("config/includes.chroot/etc/sddm.conf.d/okanos.conf")
        desktop_hook = read("config/hooks/live/0200-okanos-desktop.hook.chroot")
        self.assertIn("User=okanos", sddm_config)
        self.assertIn("Session=okanos-plasma.desktop", sddm_config)
        self.assertIn("systemctl set-default graphical.target", desktop_hook)
        self.assertIn("systemctl enable sddm.service", desktop_hook)

        plymouth_hook = read("config/hooks/live/0300-gubios-plymouth.hook.chroot")
        self.assertIn("plymouth-set-default-theme --rebuild-initrd gubios", plymouth_hook)
        plymouth_theme = read(
            "config/includes.chroot/usr/share/plymouth/themes/gubios/gubios.plymouth"
        )
        self.assertIn("ModuleName=script", plymouth_theme)
        self.assertIn("ScriptFile=/usr/share/plymouth/themes/gubios/gubios.script", plymouth_theme)
        plymouth_script = read(
            "config/includes.chroot/usr/share/plymouth/themes/gubios/gubios.script"
        )
        self.assertIn('Image.Text("Gubios"', plymouth_script)

        x11_session = read("config/includes.chroot/usr/share/xsessions/okanos-plasma.desktop")
        self.assertIn("Exec=/usr/bin/startplasma-x11", x11_session)

        sddm_drop_in = read(
            "config/includes.chroot/etc/systemd/system/sddm.service.d/okanos-live.conf"
        )
        self.assertIn("After=live-config.service", sddm_drop_in)
        self.assertIn("ExecStartPre=/usr/local/sbin/okanos-configure-sddm", sddm_drop_in)

        kwin_config = read("config/includes.chroot/etc/skel/.config/kwinrc")
        self.assertIn("[Compositing]", kwin_config)
        self.assertIn("Enabled=true", kwin_config)

        desktop_environment = read("config/includes.chroot/etc/environment")
        self.assertNotIn("QT_QUICK_BACKEND=software", desktop_environment)

        baloo_config = read("config/includes.chroot/etc/skel/.config/baloofilerc")
        self.assertIn("Indexing-Enabled=false", baloo_config)

    def test_network_and_antivirus_baseline(self) -> None:
        sysctl = read("config/includes.chroot/etc/sysctl.d/90-gubios-network.conf")
        self.assertIn("net.core.default_qdisc=fq_codel", sysctl)
        self.assertIn("net.ipv4.tcp_mtu_probing=1", sysctl)

        baseline_hook = read("config/hooks/live/0100-okanos-baseline.hook.chroot")
        self.assertIn("systemctl enable irqbalance.service", baseline_hook)
        self.assertIn("systemctl enable apparmor.service", baseline_hook)
        self.assertIn("systemctl enable clamav-freshclam.service", baseline_hook)

        freshclam_override = read(
            "config/includes.chroot/etc/systemd/system/clamav-freshclam.service.d/gubios-live.conf"
        )
        self.assertIn("ConditionPathExists=!/run/live/medium", freshclam_override)

        network_doctor = read("config/includes.chroot/usr/local/bin/gubios-network-doctor")
        self.assertIn('ethtool "${interface}"', network_doctor)
        self.assertIn("ip -s link show", network_doctor)

        antivirus_launcher = read(
            "config/includes.chroot/usr/share/applications/gubios-antivirus.desktop"
        )
        self.assertIn("Exec=clamtk", antivirus_launcher)

    def test_phone_link_integration(self) -> None:
        phone_link = read("config/includes.chroot/usr/local/bin/gubios-phone-link")
        self.assertIn("ThreadingHTTPServer", phone_link)
        self.assertIn("kdeconnect-cli", phone_link)
        self.assertIn("kdeconnect-app", phone_link)
        self.assertIn("qrcode.make", phone_link)

        baseline_hook = read("config/hooks/live/0100-okanos-baseline.hook.chroot")
        self.assertIn("ufw allow 1714:1764/tcp", baseline_hook)
        self.assertIn("ufw allow 1714:1764/udp", baseline_hook)
        self.assertIn("ufw allow 37599/tcp", baseline_hook)

        desktop_entry = read(
            "config/includes.chroot/usr/share/applications/gubios-phone-link.desktop"
        )
        self.assertIn("Name=Telefon Bağlantısı", desktop_entry)
        self.assertIn("Exec=/usr/local/bin/gubios-phone-link", desktop_entry)

    def test_image_size_optimizations(self) -> None:
        excludes = active_lines("config/rootfs/excludes")
        self.assertIn("boot/initrd.img-*", excludes)
        self.assertIn("boot/vmlinuz-*", excludes)

        cleanup_hook = read("config/hooks/live/0990-okanos-image-cleanup.hook.chroot")
        self.assertIn("rm -rf /var/lib/apt/lists/*", cleanup_hook)
        self.assertIn("apt-get clean", cleanup_hook)

        build_script = read("build.sh")
        self.assertNotIn("lb clean --purge", build_script)
        self.assertIn('as_root mv -f -- "${expected_iso}" "${artifact_tmp}"', build_script)
        self.assertEqual(1, build_script.count('artifact_hash=$(sha256sum'))
        self.assertIn("GUBIOS_BUILD_CPUS", build_script)
        self.assertIn('taskset --cpu-list "${build_cpu_list}"', build_script)

        boot_hook = read("config/hooks/live/0900-okanos-boot-branding.hook.binary")
        self.assertIn("boot/grub/fonts/unicode.pf2", boot_hook)
        self.assertIn("../cache/packages.binary/grub-common_*.deb", boot_hook)
        self.assertIn("dpkg-deb -x", boot_hook)
        self.assertIn("set timeout=5", boot_hook)

    def test_vm_and_iso_guards(self) -> None:
        vm_script = read("run-vm.sh")
        self.assertIn("qemu-system-gui", read("scripts/install-build-deps.sh"))
        self.assertIn("--accel auto|kvm|tcg", vm_script)
        self.assertIn("-boot once=d,menu=on", vm_script)
        self.assertNotIn("-m 8192", vm_script)

        iso_test = read("scripts/test-iso.sh")
        self.assertIn("^El Torito boot img .* BIOS ", iso_test)
        self.assertIn("^El Torito boot img .* UEFI ", iso_test)
        self.assertNotIn("BIOS|0x00", iso_test)

    def test_release_metadata_is_consistent(self) -> None:
        release_config = read("config/okanos.conf")
        os_release = read("config/includes.chroot/etc/os-release")
        image_release = read("config/includes.chroot/etc/okanos-release")

        version_match = re.search(r'^OKANOS_VERSION="([^"]+)"$', release_config, re.MULTILINE)
        build_match = re.search(r'^OKANOS_BUILD="([^"]+)"$', release_config, re.MULTILINE)
        self.assertIsNotNone(version_match)
        self.assertIsNotNone(build_match)
        version = version_match.group(1)
        build = build_match.group(1)
        self.assertIn(f'VERSION_ID="{version}"', os_release)
        self.assertIn(f'BUILD_ID="{build}"', os_release)
        self.assertIn(f'VERSION="{version}"', image_release)
        self.assertIn(f'BUILD="{build}"', image_release)

    def test_no_unresolved_markers_in_production_config(self) -> None:
        forbidden = re.compile(r"example\.invalid|PLACEHOLDER|FIXME|TODO")
        roots = [ROOT / "auto", ROOT / "config", ROOT / "scripts"]
        offenders = []
        for search_root in roots:
            for path in search_root.rglob("*"):
                if path.name == "validate-config.sh":
                    continue
                if path.is_file() and forbidden.search(path.read_text(encoding="utf-8")):
                    offenders.append(path.relative_to(ROOT).as_posix())
        self.assertEqual([], offenders)


if __name__ == "__main__":
    unittest.main(verbosity=2)
