# Instalação experimental
Não execute em produção sem backup. Use cartão separado e fonte estável. O script exige SHA completo da aplicação e driver, locks reais, versão uv e instalador Ollama revisado. O manifesto fixa o commit da LUMI v0.7.0 e o SHA homologado do driver, além de UV 0.13.10. Use SHA completo verificado, não uma branch móvel. Não há instalação zero-touch homologada.

1. Instale Raspberry Pi OS Lite ARM64 / Debian 13; habilite SSH conforme necessidade, crie usuário normal com sudo, verifique vcgencmd get_throttled (0x0).
2. Clone lumi-config, copie manifests/versions.env.example para local.env. Preencha SHA de lumi e LCD-show; use versão uv observada e obtenha binário ARM64 da release oficial, verificando checksum. Coloque em ~/.local/bin/uv.
3. Os locks Python homologados no protótipo estão em manifests/locks (34 pacotes Bus, 71 Core). Deixe BUS_LOCK, CORE_LOCK e CONSTRAINTS vazios em local.env para usar esses arquivos. O preflight verifica SHA256SUMS. Overrides opcionais devem apontar para arquivos absolutos revisados pelo operador; os checksums do repositório não cobrem esses overrides. As duas skills próprias são instaladas separadamente a partir do SHA da LUMI. Os locks fixam versões, não hashes dos wheels; reinstalação limpa ainda não homologada.
4. Revise o instalador oficial Ollama da versão 0.40.18 e seu checksum; confirme que ele instala a versão correta. Os hashes observados estão em manifests/artifacts.json. O instalador valida os binários UV e Ollama, o script Ollama e os digests/size dos modelos após pull. Se uma tag mudar, a instalação falha: isso não garante disponibilidade do modelo antigo nem dos binários. Os hashes são do protótipo, não uma autenticação independente de origem. O instalador precisa ser revisado antes da execução; mantenha cópias confiáveis dos artefatos. Versões APT são apenas referência de auditoria; atualizações de segurança não são bloqueadas.
5. Execute bash install.sh --dry-run. Configure memória (memory.md), LCD (lcd.md), então execute etapas com bash install.sh --only NOME ou --apply. Para retomar, após revisar o estado existente e backup, use ALLOW_EXISTING=yes em local.env. Não é mecanismo automático de rollback.
6. Faça logout/login após alteração de grupos; verifique acesso a framebuffer/input/audio. Calibração por unidade obrigatória. Comandos reais de energia permanecem desabilitados por padrão; ENABLE_POWER=yes é opção explícita após revisão.
7. Execute bash doctor.sh e docs/validation.md. Não considere sucesso de serviço equivalente a teste físico.

O script não altera fstab ou boot config automaticamente. A regra Polkit é instalada somente com ENABLE_POWER=yes. Não sobrescreva uma instalação ativa. Templates Systemd podem substituir unidades existentes apenas após autorização local explícita.

O provisionamento de áudio preserva config/audio.json existente e instala o template somente quando ausente. Valide os dispositivos pelo touchscreen; consulte [áudio](audio.md).

A etapa `tts` sucede `lumi` e precede `services`. Consulte [TTS](tts.md). O provisionamento precisa de rede para baixar dependências e modelos; Ollama e MessageBus são isolados após instalação. Não aplique sobre o protótipo homologado.

A etapa `stt` sucede `tts`. Consulte [STT](stt.md). O modelo e os locks são verificados por SHA-256 observado no protótipo. A etapa também valida as gramáticas de wake word e preserva preferências locais. O Listening Service é habilitado na etapa `services` e aplica as preferências salvas a cada inicialização.

### Bluetooth opcional para TTS

Para um checkout LUMI com BT-AUDIO-01, habilite `ENABLE_BLUETOOTH_AUDIO=yes` em `local.env` e consulte [Áudio](audio.md) para configurar a caixa já pareada e rodar o diagnóstico. Preserve `/etc/asound.conf` e o JSON de instalações existentes. Em um Pi já provisionado com a pilha BlueZ/BlueALSA, aplique apenas o candidato e suas preferências locais.
