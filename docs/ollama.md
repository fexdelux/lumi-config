# Ollama
Runtime nativo 0.40.18 CPU-only, loopback, uma geração paralela, um modelo carregado, keep_alive=-1, contexto512, cloud desabilitada via variável (verificar logs). Modelos qwen2.5:0.5b e smollm2:135m-instruct-q4_0. No protótipo bibliotecas CUDA foram removidas após teste; o instalador não remove arquivos automaticamente. Registre digest de modelos e checksums do runtime antes de release reproduzível. Não use fonte instável para inferência.

O modelo fica residente após a primeira geração, não é pré-carregado no boot. A etapa Ollama permite rede durante pull e restaura isolamento ao terminar. Não execute pull no runtime isolado sem revisão administrativa.
