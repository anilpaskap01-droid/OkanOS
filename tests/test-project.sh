#!/usr/bin/env bash

set -Eeuo pipefail

PROJECT_ROOT=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
readonly PROJECT_ROOT
# shellcheck source=scripts/lib/common.sh
source "${PROJECT_ROOT}/scripts/lib/common.sh"

assert_project_root "${PROJECT_ROOT}"
require_command python3 python3

mapfile -t shell_files < <(
  find \
    "${PROJECT_ROOT}/auto" \
    "${PROJECT_ROOT}/config/hooks" \
    "${PROJECT_ROOT}/scripts" \
    -type f \( -name '*.sh' -o -name '*.hook.chroot' -o -name '*.hook.binary' -o -path '*/auto/config' \) \
    -print
  find \
    "${PROJECT_ROOT}/config/includes.chroot/usr/local/bin" \
    "${PROJECT_ROOT}/config/includes.chroot/usr/local/sbin" \
    -type f -print
  printf '%s\n' \
    "${PROJECT_ROOT}/build.sh" \
    "${PROJECT_ROOT}/clean.sh" \
    "${PROJECT_ROOT}/run-vm.sh"
)

log "Bash sözdizimi denetleniyor (${#shell_files[@]} dosya)."
for shell_file in "${shell_files[@]}"; do
  bash -n "${shell_file}"
done

if command -v shellcheck >/dev/null 2>&1; then
  log "ShellCheck çalıştırılıyor."
  shellcheck -x "${shell_files[@]}"
else
  warn "ShellCheck bulunamadı; statik shell analizi atlandı."
fi

"${PROJECT_ROOT}/scripts/validate-config.sh"
python3 -m unittest -v "${PROJECT_ROOT}/tests/test_project.py"
git -C "${PROJECT_ROOT}" diff --check HEAD
log "Tüm kaynak ağacı testleri başarılı."
