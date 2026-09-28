#!/usr/bin/env bash

set -Eeuo pipefail

PROJECT_ROOT=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
readonly PROJECT_ROOT
# shellcheck source=scripts/lib/common.sh
source "${PROJECT_ROOT}/scripts/lib/common.sh"
# shellcheck source=config/okanos.conf
source "${PROJECT_ROOT}/config/okanos.conf"

show_help() {
  cat <<'EOF'
Kullanım: ./build.sh [--check-only] [--no-clean]

  --check-only  Host bağımlılıklarını ve proje yapılandırmasını kontrol eder.
  --no-clean    Önceki live-build önbelleğini temizlemeden devam eder.
  -h, --help    Bu yardımı gösterir.
EOF
}

clean_first=true
check_only=false

while (($# > 0)); do
  case "$1" in
    --check-only)
      check_only=true
      ;;
    --no-clean)
      clean_first=false
      ;;
    -h|--help)
      show_help
      exit 0
      ;;
    *)
      die "Bilinmeyen seçenek: $1"
      ;;
  esac
  shift
done

trap 'die "Derleme ${BASH_LINENO[0]}. satır yakınında durdu. Ayrıntılar için build.log dosyasını inceleyin."' ERR

assert_project_root "${PROJECT_ROOT}"
require_linux_host
reject_windows_mounted_workspace "${PROJECT_ROOT}"

for dependency in \
  "lb:live-build" \
  "debootstrap:debootstrap" \
  "mksquashfs:squashfs-tools" \
  "xorriso:xorriso" \
  "grub-mkstandalone:grub-common" \
  "mformat:mtools" \
  "mkfs.fat:dosfstools" \
  "sha256sum:coreutils"; do
  require_command "${dependency%%:*}" "${dependency#*:}"
done

"${PROJECT_ROOT}/scripts/validate-config.sh"

if [[ ${check_only} == true ]]; then
  log "Host ve proje kontrolleri başarılı."
  exit 0
fi

cd "${PROJECT_ROOT}"

if [[ ${clean_first} == true ]]; then
  log "Önceki live-build durumu temizleniyor."
  if [[ -e config/common || -d chroot || -d binary || -d .build ]]; then
    as_root lb clean --purge
  fi
  for generated_config in binary bootstrap chroot common source; do
    if [[ -e "${PROJECT_ROOT}/config/${generated_config}" ]]; then
      as_root rm -f -- "${PROJECT_ROOT}/config/${generated_config}"
    fi
  done
fi

log "live-build yapılandırması üretiliyor."
./auto/config

log "${OKANOS_NAME} ${OKANOS_VERSION} ${OKANOS_CHANNEL} ISO derlemesi başladı."
log "Bu işlem ilk çalıştırmada paket indirmeleri nedeniyle uzun sürebilir."
as_root lb build 2>&1 | tee "${PROJECT_ROOT}/build.log"

expected_iso="${PROJECT_ROOT}/OkanOS-amd64.hybrid.iso"
if [[ ! -f ${expected_iso} ]]; then
  mapfile -t iso_candidates < <(find "${PROJECT_ROOT}" -maxdepth 1 -type f -name '*.iso' -print)
  if ((${#iso_candidates[@]} != 1)); then
    die "Tek bir live-build ISO çıktısı bekleniyordu; ${#iso_candidates[@]} adet bulundu."
  fi
  expected_iso=${iso_candidates[0]}
fi

readonly artifact_dir="${PROJECT_ROOT}/dist"
readonly artifact_iso="${artifact_dir}/OkanOS-x86_64.iso"
mkdir -p "${artifact_dir}"
as_root install -m 0644 -- "${expected_iso}" "${artifact_iso}"
as_root chown "$(owner_uid):$(owner_gid)" "${artifact_iso}"

(
  cd "${artifact_dir}"
  sha256sum "$(basename -- "${artifact_iso}")" > "$(basename -- "${artifact_iso}").sha256"
)

artifact_bytes=$(stat -c '%s' "${artifact_iso}")
artifact_hash=$(sha256sum "${artifact_iso}" | awk '{print $1}')
build_date=$(date --utc '+%Y-%m-%dT%H:%M:%SZ')

cat > "${artifact_iso}.build-info" <<EOF
name=${OKANOS_NAME}
version=${OKANOS_VERSION}
channel=${OKANOS_CHANNEL}
build=${OKANOS_BUILD}
architecture=${OKANOS_ARCH}
debian_codename=${DEBIAN_CODENAME}
built_at=${build_date}
size_bytes=${artifact_bytes}
sha256=${artifact_hash}
EOF

log "ISO üretildi: ${artifact_iso}"
log "Boyut: ${artifact_bytes} bayt"
log "SHA256: ${artifact_hash}"
log "Build tarihi (UTC): ${build_date}"
log "Sonraki adım: ./scripts/test-iso.sh '${artifact_iso}'"
