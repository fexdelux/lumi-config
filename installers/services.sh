#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
[[ "$USER" =~ ^[a-z_][a-z0-9_-]*$ && "$HOME" =~ ^/[a-zA-Z0-9_/-]+$ ]] || exit 1
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
for file in "$ROOT"/templates/systemd/*; do
 name="$(basename "$file")"
 sed -e "s|@USER@|$USER|g" -e "s|@HOME@|$HOME|g" "$file" > "$tmp/$name"
 sudo install -m 0644 "$tmp/$name" "/etc/systemd/system/$name"
done
sudo install -d -m 0755 /usr/local/lib/lumi
sudo install -o root -g root -m 0755 "$ROOT/templates/scripts/prepare-display.sh" /usr/local/lib/lumi/prepare-display.sh
if [[ "${ENABLE_POWER:-no}" = yes ]]; then
 sed "s|@USER@|$USER|g" "$ROOT/templates/polkit/49-lumi-power.rules" > "$tmp/49-lumi-power.rules"
 sudo install -o root -g root -m 0644 "$tmp/49-lumi-power.rules" /etc/polkit-1/rules.d/49-lumi-power.rules
 sudo install -d -m 0755 /etc/systemd/system/lumi-display.service.d
 printf '[Service]\nEnvironment="LUMI_POWER_ENABLED=1"\n' > "$tmp/power.conf"
 sudo install -m 0644 "$tmp/power.conf" /etc/systemd/system/lumi-display.service.d/power.conf
fi
sudo systemctl daemon-reload
sudo systemctl enable --now lumi-messagebus.service lumi-core.service lumi-display.service lumi-speech.service lumi-listening.service lumi-weather.timer lumi-weather.path
# Real power operations remain opt-in; existing operator overrides are preserved.
