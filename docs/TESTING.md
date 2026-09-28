# Test planı

## Kaynak ağacı testleri

Linux/WSL2:

```bash
./tests/test-project.sh
```

Windows PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File .\tests\test-project.ps1
```

Bu testler gerekli dosyaları, LF satır sonlarını, shell sözdizimini, Git
çalıştırılabilir bitlerini, sürüm tutarlılığını, paket tekrarlarını ve
live-build'in kritik seçeneklerini denetler.

Paket listesini güncel Debian arşivine karşı ayrıca denetleyin:

```bash
python3 ./scripts/check-packages.py
```

## ISO yapısal testi

```bash
./scripts/test-iso.sh dist/OkanOS-x86_64.iso
```

Kontrol edilenler:

- ISO okunabilir mi?
- El Torito raporunda BIOS ve UEFI girdileri var mı?
- `/live/filesystem.squashfs`, kernel ve initrd var mı?
- SHA-256 yan dosyası ISO ile uyuşuyor mu?

Bu test bir boot testinin yerine geçmez.

## VirtualBox kabul testi

Önerilen VM:

| Kaynak | Değer |
|---|---:|
| CPU | Hosta göre en çok 4; TCG'de en çok 2 çekirdek |
| RAM | Hosta göre 1.5–4 GiB; `--memory` ile değiştirilebilir |
| Disk | 64 GiB dinamik |
| VRAM | 128 MiB |
| Firmware | Önce UEFI, sonra ayrı BIOS testi |
| Ağ | NAT |

`run-vm.sh` erişilebilen `/dev/kvm` aygıtını otomatik kullanır. KVM yoksa veya
kullanıcı `kvm` grubunda değilse TCG düşüşünü bildirir. Grafik VM testi için
`qemu-system-gui` ve WSLg gerekir; bilinçli konsol testi `--headless` ile yapılır.

AŞAMA 1 kontrol listesi:

- [ ] UEFI menüsü görülüyor ve Live sistem açılıyor.
- [ ] Legacy BIOS menüsü görülüyor ve Live sistem açılıyor.
- [ ] Otomatik kullanıcı `okanos`.
- [ ] `sudo id` root kimliğini gösteriyor.
- [ ] `nmcli device status` sanal Ethernet aygıtını gösteriyor.
- [ ] NAT üzerinden `curl https://www.debian.org/` çalışıyor.
- [ ] `sudo ufw status` etkin durumu gösteriyor.
- [ ] `okanos-info` sürüm, kernel, mimari, CPU ve RAM bilgisi veriyor.
- [ ] VM kapatıldığında hostta kalıcı değişiklik oluşmuyor.

Kurulum, ses, masaüstü, Wine ve güncelleme UI testleri henüz uygulanamaz;
bunlar ilgili yol haritası aşamalarında etkinleştirilir.

## Fiziksel donanım duman testi

Test ISO'su doğrulandıktan sonra yazılabilir bir USB aygıta aktarılabilir.
Hedef aygıtın tamamı üzerine yazılacağı için bu işlem otomatik betiğe bilinçli
olarak eklenmemiştir. En az Intel ve AMD tabanlı birer sistemde UEFI boot, ağ,
klavye ve USB aygıt görünürlüğü elle doğrulanmalıdır.
