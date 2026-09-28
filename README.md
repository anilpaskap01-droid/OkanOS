# OkanOS

OkanOS, Debian Stable tabanlı, kurulabilir bir masaüstü Linux dağıtımı olma
hedefiyle aşamalı geliştirilen açık kaynaklı bir projedir. Hedef x86_64, UEFI
ve mümkün olduğunda Legacy BIOS desteğidir.

## Mevcut durum: AŞAMA 1

Bu depo şu anda **minimum boot edilebilir Live ISO** üretir:

- Debian 13 “Trixie” tabanı
- amd64 / x86_64 mimarisi
- GRUB ile UEFI ve Legacy BIOS boot
- salt-okunur SquashFS Live sistem
- `okanos` adlı otomatik Live kullanıcı ve `sudo`
- NetworkManager, yaygın ağ/GPU firmware paketleri ve temel tanılama araçları
- kilitli root hesabı, kapalı SSH servisleri ve varsayılan UFW
- SHA-256 ve build bilgi yan dosyaları

Bu aşamada grafik masaüstü ve yükleyici **yoktur**. Başarılı boot sonunda metin
tabanlı Live oturuma girilir. KDE Plasma ve OkanOS görsel kimliği AŞAMA 2;
Calamares AŞAMA 3; Wine/EXE entegrasyonu AŞAMA 5 kapsamındadır.

## Hızlı başlangıç — WSL2 Ubuntu

ISO doğrudan Windows üzerinde üretilemez. Yönetici PowerShell penceresinde:

```powershell
wsl --install -d Ubuntu-24.04
```

Windows yeniden başladıktan ve Ubuntu kullanıcı hesabı oluşturulduktan sonra
Ubuntu terminalinde depoyu WSL'nin Linux dosya sistemine alın. Proje şu anki
Windows yolundaysa:

```bash
sudo apt update
sudo apt install --yes git
mkdir -p ~/src
windows_user=$(cmd.exe /c 'echo %USERNAME%' | tr -d '\r')
git clone "/mnt/c/Users/${windows_user}/Music/Okanos" ~/src/OkanOS
cd ~/src/OkanOS
```

Proje başka bir klasördeyse `git clone` kaynak yolunu ona göre verin. Bir Git
sunucusuna gönderildikten sonra aynı işlem remote URL ile yapılabilir. Derlemeyi
`/mnt/c` altında çalıştırmayın; Linux izinleri ve bağlama işlemleri `live-build`
sırasında sorun çıkarabilir.

Bağımlılıkları kurun, denetleyin ve ISO'yu üretin:

```bash
./scripts/install-build-deps.sh --with-qemu
./build.sh --check-only
./build.sh
./scripts/test-iso.sh
```

Başarılı build aşağıdaki üç dosyayı üretir:

```text
dist/OkanOS-x86_64.iso
dist/OkanOS-x86_64.iso.sha256
dist/OkanOS-x86_64.iso.build-info
```

## VM testi

QEMU ile UEFI boot:

```bash
./run-vm.sh --uefi
```

QEMU ile Legacy BIOS boot:

```bash
./run-vm.sh --bios
```

Windows VirtualBox 7 kuruluysa WSL içinden yeni `OkanOS-Dev` VM'i oluşturup
başlatmak için:

```bash
./run-vm.sh --virtualbox
```

Önerilen VM, betikler tarafından 4 CPU, 8 GiB RAM, 64 GiB dinamik disk,
128 MiB VRAM ve UEFI ile hazırlanır. Var olan aynı adlı VM güvenlik için
otomatik değiştirilmez.

## Geliştirme komutları

```bash
# Shell/Python yapılandırma testleri
./tests/test-project.sh

# Seçili ISO paketlerini güncel Trixie arşivinde çevrimiçi doğrula
python3 ./scripts/check-packages.py

# Üretilmiş live-build durumunu temizle; dist/ çıktısını koru
./clean.sh

# dist/ çıktısını da temizle
./clean.sh --dist
```

Ayrıntılar:

- [Mimari](docs/ARCHITECTURE.md)
- [Build sistemi](docs/BUILD.md)
- [AŞAMA 1 kapsamı ve bilinen sınırlar](docs/PHASE-1.md)
- [Test planı](docs/TESTING.md)
- [Yol haritası](docs/ROADMAP.md)

## Güvenlik ve gizlilik

OkanOS telemetri içermez. AŞAMA 1 imajında uzaktan erişim sunucusu yoktur;
SSH servis adları ayrıca maskelenir. Live root hesabı kilitlidir. ISO'ya dahil
edilen üçüncü taraf Debian paketleri kendi lisanslarıyla dağıtılır.

## Lisans

OkanOS'a ait betik, yapılandırma ve belgeler [MIT Lisansı](LICENSE) altındadır.
