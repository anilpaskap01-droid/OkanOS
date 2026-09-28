# AŞAMA 2 — KDE Plasma Live masaüstü

## Uygulanan kapsam

- KDE Plasma 6 ve sanal makinelerde kararlı X11 oturumu
- SDDM ile `okanos` Live kullanıcısına otomatik grafik giriş
- Windows'a tanıdık gelen alt panel, uygulama menüsü, görev çubuğu ve sistem tepsisi
- Dolphin, Firefox ESR, Okular, Ark, Spectacle, KCalc ve sistem monitörü
- NetworkManager, ses, Bluetooth, güç ve çıkarılabilir disk masaüstü entegrasyonu
- Türkçe dil/klavye ayarları, Breeze görünümü ve OkanOS duvar kâğıdı
- Grafik hedefe varsayılan boot ve hem UEFI hem Legacy BIOS desteğinin korunması
- Donanım destekliyorsa KWin/Qt hızlandırması, sorunlu GPU'lar için Safe Graphics açılışı

## Bu aşamada olmayanlar

- Calamares ile diske kurulum
- Kurulu hedef sistem için bölümleme ve GRUB kurulumu
- Wine/EXE entegrasyonu
- Secure Boot imzalama

ISO açıldığında SDDM, `okanos` kullanıcısını OkanOS Plasma X11 oturumuna otomatik alır.
Masaüstü yüklenemezse `Ctrl+Alt+F2` ile metin konsoluna geçilerek günlükler
`journalctl -b -u sddm` komutuyla incelenebilir.
