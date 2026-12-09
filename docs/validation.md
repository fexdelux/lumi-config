# Homologação
Evidências do protótipo: UI v0.3.7 iniciou e navegou nas duas skills; RSS 48272 KiB (~47,14 MiB), 577 MiB disponíveis, CPU média acumulada 14% durante 55 s de testes. Inventário 605,81 ms. Mixer: 51,44 ms para três controles; alterações reais do volume, captura e AGC confirmadas. Consulta local Qwen anterior ~2,4 tokens/s; tempos variam com carregamento e prompt.
- [ ] Instalação limpa em cartão separado, sem intervenção não documentada.
- [ ] Driver, cores, calibração, navegação e brilho.
- [ ] Serviços ativos, bus loopback, Core pronto, identity determinística.
- [ ] Fallback local após fonte estável; medir latência e memória.
- [ ] Clima: alteração cidade, cache correto, falha offline, recuperação e limites de chamadas.
- [x] Protótipo: mixer, captura/reprodução física, seleção, hot-plug, cancelamento e recuperação real UDEV.
- [ ] Instalação limpa: repetir homologação de áudio e verificar persistência após shutdown.
- [ ] Skills: detalhes, atualização, paginação com mais de três itens.
- [ ] Simulação de energia, cancelamento em evento OVOS; regra Polkit reforçada e execução real somente depois de resolver fonte.
- [ ] Reboot, persistência, teste offline ponta a ponta e recuperação.
Pendências: start-limit-hit de weather.path sob chamadas repetidas, proteção global, atualização repetida do inventário, reconexão touch, timeout de parada Core, firewall efetivo, alimentação histórica 0x50000.

Evidência de 27/11/2026: 39 testes automatizados, 11 verificações finais de touchscreen e 4 verificações de proteção JSON aprovados. Display em repouso: 1,33% de um núcleo em 30 s; 557 MiB disponíveis, swap zero. Não é teste prolongado nem validação de instalação limpa.

## STT candidato 0.6.0
- [x] Protótipo: 163 testes automatizados e ciclo de feedback sonoro correlacionado.
- [ ] Instalação limpa STT, verificação de artefatos e idempotência.
- [ ] Reboot e interação física offline.
- [ ] Bloqueio de captura durante feedback e isolamento de eventos de outras interações.
- [ ] Alimentação sem subtensão/throttling; não relaxar preflight.

## Wake word v0.7.0

- [x] Verificador de runtime STT executado no Pi com as gramáticas de Lumi e Luna.
- [ ] Em instalação limpa em cartão separado, confirme wake desativada por padrão e serviço de escuta habilitado.
- [x] O verificador da etapa STT preservou byte a byte a configuração existente em um ambiente isolado no Pi.
- [x] O mantenedor homologou a WW-11. O Pi retomou a preferência salva e concluiu uma interação após iniciar com o Wi-Fi desligado.
- [ ] Valide execução offline e métricas nas etapas WW-12 e WW-13.

## Saída Bluetooth BT-AUDIO-01 — candidato

- [x] Infraestrutura BlueZ + BlueALSA, A2DP/SBC e PCM `lumi_speaker` homologados pelo mantenedor no Pi 3.
- [ ] Aplicar o candidato e confirmar TTS, microfone USB e wake word → STT → Ollama → TTS com a caixa.
- [ ] Desligar e religar a caixa, repetir com fallback explícito e confirmar a recuperação após reboot. Conferir persistência do JSON e ausência de autoativação.
- [ ] Registrar o aceite do operador após o roteiro em `~/lumi/docs/BLUETOOTH-AUDIO.md`.
