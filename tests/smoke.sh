#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
for file in install.sh doctor.sh installers/*.sh tests/*.sh templates/scripts/*.sh; do bash -n "$file"; done
bash install.sh --dry-run
python3 -m json.tool templates/openvoiceos/mycroft.conf >/dev/null
python3 -m json.tool templates/display/display.json >/dev/null
python3 -m json.tool templates/display/weather.json >/dev/null
python3 -m json.tool templates/display/audio.json >/dev/null
grep -Fq 'Requires=lumi-messagebus.service lumi-display-prepare.service' templates/systemd/lumi-display.service
grep -Fq 'ExecStart=/usr/local/lib/lumi/prepare-display.sh' templates/systemd/lumi-display-prepare.service
(cd manifests/locks && sha256sum -c SHA256SUMS)
python3 - <<'PY'
import re
from pathlib import Path
for name, count in [('bus.txt', 34), ('core.txt', 71)]:
    lines = Path('manifests/locks', name).read_text().splitlines()
    assert len(lines) == count, name
    assert all(re.fullmatch(r'[A-Za-z0-9_.-]+==[A-Za-z0-9_.!+~-]+', line) for line in lines), name
    names = [re.sub(r'[-_.]+', '-', line.split('==')[0]).lower() for line in lines]
    assert len(set(names)) == count, name
    assert not any(n.startswith('lumi-skill-') for n in names), name
    print(f'{name}: {count} pinned packages OK')
PY
grep -Fxq 'StartLimitIntervalSec=60s' templates/systemd/lumi-weather.service
grep -Fxq 'StartLimitBurst=20' templates/systemd/lumi-weather.service
grep -Fxq 'TriggerLimitIntervalSec=60s' templates/systemd/lumi-weather.path
grep -Fxq 'TriggerLimitBurst=10' templates/systemd/lumi-weather.path
grep -Fxq 'OnCalendar=*-*-* *:0/5:00' templates/systemd/lumi-weather.timer
/usr/bin/python3 scripts/verify-artifacts.py --manifest-only
grep -Fq 'lumi tts stt data services' install.sh
grep -Eq '^LUMI_REF=[0-9a-f]{40}$' manifests/versions.env.example
grep -Fq 'verify-stt-runtime.py' installers/stt.sh
grep -Fq 'enable --now' installers/services.sh
grep -Fq 'lumi-listening.service' installers/services.sh
grep -Fxq 'Requires=lumi-messagebus.service' templates/systemd/lumi-listening.service
grep -Fxq 'WantedBy=multi-user.target' templates/systemd/lumi-listening.service
python3 -m unittest discover -s tests -p test_verify_stt_runtime.py
grep -Fxq 'espeak-ng' manifests/apt-packages.txt
grep -Fxq 'Environment="OLLAMA_KEEP_ALIVE=-1"' templates/ollama/lumi.conf
for file in templates/ollama/lumi.conf templates/systemd/lumi-messagebus.service templates/systemd/lumi-speech.service templates/systemd/lumi-listening.service; do
 grep -Fxq 'IPAddressDeny=any' "$file"
 grep -Fxq 'IPAddressAllow=localhost' "$file"
done
grep -Fq 'lumi-speech.service' installers/services.sh
python3 - <<'PY'
import json,re
from pathlib import Path
voices=json.loads(Path('manifests/artifacts.json').read_text())['tts']['voices']
assert {v['name'] for v in voices} == {'pt_BR-faber-medium.onnx','pt_BR-faber-medium.onnx.json'}
assert all(re.fullmatch('[0-9a-f]{64}',v['sha256']) for v in voices)
PY
echo 'Smoke estático OK; não valida hardware nem instalação.'
