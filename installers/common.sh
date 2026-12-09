# shellcheck shell=bash
fail(){ echo "$*" >&2; exit 1; }
require(){ command -v "$1" >/dev/null || fail "Ausente: $1"; }
pin(){ [[ "$1" =~ ^[0-9a-f]{40}$ ]] || fail 'Informe SHA Git completo e verificado.'; }
clone_pin(){
 local url="$1" dest="$2" ref="$3"
 pin "$ref"
 if [[ -e "$dest" ]]; then
  [[ -d "$dest/.git" ]] || fail "Diretório existente: $dest"
  [[ "$(git -C "$dest" rev-parse HEAD)" = "$ref" ]] || fail "Ref diferente: $dest"
  [[ -z "$(git -C "$dest" status --porcelain --untracked-files=no)" ]] || fail "Alterações locais: $dest"
 else
  git clone --no-checkout "$url" "$dest"
  git -C "$dest" checkout --detach "$ref"
 fi
}
preflight(){
 [[ "$(uname -m)" = aarch64 ]] || fail 'ARM64 necessário.'
 grep -q '^VERSION_ID="13"' /etc/os-release || fail 'Debian 13 necessário.'
 [[ -r /proc/device-tree/model ]] && grep -aq 'Raspberry Pi 3 Model B' /proc/device-tree/model || fail 'Hardware fora da baseline.'
 [[ "${ENABLE_BLUETOOTH_AUDIO:-no}" =~ ^(yes|no)$ ]] || fail 'ENABLE_BLUETOOTH_AUDIO deve ser yes ou no.'
 require sudo; require git; require vcgencmd
 [[ "$(vcgencmd get_throttled)" = throttled=0x0 ]] || fail 'Alimentação: resolva subtensão/throttling antes da instalação.'
 pin "${LUMI_REF:-}"; pin "${LCD_REF:-}"
 [[ -n "${UV_VERSION:-}" ]] || fail 'Versão uv não registrada.'
 [[ -x "$HOME/.local/bin/uv" ]] || fail 'Instale previamente uv verificado (docs/installation.md).'
 /usr/bin/python3 "$ROOT/scripts/verify-artifacts.py" --uv "$HOME/.local/bin/uv" || fail 'Binário uv fora da baseline.'
 [[ "$("$HOME/.local/bin/uv" --version | awk '{print $2}')" = "$UV_VERSION" ]] || fail 'Versão uv diferente.'
 (cd "$ROOT/manifests/locks" && sha256sum -c SHA256SUMS) || fail 'Integridade dos locks versionados falhou.'
 for f in "${BUS_LOCK:-}" "${CORE_LOCK:-}" "${CONSTRAINTS:-}"; do [[ -n "$f" && -f "$f" && -r "$f" ]] || fail 'Locks homologados ausentes ou ilegíveis.'; done
 if [[ "$BUS_LOCK" != "$ROOT/manifests/locks/bus.txt" || "$CORE_LOCK" != "$ROOT/manifests/locks/core.txt" || "$CONSTRAINTS" != "$ROOT/manifests/locks/constraints-stable.txt" ]]; then
  echo 'AVISO: locks personalizados; integridade e compatibilidade sob responsabilidade do operador.' >&2
 fi
 if [[ -e "$HOME/lumi" || -e "$HOME/LCD-show" || -e "$HOME/.venvs/ovos" || -e "$HOME/.venvs/ovos312" || -e /etc/systemd/system/lumi-display.service ]]; then
  [[ "${ALLOW_EXISTING:-no}" = yes ]] || fail 'Instalação existente: faça backup; ALLOW_EXISTING=yes somente após revisão.'
 fi
 if [[ ! -x /usr/local/bin/ollama ]] && ! command -v ollama >/dev/null; then
  [[ -f "${OLLAMA_INSTALLER:-}" && "${OLLAMA_INSTALLER_SHA256:-}" =~ ^[0-9a-f]{64}$ ]] || fail 'Instalador Ollama revisado e checksum necessários.'
  printf '%s  %s\n' "$OLLAMA_INSTALLER_SHA256" "$OLLAMA_INSTALLER" | sha256sum -c -
 fi
}
system(){
 local -a packages
 mapfile -t packages < "$ROOT/manifests/apt-packages.txt"
 if [[ "${ENABLE_BLUETOOTH_AUDIO:-no}" = yes ]]; then
  packages+=(bluez bluez-alsa-utils libasound2-plugin-bluez)
 fi
 sudo apt-get update
 sudo apt-get install -y "${packages[@]}"
 if [[ "${ENABLE_BLUETOOTH_AUDIO:-no}" = yes ]]; then
  sudo systemctl enable --now bluetooth.service bluealsa.service
 fi
 sudo usermod -aG audio,video,input "$USER"
}
memory(){ bash "$ROOT/installers/memory.sh"; }
python(){
 local uv="$HOME/.local/bin/uv"
 mkdir -p "$HOME/.venvs"
 [[ -x "$HOME/.venvs/ovos/bin/python" ]] || /usr/bin/python3 -m venv "$HOME/.venvs/ovos"
 "$uv" python install "$PYTHON312_VERSION"
 [[ -x "$HOME/.venvs/ovos312/bin/python" ]] || "$uv" venv --python "$PYTHON312_VERSION" "$HOME/.venvs/ovos312"
}
lcd(){
 clone_pin https://github.com/fexdelux/LCD-show.git "$HOME/LCD-show" "$LCD_REF"
 echo 'Driver clonado. Execute a instalação homologada LCD35-lite-show conforme docs/lcd.md; reinício e calibração são etapas manuais.'
 local fb found=no
 for fb in /sys/class/graphics/fb[0-9]*; do
  [[ -r "$fb/name" ]] || continue
  if [[ "$(cat "$fb/name")" = fb_ili9486 && -c "/dev/${fb##*/}" ]]; then found=yes; break; fi
 done
 [[ "$found" = yes && -s "$HOME/lumi-touch.json" ]] || fail 'LCD/calibração pendentes; retome após homologação.'
}
ollama(){
 if ! command -v ollama >/dev/null; then
  /usr/bin/python3 "$ROOT/scripts/verify-artifacts.py" --installer "$OLLAMA_INSTALLER"
  OLLAMA_VERSION="$OLLAMA_VERSION" bash "$OLLAMA_INSTALLER"
 fi
 /usr/bin/python3 "$ROOT/scripts/verify-artifacts.py" --ollama "$(command -v ollama)"
 ollama --version | grep -F "$OLLAMA_VERSION" || fail 'Versão Ollama diferente.'
 sudo install -d /etc/systemd/system/ollama.service.d
 sudo install -m 0644 "$ROOT/templates/ollama/lumi.conf" /etc/systemd/system/ollama.service.d/lumi.conf
 # Temporarily permit model provisioning only; restore isolation on exit.
 sudo systemctl daemon-reload
 sudo systemctl enable --now ollama
 sudo systemctl restart ollama
 # Pull only during installation, with network access explicitly enabled.
 (
  trap 'sudo systemctl set-property --runtime ollama.service IPAddressDeny=any IPAddressAllow=localhost' EXIT
  sudo systemctl set-property --runtime ollama.service IPAddressDeny= IPAddressAllow=
  ollama pull qwen2.5:0.5b
  ollama pull smollm2:135m-instruct-q4_0
  /usr/bin/python3 "$ROOT/scripts/verify-artifacts.py" --models
 )
 sudo systemctl set-property ollama.service IPAddressDeny=any IPAddressAllow=localhost
}
openvoiceos(){
 local uv="$HOME/.local/bin/uv"
 "$uv" pip install --python "$HOME/.venvs/ovos/bin/python" -r "$BUS_LOCK"
 "$uv" pip install --python "$HOME/.venvs/ovos312/bin/python" -c "$CONSTRAINTS" -r "$CORE_LOCK"
 "$uv" pip check --python "$HOME/.venvs/ovos/bin/python"
 "$uv" pip check --python "$HOME/.venvs/ovos312/bin/python"
 mkdir -p "$HOME/.config/mycroft"
 if [[ ! -e "$HOME/.config/mycroft/mycroft.conf" ]]; then cp "$ROOT/templates/openvoiceos/mycroft.conf" "$HOME/.config/mycroft/mycroft.conf"; fi
}
lumi(){
 clone_pin https://github.com/fexdelux/lumi.git "$HOME/lumi" "$LUMI_REF"
 mkdir -p "$HOME/lumi/"{config,cache,logs}
 local uv="$HOME/.local/bin/uv"
 for skill in lumi-identity lumi-fallback; do "$uv" pip install --python "$HOME/.venvs/ovos312/bin/python" --no-deps --no-build-isolation --reinstall "$HOME/lumi/skills/$skill"; done
 for name in display weather; do
  [[ -e "$HOME/lumi/config/$name.json" ]] || cp "$ROOT/templates/display/$name.json" "$HOME/lumi/config/$name.json"
 done
 if [[ ! -e "$HOME/lumi/config/audio.json" && ! -L "$HOME/lumi/config/audio.json" ]]; then
  if [[ "${ENABLE_BLUETOOTH_AUDIO:-no}" = yes ]]; then
   (cd "$HOME/lumi" && /usr/bin/python3 - "$ROOT/templates/display/audio.json" \
     "${BLUETOOTH_AUDIO_ADDRESS:-}" "${BLUETOOTH_AUDIO_PCM:-lumi_speaker}" <<'PYTHON'
import json
import sys
from pathlib import Path

from ui.providers.audio_config import AudioConfig

template, address, pcm = sys.argv[1:]
data = json.loads(Path(template).read_text())
data["bluetooth"].update(enabled=True, address=address, pcm=pcm)
AudioConfig("config/audio.json").save(data)
PYTHON
   )
  else
   cp "$ROOT/templates/display/audio.json" "$HOME/lumi/config/audio.json"
  fi
 fi
 touch "$HOME/lumi/cache/weather.request"
}
tts(){ bash "$ROOT/installers/tts.sh"; }
stt(){ bash "$ROOT/installers/stt.sh"; }
data(){ (cd "$HOME/lumi/data/import" && sha256sum -c SHA256SUMS); /usr/bin/python3 "$HOME/lumi/scripts/import-municipios.py"; }
services(){ bash "$ROOT/installers/services.sh"; }
validation(){ bash "$ROOT/doctor.sh"; }
