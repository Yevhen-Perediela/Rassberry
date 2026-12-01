#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

fail() { printf '%s\n' "$*" >&2; exit 1; }
[[ $EUID -eq 0 ]] || fail 'Uruchom: sudo bash deploy/install.sh'
[[ -r /proc/device-tree/model ]] && grep -q 'Raspberry Pi' /proc/device-tree/model \
    || fail 'Ten instalator uruchom na Raspberry Pi, nie na komputerze.'
command -v nmcli >/dev/null || fail 'Wymagany Raspberry Pi OS z NetworkManager (Bookworm lub nowszy).'
systemctl is-active --quiet NetworkManager || fail 'NetworkManager musi być uruchomiony.'
nmcli -g GENERAL.TYPE device show wlan0 | grep -qx wifi || fail 'Nie znaleziono Wi-Fi wlan0.'
nmcli -g WIFI-PROPERTIES.AP device show wlan0 | grep -qx yes || fail 'wlan0 nie obsługuje trybu AP.'

panel_user=${SUDO_USER:-}
[[ -n "$panel_user" && "$panel_user" != root && "$panel_user" =~ ^[a-z_][a-z0-9_-]*\$?$ ]] \
    || fail 'Uruchom przez sudo z konta użytkownika Raspberry Pi.'
source_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
printf 'Hasło Wi-Fi Autko-RPi (8–63 znaków ASCII): '
IFS= read -rs wifi_password
printf '\n'
[[ ${#wifi_password} -ge 8 && ${#wifi_password} -le 63 && "$wifi_password" != *[!\ -\~]* ]] \
    || fail 'Hasło musi mieć 8–63 drukowalnych znaków ASCII.'

# Pakiety systemowe są zgodne z libcamera w Raspberry Pi OS.
apt-get update
apt-get install -y python3-flask python3-picamera2 python3-opencv dnsmasq-base
install -d -m 755 /opt/rassberry/api/static
install -m 644 "$source_dir/api/api.py" /opt/rassberry/api/api.py
install -m 644 "$source_dir/api/static/index.html" /opt/rassberry/api/static/index.html
sed "s/@USER@/$panel_user/g" "$source_dir/deploy/autko-panel.service" \
    > /etc/systemd/system/autko-panel.service
install -m 644 "$source_dir/deploy/autko-hotspot.service" /etc/systemd/system/autko-hotspot.service

# Profil powstaje bez aktywacji: bieżące SSH działa do restartu.
if ! nmcli connection show id autko-hotspot >/dev/null 2>&1; then
    nmcli connection add type wifi ifname wlan0 con-name autko-hotspot \
        autoconnect no ssid Autko-RPi
fi
nmcli connection modify id autko-hotspot \
    connection.interface-name wlan0 connection.permissions '' \
    connection.autoconnect yes connection.autoconnect-priority 999 \
    connection.autoconnect-retries 0 \
    802-11-wireless.ssid Autko-RPi 802-11-wireless.mode ap \
    802-11-wireless.band bg 802-11-wireless.channel 6 \
    802-11-wireless-security.key-mgmt wpa-psk \
    802-11-wireless-security.proto rsn \
    802-11-wireless-security.psk "$wifi_password" \
    ipv4.method shared ipv4.addresses 192.168.4.1/24 \
    ipv4.gateway '' ipv4.never-default yes ipv6.method disabled
unset wifi_password
systemctl daemon-reload
systemctl enable autko-hotspot.service autko-panel.service
printf '\nGotowe. Uruchom sudo reboot, połącz telefon z Autko-RPi i otwórz http://192.168.4.1:5000\n'
printf 'Hotspot i panel wystartują po restarcie. Obecne Wi-Fi zostanie wtedy zastąpione hotspotem.\n'
