#!/usr/bin/env bash

set -Eeuo pipefail

PROJECT_ROOT=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
readonly PROJECT_ROOT
# shellcheck source=scripts/lib/common.sh
source "${PROJECT_ROOT}/scripts/lib/common.sh"

remove_dist=false
purge_cache=false
while (($# > 0)); do
  case "$1" in
    --dist) remove_dist=true ;;
    --purge-cache) purge_cache=true ;;
    *) die "Kullanım: ./clean.sh [--dist] [--purge-cache]" ;;
  esac
  shift
done

assert_project_root "${PROJECT_ROOT}"
require_linux_host
require_command lb live-build
cd "${PROJECT_ROOT}"

if [[ ${purge_cache} == true && ( -d cache || -e config/common || -d chroot || -d binary || -d .build ) ]]; then
  log "live-build çalışma durumu ve paket önbelleği temizleniyor."
  as_root lb clean --purge
elif [[ -e config/common || -d chroot || -d binary || -d .build ]]; then
  log "live-build çalışma durumu temizleniyor; paket önbelleği korunuyor."
  as_root lb clean
else
  log "Temizlenecek live-build çalışma durumu yok."
fi

for generated_config in binary bootstrap chroot common source; do
  generated_path="${PROJECT_ROOT}/config/${generated_config}"
  case "${generated_path}" in
    "${PROJECT_ROOT}"/config/*) ;;
    *) die "Güvenli olmayan temizleme hedefi: ${generated_path}" ;;
  esac
  [[ ! -e ${generated_path} ]] || as_root rm -f -- "${generated_path}"
done

for generated_file in \
  "${PROJECT_ROOT}/build.log" \
  "${PROJECT_ROOT}/OkanOS-amd64.hybrid.iso" \
  "${PROJECT_ROOT}/live-image-amd64.hybrid.iso"; do
  [[ ! -e ${generated_file} ]] || as_root rm -f -- "${generated_file}"
done

if [[ ${remove_dist} == true ]]; then
  log "Dağıtım çıktıları temizleniyor."
  for artifact in \
    "${PROJECT_ROOT}/dist/OkanOS-x86_64.iso" \
    "${PROJECT_ROOT}/dist/OkanOS-x86_64.iso.sha256" \
    "${PROJECT_ROOT}/dist/OkanOS-x86_64.iso.build-info"; do
    [[ ! -e ${artifact} ]] || as_root rm -f -- "${artifact}"
  done
fi

log "Temizlik tamamlandı."
