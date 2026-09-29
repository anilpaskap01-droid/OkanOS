#!/usr/bin/env bash

set -Eeuo pipefail

PROJECT_ROOT=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
readonly PROJECT_ROOT
# shellcheck source=scripts/lib/common.sh
source "${PROJECT_ROOT}/scripts/lib/common.sh"

hypervisor=qemu
firmware=uefi
iso_path=''
memory_mib=''
cpu_count=''
accel=auto
headless=false
snapshot=false
enable_3d=false

show_help() {
  cat <<'EOF'
Kullanım: ./run-vm.sh [SEÇENEKLER] [ISO]

  --qemu | --virtualbox  Sanallaştırıcıyı seçer (varsayılan: qemu).
  --uefi | --bios       Firmware türünü seçer (varsayılan: uefi).
  --memory MiB          Konuk belleğini belirler (varsayılan: hosta göre).
  --cpus SAYI           Konuk CPU sayısını belirler (varsayılan: hosta göre).
  --accel auto|kvm|tcg  QEMU hızlandırmasını seçer (varsayılan: auto).
  --3d                  QEMU GTK/VirGL 3B hızlandırmasını etkinleştirir.
  --headless            Grafik pencere yerine seri konsol kullanır.
  --snapshot            QEMU disk değişikliklerini geçici tutar.
  -h, --help            Bu yardımı gösterir.

VM diskleri firmware türüne göre .vm/ altında ayrı tutulur.
EOF
}

require_value() {
  local option=$1
  local value=${2:-}
  [[ -n ${value} ]] || die "${option} için bir değer gerekli."
}

while (($# > 0)); do
  case "$1" in
    --qemu) hypervisor=qemu ;;
    --virtualbox) hypervisor=virtualbox ;;
    --uefi) firmware=uefi ;;
    --bios) firmware=bios ;;
    --memory)
      require_value "$1" "${2:-}"
      memory_mib=$2
      shift
      ;;
    --memory=*) memory_mib=${1#*=} ;;
    --cpus)
      require_value "$1" "${2:-}"
      cpu_count=$2
      shift
      ;;
    --cpus=*) cpu_count=${1#*=} ;;
    --accel)
      require_value "$1" "${2:-}"
      accel=$2
      shift
      ;;
    --accel=*) accel=${1#*=} ;;
    --3d) enable_3d=true ;;
    --headless) headless=true ;;
    --snapshot) snapshot=true ;;
    -h|--help)
      show_help
      exit 0
      ;;
    --*) die "Bilinmeyen seçenek: $1" ;;
    *)
      [[ -z ${iso_path} ]] || die "Birden fazla ISO yolu verildi: ${iso_path}, $1"
      iso_path=$1
      ;;
  esac
  shift
done

case "${accel}" in
  auto|kvm|tcg) ;;
  *) die "Geçersiz --accel değeri: ${accel}. auto, kvm veya tcg kullanın." ;;
esac

