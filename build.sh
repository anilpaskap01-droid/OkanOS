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
Kullanım: ./build.sh [--check-only] [--no-clean] [--keep-work] [--output-dir DİZİN]

  --check-only  Host bağımlılıklarını ve proje yapılandırmasını kontrol eder.
  --no-clean    Derleme öncesinde mevcut çalışma aşamalarını korur.
  --keep-work   Başarılı derlemeden sonra chroot/binary çalışma alanını korur.
  --output-dir  ISO ve yan dosyaları belirtilen dizine yazar.
  -h, --help    Bu yardımı gösterir.
EOF
}

clean_first=true
clean_after=true
check_only=false
output_dir="${PROJECT_ROOT}/dist"

while (($# > 0)); do
  case "$1" in
    --check-only)
      check_only=true
      ;;
    --no-clean)
      clean_first=false
      ;;
    --keep-work)
      clean_after=false
      ;;
    --output-dir)
      (($# >= 2)) || die "--output-dir için bir dizin gerekli."
      output_dir=$2
      shift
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
  "sha256sum:coreutils" \
  "taskset:util-linux"; do
  require_command "${dependency%%:*}" "${dependency#*:}"
done

"${PROJECT_ROOT}/scripts/validate-config.sh"

if [[ ${check_only} == true ]]; then
  log "Host ve proje kontrolleri başarılı."
  exit 0
fi

cd "${PROJECT_ROOT}"

remove_generated_config() {
  local generated_config
  for generated_config in binary bootstrap chroot common source; do
    if [[ -e "${PROJECT_ROOT}/config/${generated_config}" ]]; then
      as_root rm -f -- "${PROJECT_ROOT}/config/${generated_config}"
    fi
  done
}

if [[ ${clean_first} == true ]]; then
  log "Önceki live-build çalışma alanı temizleniyor; paket önbelleği korunuyor."
  if [[ -e config/common || -d chroot || -d binary || -d .build ]]; then
    as_root lb clean
  fi
  remove_generated_config
fi

log "live-build yapılandırması üretiliyor."
./auto/config

log "${OKANOS_NAME} ${OKANOS_VERSION} ${OKANOS_CHANNEL} ISO derlemesi başladı."
log "Bu işlem ilk çalıştırmada paket indirmeleri nedeniyle uzun sürebilir."

# mksquashfs otherwise consumes every logical CPU and can make the Windows
# host unresponsive. Keep builds background-friendly while allowing an
# explicit override for dedicated build machines.
available_build_cpus=$(nproc)
build_cpu_limit=${GUBIOS_BUILD_CPUS:-4}
[[ ${build_cpu_limit} =~ ^[1-9][0-9]*$ ]] || \
  die "GUBIOS_BUILD_CPUS pozitif bir tam sayı olmalıdır."
if ((build_cpu_limit > available_build_cpus)); then
  build_cpu_limit=${available_build_cpus}
fi
build_cpu_list="0-$((build_cpu_limit - 1))"
log "Host akıcılığı için derleme ${build_cpu_limit}/${available_build_cpus} CPU ile sınırlandı."
as_root taskset --cpu-list "${build_cpu_list}" nice -n 15 lb build 2>&1 | \
  tee "${PROJECT_ROOT}/build.log"

expected_iso="${PROJECT_ROOT}/OkanOS-amd64.hybrid.iso"
if [[ ! -f ${expected_iso} ]]; then
  mapfile -t iso_candidates < <(find "${PROJECT_ROOT}" -maxdepth 1 -type f -name '*.iso' -print)
  if ((${#iso_candidates[@]} != 1)); then
    die "Tek bir live-build ISO çıktısı bekleniyordu; ${#iso_candidates[@]} adet bulundu."
  fi
  expected_iso=${iso_candidates[0]}
fi

mkdir -p "${output_dir}"
artifact_dir=$(CDPATH='' cd -- "${output_dir}" && pwd -P)
readonly artifact_dir
readonly artifact_iso="${artifact_dir}/OkanOS-x86_64.iso"
readonly artifact_tmp="${artifact_iso}.tmp"
readonly checksum_tmp="${artifact_iso}.sha256.tmp"
readonly build_info_tmp="${artifact_iso}.build-info.tmp"

cleanup_artifact_temps() {
  rm -f -- "${artifact_tmp}" "${checksum_tmp}" "${build_info_tmp}"
}
trap cleanup_artifact_temps EXIT

rm -f -- "${artifact_tmp}" "${checksum_tmp}" "${build_info_tmp}"
as_root mv -f -- "${expected_iso}" "${artifact_tmp}"
as_root chmod 0644 "${artifact_tmp}"
as_root chown "$(owner_uid):$(owner_gid)" "${artifact_tmp}" 2>/dev/null || \
  warn "Çıktı sahipliği değiştirilemedi; hedef dosya sistemi bunu desteklemiyor olabilir."

artifact_bytes=$(stat -c '%s' "${artifact_tmp}")
artifact_hash=$(sha256sum "${artifact_tmp}" | awk '{print $1}')
build_date=$(date --utc '+%Y-%m-%dT%H:%M:%SZ')

printf '%s  %s\n' "${artifact_hash}" "$(basename -- "${artifact_iso}")" > "${checksum_tmp}"

cat > "${build_info_tmp}" <<EOF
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

mv -f -- "${checksum_tmp}" "${artifact_iso}.sha256"
mv -f -- "${build_info_tmp}" "${artifact_iso}.build-info"
mv -f -- "${artifact_tmp}" "${artifact_iso}"

if [[ ${clean_after} == true ]]; then
  log "Başarılı derleme çalışma alanı temizleniyor; indirilen paket önbelleği korunuyor."
  as_root lb clean
  remove_generated_config
fi

log "ISO üretildi: ${artifact_iso}"
log "Boyut: ${artifact_bytes} bayt"
log "SHA256: ${artifact_hash}"
log "Build tarihi (UTC): ${build_date}"
log "Sonraki adım: ./scripts/test-iso.sh '${artifact_iso}'"
