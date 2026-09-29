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
  config/package-lists/okanos-desktop.list.chroot
  config/includes.chroot/etc/os-release
  config/includes.chroot/etc/live/config.conf.d/okanos.conf
  config/includes.chroot/etc/sddm.conf.d/okanos.conf
  config/includes.chroot/etc/skel/.config/baloofilerc
  config/includes.chroot/etc/skel/.config/kwinrc
  config/includes.chroot/etc/sysctl.d/90-gubios-network.conf
  config/includes.chroot/etc/systemd/system/clamav-freshclam.service.d/gubios-live.conf
  config/includes.chroot/usr/local/bin/gubios-network-doctor
  config/includes.chroot/usr/local/bin/gubios-phone-link
  config/includes.chroot/usr/share/applications/gubios-antivirus.desktop
  config/includes.chroot/usr/share/applications/gubios-network-doctor.desktop
  config/includes.chroot/usr/share/applications/gubios-phone-link.desktop
  config/rootfs/excludes
  config/hooks/live/0100-okanos-baseline.hook.chroot
  config/hooks/live/0200-okanos-desktop.hook.chroot
  config/hooks/live/0300-gubios-plymouth.hook.chroot
  config/hooks/live/0990-okanos-image-cleanup.hook.chroot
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
grep -Fq -- '--apt-recommends false' "${PROJECT_ROOT}/auto/config" || \
  die "ISO boyutu için APT öneri paketleri kapatılmamış."
grep -Fq -- '--apt-indices false' "${PROJECT_ROOT}/auto/config" || \
  die "APT indeksleri Live imajından çıkarılmamış."
grep -Fq -- '--firmware-chroot false' "${PROJECT_ROOT}/auto/config" || \
  die "Tüm firmware arşivini ekleyen live-build seçeneği kapatılmamış."

base_package_list="${PROJECT_ROOT}/config/package-lists/okanos-base.list.chroot"
desktop_package_list="${PROJECT_ROOT}/config/package-lists/okanos-desktop.list.chroot"
duplicates=$(sed -e 's/[[:space:]]*#.*$//' -e '/^[[:space:]]*$/d' \
  "${base_package_list}" "${desktop_package_list}" | sort | uniq -d)
[[ -z ${duplicates} ]] || die "Paket listelerinde tekrar var: ${duplicates}"

for required_package in \
  live-boot live-config linux-image-amd64 sudo user-setup network-manager ufw \
  plymouth plymouth-themes plymouth-label \
  ethtool irqbalance apparmor apparmor-utils clamav clamav-freshclam \
  firmware-atheros firmware-brcm80211 firmware-iwlwifi firmware-mediatek firmware-realtek; do
  grep -Eq "^${required_package}$" "${base_package_list}" || die "Gerekli paket eksik: ${required_package}"
done

for required_package in \
  kde-plasma-desktop kwin-x11 sddm xserver-xorg plasma-nm firefox-esr \
  gwenview konsole kwrite systemsettings clamtk kdeconnect \
  python3 python3-pil python3-pyqt6 python3-qrcode; do
  grep -Eq "^${required_package}$" "${desktop_package_list}" || \
    die "Gerekli masaüstü paketi eksik: ${required_package}"
done

grep -Fq 'Session=okanos-plasma.desktop' "${PROJECT_ROOT}/config/includes.chroot/etc/sddm.conf.d/okanos.conf" || \
  die "SDDM Plasma oturumu yapılandırılmamış."
grep -Fq 'Enabled=true' "${PROJECT_ROOT}/config/includes.chroot/etc/skel/.config/kwinrc" || \
  die "KWin kompozitörü donanım hızlandırmasına açık değil."
if grep -Fq 'QT_QUICK_BACKEND=software' "${PROJECT_ROOT}/config/includes.chroot/etc/environment"; then
  die "Qt Quick tüm sistemde yazılımsal çizime zorlanıyor."
fi
grep -Fq 'boot/initrd.img-*' "${PROJECT_ROOT}/config/rootfs/excludes" || \
  die "Kopya initrd SquashFS dışına alınmamış."
grep -Fq 'net.core.default_qdisc=fq_codel' \
  "${PROJECT_ROOT}/config/includes.chroot/etc/sysctl.d/90-gubios-network.conf" || \
  die "Gubios ağ kuyruğu iyileştirmesi yapılandırılmamış."
grep -Fq 'systemctl enable clamav-freshclam.service' \
  "${PROJECT_ROOT}/config/hooks/live/0100-okanos-baseline.hook.chroot" || \
  die "ClamAV imza güncelleme servisi etkinleştirilmemiş."
grep -Fq "ufw allow 1714:1764/tcp comment 'KDE Connect'" \
  "${PROJECT_ROOT}/config/hooks/live/0100-okanos-baseline.hook.chroot" || \
  die "KDE Connect güvenlik duvarı kuralı eksik."
grep -Fq 'ConditionPathExists=!/run/live/medium' \
  "${PROJECT_ROOT}/config/includes.chroot/etc/systemd/system/clamav-freshclam.service.d/gubios-live.conf" || \
  die "ClamAV Live ağ koruması yapılandırılmamış."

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
