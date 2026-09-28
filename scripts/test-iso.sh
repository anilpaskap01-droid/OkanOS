#!/usr/bin/env bash

set -Eeuo pipefail
export LC_ALL=C

PROJECT_ROOT=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
readonly PROJECT_ROOT
# shellcheck source=scripts/lib/common.sh
source "${PROJECT_ROOT}/scripts/lib/common.sh"

iso_path=${1:-${PROJECT_ROOT}/dist/OkanOS-x86_64.iso}
if [[ ${iso_path} != /* ]]; then
  iso_path=$(CDPATH='' cd -- "$(dirname -- "${iso_path}")" && pwd -P)/$(basename -- "${iso_path}")
fi

[[ -f ${iso_path} ]] || die "ISO bulunamadı: ${iso_path}"
require_command xorriso xorriso
require_command sha256sum coreutils

log "ISO9660 ve El Torito yapısı inceleniyor."
el_torito_report=$(xorriso -indev "${iso_path}" -report_el_torito plain 2>&1)
printf '%s\n' "${el_torito_report}"

grep -Eq '^El Torito boot img .* BIOS ' <<<"${el_torito_report}" || \
  die "Legacy BIOS boot girdisi bulunamadı."
grep -Eq '^El Torito boot img .* UEFI ' <<<"${el_torito_report}" || \
  die "UEFI boot girdisi bulunamadı."

iso_listing=$(xorriso -indev "${iso_path}" -find /live -maxdepth 1 -type f -exec lsdl 2>&1)
grep -Fq 'filesystem.squashfs' <<<"${iso_listing}" || die "Live SquashFS bulunamadı."
grep -Eq '/live/vmlinuz|/live/vmlinuz-[^[:space:]]+' <<<"${iso_listing}" || die "Live kernel bulunamadı."
grep -Eq '/live/initrd|/live/initrd-[^[:space:]]+' <<<"${iso_listing}" || die "Live initrd bulunamadı."

checksum_file="${iso_path}.sha256"
if [[ -f ${checksum_file} ]]; then
  (
    cd "$(dirname -- "${iso_path}")"
    sha256sum --check "$(basename -- "${checksum_file}")"
  )
else
  warn "SHA-256 yan dosyası bulunamadı: ${checksum_file}"
fi

log "ISO yapısal doğrulaması başarılı. Gerçek boot testi hâlâ VM üzerinde yapılmalıdır."
