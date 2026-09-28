# AŞAMA 1 — minimum Live ISO

## Tamamlanan uygulama kapsamı

- Debian 13 Trixie amd64 live-build tanımı
- ISO-hybrid çıktı
- GRUB PC ve GRUB EFI yapılandırması
- Secure Boot kapalı politika
- Türkçe locale, klavye ve Europe/Istanbul saat dilimi
- `okanos` Live kullanıcısı ve sudo
- NetworkManager, Wi-Fi araçları ve sık kullanılan firmware
- Donanım/tanılama komutları
- UFW güvenlik tabanı ve kilitli root
- OkanOS sürüm kimliği ve `okanos-info`
- Build, clean, ISO yapısal test, QEMU ve VirtualBox yardımcıları

## Bilinçli olarak bu aşamada olmayanlar

- KDE Plasma veya başka grafik masaüstü
- Plymouth, grafik GRUB teması ve SDDM
- Calamares ya da diske kurulum
- Kurulu sistem için ext4 bölümleme ve GRUB kurulumu
- Wine, EXE veya MSI çalıştırma
- Steam/Proton/Vulkan oyun katmanı
- OkanOS Store, grafik güncelleyici ve Welcome uygulaması
- Secure Boot imzalama

Bu ayrım, boot zinciri kanıtlanmadan daha karmaşık katmanların eklenmesini
önler. AŞAMA 2 yalnızca hem BIOS hem UEFI gerçek boot testi geçince başlar.

## Live oturum kontrolü

Boot tamamlandıktan sonra:

```bash
whoami
okanos-info
sudo id
nmcli device status
sudo ufw status verbose
cat /etc/os-release
```

Beklenen kullanıcı `okanos`, kimlik `OkanOS 0.1 Developer Preview`, firewall
durumu etkin ve root hesabı kilitli olmalıdır.
