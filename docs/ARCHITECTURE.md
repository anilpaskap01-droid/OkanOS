# AŞAMA 1 mimarisi

## Taban seçimi

OkanOS, Debian 13 “Trixie” üzerine kuruludur. Trixie sürüm adı `auto/config`
içinde özellikle sabitlenmiştir; böylece Debian'ın `stable` işaretçisi başka bir
sürüme geçtiğinde build tabanı habersiz değişmez.

`live-build` seçilmesinin nedenleri:

- Debian'ın resmi Live araç zinciridir.
- Paket seçimi ve dosya ekleme deklaratif dosyalarla tekrarlanabilir.
- amd64 ISO içinde GRUB PC ve GRUB EFI birlikte üretilebilir.
- Live kullanıcı, locale ve donanım yapılandırması `live-config` ile yapılır.

Ubuntu tabanı bu aşamada kullanılmaz; Debian modu daha az türev katmanı ve daha
doğrudan `live-build` desteği sağlar.

## Build akışı

1. `build.sh` Linux/WSL dosya sistemi ile gereken araçları doğrular.
2. `scripts/validate-config.sh` sürüm, mimari, bootloader ve paket listesini
   denetler.
3. `auto/config`, yeniden üretilebilir live-build seçeneklerini yazar.
4. `lb build`, Debian paketlerinden chroot ve SquashFS üretir.
5. Binary hook, GRUB metinlerini OkanOS olarak markalar ve `.disk/info` yazar.
6. Çıktı `dist/OkanOS-x86_64.iso` adına kopyalanır.
7. SHA-256, boyut ve UTC build tarihi yan dosyalara yazılır.

## Kaynak ağacı

```text
auto/config                 live-build ana seçenekleri
config/package-lists/       ISO içindeki Debian paketleri
config/includes.chroot/     Live kök dosya sistemine kopyalanan dosyalar
config/hooks/live/          chroot ve binary build hook'ları
scripts/                    host, ISO ve VM yardımcı araçları
tests/                      kaynak ağacı otomatik testleri
dist/                       sürüm kontrolü dışındaki build çıktıları
branding/ themes/           sonraki aşamaların özgün görsel varlık alanları
installer/                  AŞAMA 3 Calamares alanı
```

## Önyükleme zinciri

ISO-hybrid imajı iki yol taşır:

- Legacy BIOS → GRUB PC → Linux kernel → live-boot → SquashFS
- UEFI → GRUB EFI → Linux kernel → live-boot → SquashFS

Secure Boot AŞAMA 1'de açıkça kapalıdır. İmzalama anahtarları ve doğrulanmış
shim süreci ayrı bir güvenlik tasarımı gerektirdiğinden sonradan ele alınır.

## Runtime güvenlik tabanı

- Günlük kullanım için `okanos` normal kullanıcısı oluşturulur.
- `live-config` kullanıcıya `sudo` yetkisini verir.
- Root parolası build sırasında kilitlenir.
- SSH servisleri varsayılan olarak maskelenir.
- UFW gelen trafiği reddeder, giden trafiğe izin verir.
- Telemetri veya OkanOS'a ait bir dış ağ servisi yoktur.

## Yeniden üretilebilirlik sınırı

Yapılandırma ve Debian sürüm adı sabittir; ancak Trixie güvenlik/güncelleme
depoları zamanla değişir. Bu nedenle iki farklı tarihteki ISO'ların bit düzeyinde
aynı olması garanti edilmez. Tam yeniden üretilebilir sürüm buildleri için ileride
Debian Snapshot tarih sabitlemesi ve kaynak paket arşivleme politikası gerekir.
