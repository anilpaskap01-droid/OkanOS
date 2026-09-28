# Build sistemi

## Desteklenen host

Birincil host, Windows 11 üzerinde WSL2 Ubuntu 24.04'tür. Yerel Debian 13 ve
Ubuntu 24.04 de uygundur. Build dizini ext4 gibi gerçek bir Linux dosya
sisteminde olmalıdır; `/mnt/c`, SMB ve FAT/NTFS üzerinde build engellenir.

Önerilen boş alan en az 20 GiB, RAM en az 8 GiB'dir. İlk build ağ hızına göre
uzun sürebilir ve birkaç GiB paket indirebilir.

## Bağımlılıklar

```bash
./scripts/install-build-deps.sh
```

QEMU/OVMF ile yerel VM testi de kurulacaksa:

```bash
./scripts/install-build-deps.sh --with-qemu
```

Betik yalnızca Debian/Ubuntu `apt` hostlarında çalışır ve kurulacak paketleri
açık bir dizi olarak tutar. Build sırasında üçüncü taraf paket deposu eklenmez.

ISO paket adlarını Debian Trixie `main`, `contrib` ve `non-free-firmware`
indekslerinde çevrimiçi doğrulamak için:

```bash
python3 ./scripts/check-packages.py
```

## Derleme

```bash
./build.sh
```

`build.sh` önce eski live-build çalışma aşamalarını temizler fakat indirilen
paket önbelleğini korur. Başarılı build sonunda büyük `chroot` ve `binary`
dizinlerini de otomatik temizler. Deneysel devam için `--no-clean`, çalışma
alanını başarıdan sonra korumak için `--keep-work`, yalnızca ön koşulları
denetlemek için `--check-only` kullanılabilir.

ISO'yu WSL sanal diski yerine doğrudan Windows çalışma alanına aktarmak için:

```bash
./build.sh --output-dir /mnt/c/Users/WindowsKullanıcısı/Music/Okanos/dist
```

Son ISO aynı dosya sistemi içinde kopyalanmaz; atomik olarak taşınır ve SHA-256
özeti tek dosya okumasıyla üretilir.

Hata olursa terminal çıktısı ile `build.log` incelenmelidir. Başarılı build
sonunda ISO boyutu, SHA-256 özeti ve UTC tarihi ekrana basılır ve
`dist/OkanOS-x86_64.iso.build-info` içine kaydedilir.

## Temizlik

```bash
./clean.sh
./clean.sh --dist
./clean.sh --dist --purge-cache
```

İlk komut live-build çalışma alanını temizler, paket önbelleğini ve doğrulanacak
ISO'yu korur. İkinci komut bilinen üç `dist/` çıktısını da siler. `--purge-cache`
indirilen paket önbelleğini de kaldırır. Betik proje kök işaretçisini doğrular ve
genel bir dizini hedeflemez.

## Sürüm artırma

Yeni bir AŞAMA 1 build numarası için aşağıdaki değerler birlikte tutulmalıdır:

- `config/okanos.conf`
- `config/includes.chroot/etc/os-release`
- `config/includes.chroot/etc/okanos-release`
- ISO volume/name alanı gerekiyorsa `auto/config`

`tests/test_project.py` bu sürüm alanlarının temel tutarlılığını denetler.
