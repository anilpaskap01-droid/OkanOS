#!/usr/bin/env bash

set -Eeuo pipefail

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
readonly SCRIPT_DIR
# shellcheck source=scripts/lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"

with_qemu=false
if [[ ${1:-} == --with-qemu ]]; then
  with_qemu=true
  shift
fi
[[ $# == 0 ]] || die "Kullanım: ./scripts/install-build-deps.sh [--with-qemu]"

require_linux_host
require_command apt-get apt

packages=(
  live-build
  debian-archive-keyring
  debootstrap
  squashfs-tools
  xorriso
  grub-common
  grub-pc-bin
  grub-efi-amd64-bin
  mtools
  dosfstools
  isolinux
  syslinux-common
  ca-certificates
  rsync
  python3
  shellcheck
)

if [[ ${with_qemu} == true ]]; then
  packages+=(qemu-system-x86 qemu-utils ovmf)
fi

log "APT paket indeksleri güncelleniyor."
as_root apt-get update
log "OkanOS build bağımlılıkları kuruluyor."
as_root env DEBIAN_FRONTEND=noninteractive apt-get install --yes --no-install-recommends "${packages[@]}"
log "Bağımlılık kurulumu tamamlandı."
