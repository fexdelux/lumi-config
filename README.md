# LUMI Config

Baseline experimental de provisionamento para Raspberry Pi 3 ARM64, Debian 13. Aplicação: https://github.com/fexdelux/lumi. Driver: https://github.com/fexdelux/LCD-show.

Execute `bash install.sh --dry-run` ou `bash doctor.sh`. Consulte [instalação](docs/installation.md), [arquitetura](docs/architecture.md) e [validação](docs/validation.md). Instalação limpa não homologada; não execute em produção sem backup. TTS incluído; STT e wake word não incluídos. Meteorologia opcional, IA local. Não versionar credenciais nem calibração.

## Dynamic Audio
Compatibilidade de provisionamento com o código funcional LUMI v0.3.8, homologado no protótipo. Consulte [áudio](docs/audio.md). Instalação limpa ainda experimental; tag v0.3.8 publicada.

## Text-to-Speech — alpha.7
Referência fixada no commit da LUMI 0.5.0. Piper Faber Medium, eSpeak NG, Speech Service e Ollama residente. Instalação limpa pendente. Veja [TTS](docs/tts.md).
