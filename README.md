# Autko — Raspberry Pi 4

Po włączeniu autka Raspberry Pi tworzy Wi-Fi **Autko-RPi** i uruchamia panel
pod stałym adresem **http://192.168.4.1:5000**. Nie trzeba się logować ani
sprawdzać IP. Zapisz ten adres jako zakładkę lub skrót na ekranie telefonu.
Stronę otwierasz samodzielnie — to nie jest portal otwierany automatycznie.

## Jednorazowa instalacja na Raspberry Pi

Wymagany Raspberry Pi OS **Bookworm lub nowszy**, działający NetworkManager,
wbudowane Wi-Fi `wlan0` i działająca kamera obsługiwana przez Picamera2.
Instalację wykonaj na autku, z konta użytkownika przez `sudo`, mając dostęp do
internetu do pobrania pakietów. Ustaw wcześniej właściwy kraj WLAN w
`sudo raspi-config`. Użytkownik uruchamiający instalację musi mieć dostęp do kamery
(standardowe konto Raspberry Pi OS ma odpowiednie uprawnienia).

W katalogu tego projektu:

```bash
sudo bash deploy/install.sh
sudo reboot
```

Instalator pyta o własne hasło Wi-Fi (8–63 znaków ASCII), kopiuje API i panel do
`/opt/rassberry`, zapisuje profil NetworkManager oraz włącza dwie usługi systemd.
Nie uruchamia ich od razu; po restarcie `wlan0` przechodzi z domowego Wi-Fi na
hotspot i dotychczasowe połączenie SSH przez Wi-Fi zostaje zerwane. Do późniejszego
dostępu do internetu można użyć Ethernetu. Nie trzeba włączać automatycznego
logowania do pulpitu. Aktualizację plików panelu wykonasz ponownie tym instalatorem.

## Korzystanie z telefonu

1. Włącz autko i zaczekaj na pojawienie się sieci **Autko-RPi**.
2. Połącz się, podając hasło ustawione podczas instalacji.
3. Jeśli telefon zgłosi „brak internetu”, wybierz pozostanie w tej sieci.
4. Otwórz **http://192.168.4.1:5000** (HTTP, nie HTTPS).

Hotspot nadaje adresy telefonowi automatycznie (DHCP), a Raspberry Pi zawsze ma
`192.168.4.1`. Panel nie wymaga internetu. Sieć działa w paśmie 2,4 GHz.

**Obecne ograniczenie kodu:** w `api/api.py` import `Ordinary_Car` jest
zakomentowany, a `car = ''`. Panel i kamera mogą działać, ale przyciski jazdy
nie sterują silnikami. Repozytorium nie zawiera modułu `motor`. Do jazdy należy
dostarczyć sterownik właściwy dla płytki silników i podłączyć jego inicjalizację
w API. Instalator nie instaluje tego brakującego sterownika. Nie uruchamiaj
równolegle skryptów `wasd.py`/`wasd2.py`, które także korzystają z kamery.

## Diagnostyka po restarcie

```bash
systemctl status autko-hotspot autko-panel
journalctl -u autko-hotspot -u autko-panel -b --no-pager
nmcli connection show --active
ip -4 address show wlan0
curl http://192.168.4.1:5000/
```

Jeśli Wi-Fi działa, a panel nie, sprawdź log `autko-panel`: obecny kod inicjalizuje
kamerę przed startem serwera, więc niedostępna kamera blokuje także stronę.
Systemd ponawia uruchomienie po błędzie co 5 sekund.

Test na sprzęcie: wyłącz i włącz autko bez logowania, połącz telefon i sprawdź
stronę oraz podgląd kamery. Powtórz również w zasięgu wcześniej zapisanej sieci
domowej — usługa startowa wymusza hotspot nawet wtedy, gdy jest ona dostępna.

Aby wyłączyć autostart i wrócić do wcześniejszego Wi-Fi (z lokalnej konsoli lub
przez Ethernet; ostatnie polecenia rozłączą telefon):

```bash
sudo systemctl disable --now autko-hotspot autko-panel
sudo nmcli connection modify autko-hotspot connection.autoconnect no
sudo nmcli connection down autko-hotspot
sudo nmcli connection up id 'NAZWA_WCZESNIEJSZEGO_PROFILU_WIFI'
```

Konfiguracja opiera się na [NetworkManager](https://networkmanager.dev/docs/api/latest/nm-settings-nmcli.html)
(`mode ap`, `ipv4.method shared`, stały adres i autoconnect), domyślnym w
[Raspberry Pi OS od Bookworm](https://github.com/raspberrypi/documentation/blob/master/documentation/asciidoc/computers/configuration/configuring-networking.adoc).
