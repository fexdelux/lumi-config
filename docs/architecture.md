# Arquitetura LUMI Genesis
Baseline de 27/11/2026: Raspberry Pi 3 Model B Rev 1.2, Cortex-A53 ARM64, 904 MiB úteis, Debian 13 Lite. Sem X11, Wayland, Docker, GPU ou computador externo obrigatório.

UI Python 3.13/Pillow → framebuffer SPI ILI9486 RGB565 480×320 (framebuffer ILI9486 descoberto dinamicamente), toque ADS7846 via evdev. MessageBus local 127.0.0.1:8181 em venv separado. Core Python 3.12.16 → Identity Skill determinística e Fallback Skill → Ollama 127.0.0.1:11434. Qwen2.5 0.5B e SmolLM2 135M. SQLite local para catálogo de municípios; Open-Meteo opcional, cache validado por identidade geográfica. ALSA direto, sem servidor de som.

UI v0.3.8 (código funcional homologado; tag publicada): Home, Tela, Clima, Rede, Áudio, Sistema, Apps e Skills. Providers, controladores e renderizadores separados. Estado de voz via bus. Inventário via metadados de entry points, não prova de carregamento das skills.

STT, TTS e wake word ainda não implementados. VPS somente extensão opcional futura.

Áudio: configuração persistente, seleção dinâmica ALSA, descoberta de mixers, diagnósticos assíncronos e monitor UDEV integrado ao Display.

Na integração opcional BT-AUDIO-01, a saída TTS usa ALSA `plug` → BlueALSA → BlueZ → caixa A2DP. A captura USB continua no dispositivo de entrada do STT. Consulte [Áudio](audio.md) para as opções de provisionamento.