iso_path=${iso_path:-${PROJECT_ROOT}/dist/OkanOS-x86_64.iso}
if [[ ${iso_path} != /* ]]; then
  iso_path="${PROJECT_ROOT}/${iso_path}"
fi
[[ -f ${iso_path} ]] || die "ISO bulunamadı: ${iso_path}"

require_linux_host
host_cpus=$(nproc)
host_memory_mib=$(awk '/^MemTotal:/ { print int($2 / 1024) }' /proc/meminfo)

selected_accel=${accel}
if [[ ${hypervisor} == qemu ]]; then
  if [[ ${selected_accel} == auto ]]; then
    if [[ -r /dev/kvm && -w /dev/kvm ]]; then
      selected_accel=kvm
    else
      selected_accel=tcg
      if [[ -e /dev/kvm ]]; then
        warn "/dev/kvm var ancak kullanıcı erişemiyor; yavaş TCG kullanılacak. './scripts/install-build-deps.sh --with-qemu' sonrası WSL oturumunu yeniden başlatın."
      else
        warn "KVM aygıtı yok; yavaş TCG kullanılacak."
      fi
    fi
  elif [[ ${selected_accel} == kvm && ! ( -r /dev/kvm && -w /dev/kvm ) ]]; then
    die "KVM istendi ancak /dev/kvm erişilebilir değil. Kullanıcıyı kvm grubuna ekleyip oturumu yeniden başlatın."
  fi
fi

if [[ -z ${cpu_count} ]]; then
  cpu_count=$host_cpus
  ((cpu_count > 4)) && cpu_count=4
  # Keep the Windows/WSL host responsive while Plasma is running. Users who
  # have more headroom can still opt into additional vCPUs explicitly.
  if [[ ${hypervisor} == qemu && ${host_memory_mib} -lt 12288 && ${cpu_count} -gt 2 ]]; then
    cpu_count=2
  fi
  if [[ ${hypervisor} == qemu && ${selected_accel} == tcg && ${cpu_count} -gt 2 ]]; then
    cpu_count=2
  fi
fi

if [[ -z ${memory_mib} ]]; then
  if ((host_memory_mib >= 7168)); then
    memory_mib=3072
  elif ((host_memory_mib >= 5120)); then
    memory_mib=2560
  elif ((host_memory_mib >= 3072)); then
    memory_mib=2048
  else
    memory_mib=1536
  fi
fi

[[ ${cpu_count} =~ ^[1-9][0-9]*$ ]] || die "CPU sayısı pozitif bir tam sayı olmalı: ${cpu_count}"
[[ ${memory_mib} =~ ^[1-9][0-9]*$ ]] || die "Bellek MiB cinsinden pozitif bir tam sayı olmalı: ${memory_mib}"
((memory_mib >= 1024)) || die "Plasma için en az 1024 MiB bellek gerekli."
((cpu_count <= host_cpus)) || warn "Konuk CPU sayısı host CPU sayısından büyük: ${cpu_count} > ${host_cpus}"
((memory_mib < host_memory_mib)) || warn "Konuk belleği hostun kullanılabilir WSL belleğine çok yakın: ${memory_mib} MiB"

if [[ ${hypervisor} == virtualbox ]]; then
  [[ ${snapshot} == false ]] || die "--snapshot yalnızca QEMU ile desteklenir."
  [[ ${enable_3d} == false ]] || warn "VirtualBox 3B hızlandırması zaten varsayılan olarak etkinleştirilir."
  require_command powershell.exe powershell.exe
  require_command wslpath wsl
  windows_iso=$(wslpath -w "${iso_path}")
  windows_script=$(wslpath -w "${PROJECT_ROOT}/scripts/run-virtualbox.ps1")
  powershell_args=(
    -NoProfile
    -ExecutionPolicy Bypass
    -File "${windows_script}"
    -IsoPath "${windows_iso}"
    -Firmware "${firmware}"
    -MemoryMB "${memory_mib}"
    -CpuCount "${cpu_count}"
  )
  [[ ${headless} == false ]] || powershell_args+=(-Headless)
  powershell.exe "${powershell_args[@]}"
  exit 0
fi

require_command qemu-system-x86_64 qemu-system-x86
require_command qemu-img qemu-utils

display_args=()
video_device=virtio-vga
if [[ ${headless} == true ]]; then
  display_args=(-display none -serial mon:stdio)
elif [[ -z ${DISPLAY:-} && -z ${WAYLAND_DISPLAY:-} ]]; then
  die "Grafik oturumu bulunamadı. WSLg kullanın veya --headless seçeneğini verin."
elif ! qemu-system-x86_64 -display help 2>&1 | grep -Eq '(^|[[:space:]])gtk([[:space:]]|$)'; then
  die "QEMU GTK görüntü desteği yok. './scripts/install-build-deps.sh --with-qemu' ile qemu-system-gui kurun."
else
  display_args=(-display gtk)
fi

if [[ ${enable_3d} == true ]]; then
  [[ ${headless} == false ]] || die "--3d ve --headless birlikte kullanılamaz."
  qemu-system-x86_64 -device help 2>&1 | grep -Fq 'virtio-vga-gl' || \
    die "Bu QEMU kurulumu virtio-vga-gl aygıtını desteklemiyor."
  video_device=virtio-vga-gl
  display_args=(-display 'gtk,gl=on')
fi

accel_args=(-accel 'tcg,thread=multi')
cpu_model=max
if [[ ${selected_accel} == kvm ]]; then
  accel_args=(-accel kvm)
  cpu_model=host
fi

vm_dir="${PROJECT_ROOT}/.vm"
disk_path="${vm_dir}/okanos-test-${firmware}.qcow2"
mkdir -p "${vm_dir}"
if [[ ! -f ${disk_path} ]]; then
  log "64 GiB dinamik ${firmware} test diski oluşturuluyor: ${disk_path}"
  qemu-img create -f qcow2 -o lazy_refcounts=on,cluster_size=2M "${disk_path}" 64G
else
  qemu-img check -q "${disk_path}" || die "VM diski bozuk görünüyor: ${disk_path}"
fi

firmware_args=()
if [[ ${firmware} == uefi ]]; then
  ovmf_code=''
  ovmf_vars_template=''
  for candidate_pair in \
    '/usr/share/OVMF/OVMF_CODE_4M.fd:/usr/share/OVMF/OVMF_VARS_4M.fd' \
    '/usr/share/OVMF/OVMF_CODE.fd:/usr/share/OVMF/OVMF_VARS.fd' \
    '/usr/share/edk2/ovmf/OVMF_CODE.fd:/usr/share/edk2/ovmf/OVMF_VARS.fd'; do
    candidate_code=${candidate_pair%%:*}
    candidate_vars=${candidate_pair#*:}
    if [[ -r ${candidate_code} && -r ${candidate_vars} ]]; then
      ovmf_code=${candidate_code}
      ovmf_vars_template=${candidate_vars}
      break
    fi
  done
  [[ -n ${ovmf_code} ]] || die "OVMF firmware bulunamadı. 'sudo apt install ovmf' çalıştırın."
  ovmf_vars="${vm_dir}/OVMF_VARS_4M.fd"
  if [[ ! -f ${ovmf_vars} || $(stat -c '%s' "${ovmf_vars}") != $(stat -c '%s' "${ovmf_vars_template}") ]]; then
    install -m 0644 -- "${ovmf_vars_template}" "${ovmf_vars}"
  fi
  firmware_args=(
    -drive "if=pflash,format=raw,readonly=on,file=${ovmf_code}"
    -drive "if=pflash,format=raw,file=${ovmf_vars}"
  )
fi

audio_args=()
if [[ ${headless} == false ]]; then
  audio_help=$(qemu-system-x86_64 -audiodev help 2>&1 || true)
  # WSLg exposes a PulseAudio compatibility socket even when QEMU also lists
  # PipeWire. Prefer the live Pulse server so a missing PipeWire configuration
  # cannot abort the whole VM during startup.
  if [[ -n ${PULSE_SERVER:-} ]] && grep -Eq '(^|[[:space:]])pa([[:space:]]|$)' <<<"${audio_help}"; then
    audio_args=(-audiodev 'pa,id=audio0' -device intel-hda -device 'hda-duplex,audiodev=audio0')
  elif [[ -S ${XDG_RUNTIME_DIR:-/nonexistent}/pipewire-0 ]] && \
    grep -Eq '(^|[[:space:]])pipewire([[:space:]]|$)' <<<"${audio_help}"; then
    audio_args=(-audiodev 'pipewire,id=audio0' -device intel-hda -device 'hda-duplex,audiodev=audio0')
  else
    warn "QEMU PipeWire/PulseAudio desteği yok; VM sessiz başlatılacak."
  fi
fi

snapshot_args=()
[[ ${snapshot} == false ]] || snapshot_args=(-snapshot)

log "OkanOS VM başlatılıyor: ${hypervisor}/${firmware}, ${selected_accel}, ${cpu_count} CPU, ${memory_mib} MiB RAM."
exec qemu-system-x86_64 \
  "${accel_args[@]}" \
  "${firmware_args[@]}" \
  "${display_args[@]}" \
  "${audio_args[@]}" \
  "${snapshot_args[@]}" \
  -machine q35 \
  -cpu "${cpu_model}" \
  -smp "${cpu_count}" \
  -m "${memory_mib}" \
  -device "${video_device}" \
  -device qemu-xhci \
  -device usb-tablet \
  -nic user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:37599-:37599 \
  -drive "file=${disk_path},if=virtio,format=qcow2,cache=writeback,discard=unmap,detect-zeroes=unmap" \
  -drive "file=${iso_path},media=cdrom,format=raw,readonly=on" \
  -boot once=d,menu=on
