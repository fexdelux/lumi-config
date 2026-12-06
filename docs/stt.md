# Provisionamento STT e wake word
Baseline: Raspberry Pi 3 ARM64, Debian 13, Python 3.12.16, Vosk 0.3.45, candidato LUMI 1c611122996fab8e75cb5a659f2106596c83121e.
Execute `bash install.sh --only stt` após a etapa lumi em instalação de teste com alimentação estável. A etapa exige rede para dependências e modelo quando ausentes. O lock e o ZIP são verificados pelos hashes observados em manifests/artifacts.json (não são atestação independente do fornecedor). Os pacotes fixam versões, não hashes de wheels; srt e combo-lock admitem builds de fonte como no protótipo. Instalação limpa ainda não homologada.
O instalador preserva stt.json, valida seu conteúdo e compara arquivos existentes do modelo ao ZIP verificado. Quando o arquivo de preferências está ausente, instala os padrões privados de forma atômica. Wake word começa desativada com Lumi (alias `lume`); Luna (alias `luna`) também é oferecida no touchscreen. Configurações legadas usam esses padrões sem regravação automática. Não substitui modelo divergente. Mantém o ZIP para auditoria. O modelo ocupa cerca de 52 MiB extraído e 31 MiB compactado. A extração usa espaço temporário.
A etapa services instala e habilita lumi-listening.service com acesso de rede restrito ao localhost. O serviço usa ALSA, MessageBus e ambiente ~/.venvs/lumi-stt. Não execute sobre o protótipo ativo sem backup e revisão.
Validação: doctor.sh, systemctl is-active lumi-listening.service, journalctl -u lumi-listening.service, interação pelo botão Falar, feedback de transcrição vazia, configuração persistente, reboot e teste offline. Diagnóstico de transcrições STT desativado por padrão; logs próprios do OVOS são independentes.
Não relaxar preflight de energia. TD-001 (precisão e latência) permanece no backlog. A homologação física, testes de concorrência entre interações e instalação limpa permanecem pendentes.

## Verificação da wake word

No Pi já provisionado, execute na raiz do lumi-config:

```bash
"$HOME/.venvs/lumi-stt/bin/python" scripts/verify-stt-runtime.py --lumi-root "$HOME/lumi"
systemctl is-enabled lumi-listening.service
systemctl is-active lumi-listening.service
```

O verificador usa os artefatos instalados e carrega as gramáticas possíveis sem abrir o microfone. No touchscreen, escolha Configurações → Áudio → Escuta e diagnóstico (STT), ative a wake word, selecione o nome e confirme a interação. Depois de um reinício autorizado do serviço, verifique se o nome e a preferência salvos voltaram a valer. Confirme também o push-to-talk e a desativação da escuta contínua. Não há unidade adicional para wake word.
