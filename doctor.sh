#!/usr/bin/env bash
set -u
echo '===== LUMI doctor (read-only) ====='
uname -m
cat /etc/os-release
free -h
swapon --show
df -h /
for cmd in 'measure_temp' 'get_throttled'; do vcgencmd "$cmd" 2>/dev/null || true; done
for unit in lumi-messagebus lumi-core lumi-display lumi-speech lumi-listening lumi-weather.timer lumi-weather.path ollama bluetooth bluealsa; do
 printf '%s: ' "$unit"; systemctl is-active "$unit" || true
done
ls -l /dev/fb* /dev/snd/control* 2>/dev/null || true
echo "===== ALSA ====="
cat /proc/asound/pcm 2>/dev/null || true
aplay -l 2>/dev/null || true
aplay -L 2>/dev/null || true
arecord -l 2>/dev/null || true
udevadm --version 2>/dev/null || true
for card in /proc/asound/card[0-9]*/id; do
 [[ -r "$card" ]] || continue
 id="$(cat "$card")"
 amixer -c "$id" scontents 2>/dev/null || true
done
if [[ -d "$HOME/lumi" ]]; then
 (cd "$HOME/lumi" && /usr/bin/python3 -c 'from ui.providers.audio_selector import AudioSelector; print(AudioSelector().snapshot())') || echo "Diagnóstico de seleção indisponível; verifique configuração e versão."
 if [[ -f "$HOME/lumi/scripts/lumi-speech.py" ]]; then
  /usr/bin/python3 "$HOME/lumi/scripts/lumi-speech.py" --check-output || true
 fi
fi

echo '===== TTS ====='
if [[ -x "$HOME/.venvs/lumi-tts/bin/python" ]]; then
 "$HOME/.venvs/lumi-tts/bin/python" --version
fi
command -v espeak-ng || true
ls -lh "$HOME/lumi/models/tts/"*.onnx* 2>/dev/null || true
ollama ps 2>/dev/null || true

echo '===== STT ====='
if [[ -x "$HOME/.venvs/lumi-stt/bin/python" ]]; then
 "$HOME/.venvs/lumi-stt/bin/python" --version
 (cd "$HOME/lumi" && "$HOME/.venvs/lumi-stt/bin/python" -c 'from importlib.metadata import version; from stt.config import STTConfig; from pathlib import Path; c=STTConfig().load(); print("Vosk:", version("vosk")); print("STT:", c); print("Modelo presente:", (Path("models/stt") / c["model"]).is_dir())') || echo 'STT: diagnóstico indisponível.'
else
 echo 'STT: ambiente ausente.'
fi
systemctl is-enabled lumi-listening.service 2>/dev/null || true
