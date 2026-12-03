#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
uv="$HOME/.local/bin/uv"
venv="$HOME/.venvs/lumi-stt"
lumi="$HOME/lumi"
lock="$lumi/config/constraints-stt.txt"
manifest="$ROOT/manifests/artifacts.json"
[[ -f "$lock" && -f "$lumi/config/stt.example.json" ]] || { echo 'Execute etapa lumi primeiro.' >&2; exit 1; }
readarray -t values < <(/usr/bin/python3 - "$manifest" <<'PY'
import json, sys
s = json.load(open(sys.argv[1]))["stt"]
for value in (s["python"], s["constraints_sha256"], s["model"]["name"],
              s["model"]["archive"], s["model"]["url"], s["model"]["sha256"]):
    print(value)
PY
)
[[ ${#values[@]} = 6 ]]
version="${values[0]}"
hash="${values[1]}"
model="${values[2]}"
archive="${values[3]}"
url="${values[4]}"
model_hash="${values[5]}"
printf '%s  %s\n' "$hash" "$lock" | sha256sum -c -
"$uv" python install "$version"
[[ -x "$venv/bin/python" ]] || "$uv" venv --python "$version" "$venv"
"$venv/bin/python" -c 'import sys; assert sys.version_info[:3] == (3,12,16)'
"$uv" pip install --python "$venv/bin/python" --only-binary :all: --no-binary srt --no-binary combo-lock -r "$lock" -c "$lock"
"$uv" pip check --python "$venv/bin/python"
mkdir -p "$lumi/models/stt" "$lumi/config"
base="$lumi/models/stt"
tmp="$(mktemp -d "$base/.download.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
if [[ ! -e "$base/$archive" ]]; then
 curl --fail --location --retry 2 --connect-timeout 15 --max-time 600 "$url" -o "$tmp/$archive"
 printf '%s  %s\n' "$model_hash" "$tmp/$archive" | sha256sum -c -
 mv "$tmp/$archive" "$base/$archive"
fi
printf '%s  %s\n' "$model_hash" "$base/$archive" | sha256sum -c -
# Extract only verified archive; compare existing model files without replacing them.
/usr/bin/python3 - "$base" "$archive" "$model" "$tmp" <<'PY'
from pathlib import Path, PurePosixPath
import hashlib, sys, zipfile, stat
base, archive, model, tmp = sys.argv[1:]
base, tmp = Path(base), Path(tmp)
dest = base / model
def digest(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").digest()
with zipfile.ZipFile(base / archive) as z:
    for entry in z.infolist():
        p = PurePosixPath(entry.filename)
        if p.is_absolute() or ".." in p.parts or not p.parts or p.parts[0] != model or stat.S_ISLNK(entry.external_attr >> 16):
            raise ValueError("Entrada ZIP inesperada")
    z.extractall(tmp)
expected = tmp / model
assert expected.is_dir()
if dest.exists() or dest.is_symlink():
    if dest.is_symlink() or not dest.is_dir():
        raise ValueError("Destino STT inválido")
    for p in expected.rglob("*"):
        actual = dest / p.relative_to(expected)
        if actual.is_symlink() or (p.is_dir() and not actual.is_dir()) or (p.is_file() and (not actual.is_file() or digest(p) != digest(actual))):
            raise ValueError(f"Modelo existente diverge: {actual}")
else:
    expected.rename(dest)
PY
[[ -e "$lumi/config/stt.json" ]] || install -m 0600 "$lumi/config/stt.example.json" "$lumi/config/stt.json"
(cd "$lumi" && "$venv/bin/python" -c 'from importlib.metadata import version; from stt.config import STTConfig; assert version("vosk") == "0.3.45"; STTConfig().load(); import vosk; import ovos_bus_client')
echo 'STT provisionado; valide fisicamente após ativar serviços.'
