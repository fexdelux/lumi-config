# Text-to-Speech

Baseline LUMI 0.5.0, Raspberry Pi 3 ARM64. Python 3.12.16 separado em ~/.venvs/lumi-tts; dependências fixadas no arquivo config/constraints-tts.txt da aplicação. Piper 1.8.0, Faber Medium pt-BR e eSpeak NG. Somente Faber é baixado; hashes observados em manifests/artifacts.json, não autenticação independente da origem. Configuração existente preservada. Speech Service iniciado por systemd, acesso apenas localhost. Cache padrão 50 MiB. Ollama residente com keep_alive=-1; síntese inédita pode aumentar uso de swap. Instalação limpa e teste prolongado ainda pendentes.
