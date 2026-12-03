#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
uv="$HOME/.local/bin/uv"
venv="$HOME/.venvs/lumi-tts"
lumi="$HOME/lumi"
[[ -f "$lumi/config/constraints-tts.txt" && -f "$lumi/config/speech.example.json" ]] || { echo 'Execute etapa lumi primeiro.' >&2; exit 1; }
"$uv" python install "${PYTHON312_VERSION:-3.12.16}"
[[ -x "$venv/bin/python" ]] || "$uv" venv --python "${PYTHON312_VERSION:-3.12.16}" "$venv"
"$venv/bin/python" -c 'import sys; assert sys.version_info[:3] == (3,12,16)'
"$uv" pip install --python "$venv/bin/python" --only-binary :all: -r "$lumi/config/constraints-tts.txt"
"$uv" pip check --python "$venv/bin/python"
mkdir -p "$lumi/models/tts" "$lumi/config"
tmp="$(mktemp -d "$lumi/models/tts/.download.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
/usr/bin/python3 - "$ROOT/manifests/artifacts.json" <<'PY' > "$tmp/SHA256SUMS"
import json, sys
for item in json.load(open(sys.argv[1]))["tts"]["voices"]:
    print(item["sha256"], " ", item["name"], sep="")
PY
# Hugging Face model path; content must match the observed SHA256.
base=https://huggingface.co/rhasspy/piper-voices/resolve/main/pt/pt_BR/faber/medium
while read -r hash name; do
 dest="$lumi/models/tts/$name"
 if [[ -e "$dest" ]]; then
  printf '%s  %s\n' "$hash" "$dest" | sha256sum -c -
 else
  curl --fail --location --retry 2 --connect-timeout 15 --max-time 600 "$base/$name" -o "$tmp/$name"
  printf '%s  %s\n' "$hash" "$tmp/$name" | sha256sum -c -
  mv "$tmp/$name" "$dest"
 fi
done < "$tmp/SHA256SUMS"
[[ -e "$lumi/config/speech.json" ]] || install -m 0600 "$lumi/config/speech.example.json" "$lumi/config/speech.json"
command -v espeak-ng >/dev/null
echo 'TTS provisionado; valide fisicamente após ativar serviços.'
