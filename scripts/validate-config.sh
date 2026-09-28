#!/usr/bin/env bash

set -Eeuo pipefail

PROJECT_ROOT=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
readonly PROJECT_ROOT
# shellcheck source=scripts/lib/common.sh
source "${PROJECT_ROOT}/scripts/lib/common.sh"
# shellcheck source=config/okanos.conf
source "${PROJECT_ROOT}/config/okanos.conf"

assert_project_root "${PROJECT_ROOT}"

required_paths=(
  auto/config
  config/okanos.conf
  config/package-lists/okanos-base.list.chroot
  config/includes.chroot/etc/os-release
  config/includes.chroot/etc/live/config.conf.d/okanos.conf
  config/hooks/live/0100-okanos-baseline.hook.chroot
  config/hooks/live/0900-okanos-boot-branding.hook.binary
)

for relative_path in "${required_paths[@]}"; do
  [[ -f "${PROJECT_ROOT}/${relative_path}" ]] || die "Gerekli dosya eksik: ${relative_path}"
done

grep -Eq '^OKANOS_VERSION="[0-9]+\.[0-9]+"$' "${PROJECT_ROOT}/config/okanos.conf" || \
  die "OKANOS_VERSION geçerli değil."
grep -Fq -- '--distribution trixie' "${PROJECT_ROOT}/auto/config" || \
  die "Debian dağıtımı trixie olarak sabitlenmemiş."
grep -Fq -- '--architecture amd64' "${PROJECT_ROOT}/auto/config" || \
  die "ISO mimarisi amd64 değil."
grep -Fq -- '--bootloaders "grub-pc grub-efi"' "${PROJECT_ROOT}/auto/config" || \
  die "BIOS ve UEFI GRUB birlikte yapılandırılmamış."
grep -Fq -- '--uefi-secure-boot disable' "${PROJECT_ROOT}/auto/config" || \
  die "AŞAMA 1 Secure Boot politikası açık değil."

package_list="${PROJECT_ROOT}/config/package-lists/okanos-base.list.chroot"
duplicates=$(sed -e 's/[[:space:]]*#.*$//' -e '/^[[:space:]]*$/d' "${package_list}" | sort | uniq -d)
[[ -z ${duplicates} ]] || die "Paket listesinde tekrar var: ${duplicates}"

for required_package in live-boot live-config linux-image-amd64 sudo network-manager ufw; do
  grep -Eq "^${required_package}$" "${package_list}" || die "Gerekli paket eksik: ${required_package}"
done

if grep -RInE 'example\.invalid|PLACEHOLDER|FIXME|TODO' \
  --exclude='validate-config.sh' \
  "${PROJECT_ROOT}/auto" \
  "${PROJECT_ROOT}/config" \
  "${PROJECT_ROOT}/scripts" \
  "${PROJECT_ROOT}/build.sh" \
  "${PROJECT_ROOT}/clean.sh"; then
  die "Üretim yapılandırmasında geçersiz yer tutucu bulundu."
fi

log "Proje yapılandırması doğrulandı: ${OKANOS_NAME} ${OKANOS_VERSION} build ${OKANOS_BUILD}."
