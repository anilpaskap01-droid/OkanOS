#!/usr/bin/env bash

set -Eeuo pipefail

PROJECT_ROOT=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
readonly PROJECT_ROOT
# shellcheck source=scripts/lib/common.sh
source "${PROJECT_ROOT}/scripts/lib/common.sh"

mode=uefi
iso_path="${PROJECT_ROOT}/dist/OkanOS-x86_64.iso"

show_help() {
  cat <<'EOF'
Kullanım: ./run-vm.sh [--uefi|--bios|--virtualbox] [ISO]

Varsayılan olarak QEMU/KVM ile UEFI modunda açar. --virtualbox seçeneği WSL2
içinden Windows VirtualBox betiğini çağırır. VM diski .vm/ altında tutulur.
EOF
}

while (($# > 0)); do
  case "$1" in
    --uefi) mode=uefi ;;
    --bios) mode=bios ;;
    --virtualbox) mode=virtualbox ;;
    -h|--help)
      show_help
      exit 0
      ;;
    *) iso_path=$1 ;;
  esac
  shift
done

if [[ ${iso_path} != /* ]]; then
  iso_path="${PROJECT_ROOT}/${iso_path}"
fi
[[ -f ${iso_path} ]] || die "ISO bulunamadı: ${iso_path}"

if [[ ${mode} == virtualbox ]]; then
  require_command powershell.exe powershell.exe
  require_command wslpath wsl
  windows_iso=$(wslpath -w "${iso_path}")
  windows_script=$(wslpath -w "${PROJECT_ROOT}/scripts/run-virtualbox.ps1")
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "${windows_script}" -IsoPath "${windows_iso}"
  exit 0
fi

require_linux_host
require_command qemu-system-x86_64 qemu-system-x86
require_command qemu-img qemu-utils

vm_dir="${PROJECT_ROOT}/.vm"
disk_path="${vm_dir}/okanos-test.qcow2"
mkdir -p "${vm_dir}"
if [[ ! -f ${disk_path} ]]; then
  log "64 GiB dinamik test diski oluşturuluyor: ${disk_path}"
  qemu-img create -f qcow2 "${disk_path}" 64G
fi

accel_args=(-accel "tcg,thread=multi")
cpu_model=max
if [[ -r /dev/kvm && -w /dev/kvm ]]; then
  accel_args=(-enable-kvm)
  cpu_model=host
fi

firmware_args=()
if [[ ${mode} == uefi ]]; then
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
  ovmf_vars="${vm_dir}/OVMF_VARS.fd"
  if [[ ! -f ${ovmf_vars} ]]; then
    install -m 0644 -- "${ovmf_vars_template}" "${ovmf_vars}"
  fi
  firmware_args=(
    -drive "if=pflash,format=raw,readonly=on,file=${ovmf_code}"
    -drive "if=pflash,format=raw,file=${ovmf_vars}"
  )
fi

log "OkanOS VM başlatılıyor (${mode})."
exec qemu-system-x86_64 \
  "${accel_args[@]}" \
  "${firmware_args[@]}" \
  -machine q35 \
  -cpu "${cpu_model}" \
  -smp 4 \
  -m 8192 \
  -device virtio-vga \
  -device intel-hda \
  -device hda-duplex \
  -device qemu-xhci \
  -device usb-tablet \
  -nic user,model=virtio-net-pci \
  -drive "file=${disk_path},if=virtio,format=qcow2" \
  -drive "file=${iso_path},media=cdrom,readonly=on" \
  -boot menu=on,order=d
