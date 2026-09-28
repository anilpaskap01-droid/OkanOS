# OkanOS yol haritası

Her aşama, bir önceki aşamanın kabul ölçütleri gerçek bir ISO üzerinde
doğrulandıktan sonra başlar.

| Aşama | Kapsam | Durum |
|---|---|---|
| 1 | Minimum Debian Live ISO; amd64; UEFI + BIOS; build/test altyapısı | Geliştiriliyor |
| 2 | KDE Plasma masaüstü ve özgün OkanOS markalama | Başlanmadı |
| 3 | OkanOS temalı Calamares yükleyici | Başlanmadı |
| 4 | ext4 hedefe kurulum ve GRUB ile kurulu sistem açılışı | Başlanmadı |
| 5 | Wine, EXE/MSI ilişkilendirmeleri ve grafiksel çalıştırıcı | Başlanmadı |
| 6 | OkanOS Store ve grafiksel güncelleme akışı | Başlanmadı |
| 7 | Welcome uygulaması, erişilebilirlik ve son görsel düzenlemeler | Başlanmadı |

## AŞAMA 1 çıkış kapısı

- `./build.sh` hatasız tamamlanır.
- `dist/OkanOS-x86_64.iso` ve SHA-256 dosyası üretilir.
- ISO hem UEFI hem Legacy BIOS modunda önyüklenir.
- Live kullanıcı otomatik oluşturulur ve `sudo` çalışır.
- Ağ aygıtları NetworkManager tarafından görülür.
- Proje ve ISO statik testleri geçer.

AŞAMA 2, bu maddeler VirtualBox veya QEMU üzerinde doğrulanmadan başlamaz.

