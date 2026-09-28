#!/usr/bin/env bash

set -Eeuo pipefail

log() {
  printf '[OkanOS] %s\n' "$*"
}

warn() {
  printf '[OkanOS] UYARI: %s\n' "$*" >&2
}

die() {
  printf '[OkanOS] HATA: %s\n' "$*" >&2
  exit 1
}

project_root_from_script() {
  local source_dir
  source_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[1]}")" && pwd -P)
  CDPATH='' cd -- "${source_dir}/.." && pwd -P
}

assert_project_root() {
  local root=$1
  [[ -f "${root}/.okanos-root" ]] || die "Güvenlik işaretçisi bulunamadı: ${root}/.okanos-root"
  [[ -f "${root}/config/okanos.conf" ]] || die "OkanOS yapılandırması bulunamadı: ${root}"
  [[ -x "${root}/auto/config" ]] || die "auto/config eksik veya çalıştırılabilir değil."
}

require_linux_host() {
  [[ $(uname -s) == Linux ]] || die "ISO yalnızca Linux üzerinde derlenebilir. Windows'ta WSL2 Ubuntu kullanın."
}

reject_windows_mounted_workspace() {
  local root=$1
  case "${root}" in
    /mnt/[a-zA-Z]/*)
      die "live-build, Windows'a bağlı ${root} yolunda güvenilir çalışmaz. Depoyu WSL içindeki örneğin /home/<kullanıcı>/src/OkanOS yoluna klonlayın."
      ;;
  esac
}

require_command() {
  local command_name=$1
  local package_hint=${2:-$1}
  command -v "${command_name}" >/dev/null 2>&1 || \
    die "'${command_name}' bulunamadı. Paket önerisi: ${package_hint}. Önce ./scripts/install-build-deps.sh çalıştırın."
}

as_root() {
  if (( EUID == 0 )); then
    "$@"
  else
    require_command sudo sudo
    sudo -- "$@"
  fi
}

owner_uid() {
  if [[ -n ${SUDO_UID:-} ]]; then
    printf '%s\n' "${SUDO_UID}"
  else
    id -u
  fi
}

owner_gid() {
  if [[ -n ${SUDO_GID:-} ]]; then
    printf '%s\n' "${SUDO_GID}"
  else
    id -g
  fi
}
