# Szybki start — WD My Cloud EX2 Gen1

Ta instrukcja dotyczy urządzenia, które ma już w NAND jądro i boot manager
projektu. Pierwsze wgranie jest po stronie sprzedawcy.

## 1. Przygotuj pamięć USB

Najprościej na komputerze z Linuxem:

```sh
scripts/wd-prepare-stick --device /dev/sdX \
  --tarball /sciezka/wd-release-final-20261118T013725Z.tar.xz \
  --confirm ERASE
```

Plik `.sha256` musi leżeć obok archiwum. Skrypt sprawdzi zgodność, usunie dane z pierwszych 2 MiB,
utworzy jedną partycję ext4 z etykietą `rootfs`, rozpakuje obraz i ustawi
hasło `wdnas2026`.

Ręcznie: sformatuj dysk jako MBR z jedną partycją ext4 `rootfs`, a następnie
rozpakuj archiwum do katalogu głównego partycji:

```sh
tar -xf wd-golden-<stamp>.tar.xz -C /mnt/stick
```

Nie wpisuj identyfikatorów UUID ani PARTUUID do `/etc/fstab`. Boot manager sam
naprawi stare obrazy.

## 2. Uruchom

Włóż pamięć, włącz zasilanie i otwórz `http://<nas>/`.

Jeśli strona nie działa, sprawdź `http://<nas>:8098/status.json` i przeczytaj
`boot.reason`, `boot.candidates` oraz `boot.selected`.

## 3. Logowanie

| Usługa | Użytkownik | Hasło |
|---|---|---|
| SSH / rescue | `root` | `wdnas2026` |
| FileBrowser `:8080` | `admin` | `WdNas2026Admin` |
| AdGuard `:3000` | `admin` | `WdNasGuard2026` |
| Storage `/storage.html` | `admin` | `WdNasControl2026` |

Zmień hasła przed podłączeniem do internetu.

## 4. Dane

W `/storage.html` dodaj dysk danych (ext4 `LABEL=nas`) albo utwórz RAID1 z
dwóch dysków. Operacje niszczące wymagają wpisania `ERASE`.

Zmiana pamięci USB nie wymaga portu szeregowego ani klucza SSH.
