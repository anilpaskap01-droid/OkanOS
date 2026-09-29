# Gubios

Gubios, Debian Stable tabanlı, kurulabilir bir masaüstü Linux dağıtımı olma
hedefiyle aşamalı geliştirilen açık kaynaklı bir projedir. Hedef x86_64, UEFI
ve mümkün olduğunda Legacy BIOS desteğidir.

## Mevcut durum: AŞAMA 2

Bu depo şu anda **grafik masaüstüyle boot edilebilir Live ISO** üretir:

- Debian 13 “Trixie” tabanı
- amd64 / x86_64 mimarisi
- GRUB ile UEFI ve Legacy BIOS boot
- salt-okunur SquashFS Live sistem
- `okanos` adlı otomatik Live kullanıcı ve `sudo`
- NetworkManager, Ethernet iyileştirmeleri, yaygın ağ/GPU firmware paketleri ve Gubios Ağ Tanılama
- ClamAV/ClamTk antivirüs, kontrollü imza güncellemesi, AppArmor ve varsayılan UFW
- SHA-256 ve build bilgi yan dosyaları
- KDE Plasma 6 masaüstü, SDDM otomatik grafik girişi ve Windows benzeri alt panel
- Dolphin dosya yöneticisi, Firefox ESR, Okular, Ark ve temel masaüstü araçları
- QR destekli Telefon Bağlantısı, Android bildirimleri, SMS, dosya aktarımı ve uzaktan kontrol
- Gubios masaüstü duvar kâğıdı, açılış animasyonu ve Türkçe grafik oturum
- Donanıma göre otomatik grafik hızlandırma ve ayrı Safe Graphics açılış seçeneği

Başarılı boot sonunda `okanos` kullanıcısıyla Gubios KDE Plasma masaüstü otomatik açılır.
Diske kurulum sağlayan Calamares henüz yoktur; AŞAMA 3 kapsamındadır.
Wine/EXE entegrasyonu AŞAMA 5 kapsamındadır.

## Telefon Bağlantısı

Masaüstü açıldığında **Telefon Bağlantısı** otomatik başlar ve QR kodu, VS Code
tarafından dışa açılan Gubios kurulum sayfasına yönlendirir. Telefonda KDE Connect
kurulu değilse QR sayfasındaki resmi indirme
bağlantısı kullanılabilir. Telefon ile bilgisayar aynı yerel ağdayken Gubios cihazını
seçip eşleştirme isteği gönderin ve bilgisayardaki isteği onaylayın. Android bildirimleri
için telefonda KDE Connect'e **Bildirim erişimi** izni verilmelidir.

QR kod yetkiyi tek başına vermez; eşleştirme iki cihazda onaylanır. Güvenlik duvarında
yalnızca KDE Connect'in `1714:1764` TCP/UDP aralığı ve uygulama açıkken kullanılan
yerel QR sayfasının `37599/TCP` portu açılır.
VS Code'da `37599` portu Public olarak açık tutulmalıdır; dev-tunnel kapatılırsa
QR bağlantısı da erişilemez.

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
./build.sh --output-dir /mnt/c/Users/WindowsKullanıcısı/Music/Okanos/dist
./scripts/test-iso.sh
```

Başarılı build aşağıdaki üç dosyayı üretir:

```text
dist/OkanOS-x86_64.iso
dist/OkanOS-x86_64.iso.sha256
dist/OkanOS-x86_64.iso.build-info
```

Varsayılan build, indirilen paket önbelleğini sonraki build için korur; büyük
`chroot` ve `binary` çalışma dizinlerini başarıdan sonra otomatik temizler.
Çalışma alanını hata ayıklama için korumak gerekirse `--keep-work` kullanın.
Windows hostun akıcı kalması için derleme en fazla 4 CPU kullanır. Ayrılmış bir
build makinesinde bu sınır örneğin `GUBIOS_BUILD_CPUS=8 ./build.sh` ile değiştirilebilir.

## VM testi

QEMU ile UEFI boot:

```bash
./run-vm.sh --uefi
```

QEMU ile Legacy BIOS boot:

```bash
./run-vm.sh --bios
```

Betik KVM erişimini otomatik kullanır, TCG'ye düşerse açıkça uyarır ve host
belleğine göre güvenli VM kaynakları seçer. Desteklenen bir WSLg/QEMU kurulumunda
VirGL 3B hızlandırmasını denemek için `./run-vm.sh --uefi --3d`; özel kaynaklar
için örneğin `--memory 4096 --cpus 4` kullanılabilir.

Windows VirtualBox 7 kuruluysa WSL içinden yeni `Gubios-Dev` VM'i oluşturup
başlatmak için:

```bash
./run-vm.sh --virtualbox
```

VM kaynakları host belleğine göre güvenli biçimde seçilir: QEMU/KVM’de
varsayılan olarak hosta pay bırakan 3 GiB RAM ve düşük bellekli WSL’de 2 CPU
kullanılır; daha güçlü hostlarda en fazla 4 CPU seçilir. Disk 64 GiB dinamik, firmware UEFI
ve VirtualBox yapılandırması mevcut VM’yi güvenli biçimde yeniden kullanır.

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

# İndirilen paket önbelleğini de silerek en fazla disk alanını geri al
./clean.sh --dist --purge-cache
```

Ayrıntılar:

- [Mimari](docs/ARCHITECTURE.md)
- [Build sistemi](docs/BUILD.md)
- [AŞAMA 1 kapsamı](docs/PHASE-1.md)
- [AŞAMA 2 masaüstü kapsamı](docs/PHASE-2.md)
- [Test planı](docs/TESTING.md)
- [Yol haritası](docs/ROADMAP.md)

## Güvenlik ve gizlilik

Gubios telemetri içermez. Live imajında uzaktan erişim sunucusu yoktur;
SSH servis adları ayrıca maskelenir. Live root hesabı kilitlidir. ISO'ya dahil
edilen üçüncü taraf Debian paketleri kendi lisanslarıyla dağıtılır.

## Lisans

Gubios'a ait betik, yapılandırma ve belgeler [MIT Lisansı](LICENSE) altındadır.
