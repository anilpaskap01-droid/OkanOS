# OkanOS

OkanOS, Debian Stable tabanlı, kurulabilir bir masaüstü Linux dağıtımı olma
hedefiyle aşamalı olarak geliştirilen açık kaynaklı bir projedir.

## Mevcut durum

Proje **AŞAMA 1 — minimum boot edilebilir Live ISO** temelindedir. Bu aşamanın
çıktısı amd64 mimarisinde, UEFI ve Legacy BIOS ile açılabilen bir Debian Live
sistemidir. KDE Plasma, Calamares, Wine ve grafiksel OkanOS uygulamaları sonraki
aşamalardır; bu depoda henüz varmış gibi gösterilmez.

Hedef çıktı:

```text
dist/OkanOS-x86_64.iso
```

Build ve test talimatları AŞAMA 1 uygulamasıyla birlikte bu belgede tutulur.
Yol haritası için [docs/ROADMAP.md](docs/ROADMAP.md) dosyasına bakın.

## Lisans

OkanOS'a ait betik ve belgeler MIT lisanslıdır. ISO içindeki üçüncü taraf
paketler kendi lisanslarıyla dağıtılır.

