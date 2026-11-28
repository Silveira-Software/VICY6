# VICY6 — Compatibilidade de GTA VI no PC

O VICY6 é um projeto independente de pesquisa sobre a execução da versão Xbox Series de GTA VI no Windows. Usamos o [VIctory-NVIDIA](https://github.com/trustno1-coder/VIctory-NVIDIA) como camada de compatibilidade e documentamos o que funciona, o que falha e em quais configurações os resultados se repetem.

> Cada avanço documentado. Cada conquista testada.

## Estado atual — 28/11/2026

**O 3D e o controle do personagem já foram observados, mas o desempenho e a estabilidade continuam insuficientes. Não validamos 30 FPS sustentados, nem com geração de quadros.** Há testes com tela preta, cinemática sem imagem, falhas de alocação e crash no carregamento.

O [histórico completo das 26 sessões](docs/testes/2026-11-28-falhas-e-metricas.md) registra as tentativas, configurações conhecidas, erros, recuperações e limitações. Publicamos [métricas em JSON](docs/testes/dados/2026-11-28-resumo.json) e [1.040 janelas em CSV](docs/testes/dados/2026-11-28-janelas.csv), sem duplicar stderr e log interno da mesma sessão.

- **Oficial aquecido:** 8,6 FPS de mediana em 70 janelas; a sala mais densa chegou a 3,5 FPS no painel.
- **Grosterr e ScarlettPort:** telas pretas ou cinemática ausente durante a preparação dos pipelines; nenhum ganho local conclusivo.
- **Acontese com BVH confirmado:** cena incompleta, 1,5 FPS de mediana em três janelas e até 1.625 pipelines em compilação; outra tentativa terminou por falta de memória.
- **FSR 3 2×:** ativação confirmada em parte da execução, sem sustentar a meta. Quality: 6,0 FPS renderizados de mediana em cinco janelas; Performance: 2,5 em três. As cenas são diferentes e a amostra é curta.

Os números acima são médias de janelas de log, filtradas por pelo menos 500 desenhos por quadro. FPS de menu, contador de quadros gerados e resultados de outros computadores não são FPS renderizados de gameplay nesta máquina.

Na [comparação posterior com o Hydra](docs/testes/2026-11-28-hydra-cpu.md), seis rodadas mediram 3.075 intervalos de quadro. O perfil sem THIN e com buffers a partir de 64 KiB registrou **14,2–16,4 FPS renderizados de mediana e 10,65–10,89 de média**, sem geração de quadros. O controle com THIN também chegou a 14,19 de mediana após aquecimento: a diferença não comprova um ganho isolado e fixo de THIN. As transições ainda apresentam quedas fortes. [Dados das seis rodadas](docs/testes/dados/2026-11-28-hydra-cpu.json)

O [teste isolado do KLBF Lab v26.11.6](docs/testes/2026-11-28-klbf-rtx-3060.md) reconheceu suporte a DLSS Super Resolution na RTX 3060, mas encerrou antes do 3D. A leitura dos arquivos do jogo falhou também fora do runtime, com erro de dispositivo inexistente e eventos de disco no Windows. **Não há FPS válido do KLBF**; o teste depende de recuperar o acesso aos arquivos.

## Primeiro marco

Em 28 de novembro de 2026, confirmamos a renderização do cenário e dos personagens em 3D durante o prólogo. O jogador chegou ao primeiro trecho interativo e confirmou que conseguiu movimentar o personagem. É um resultado inicial em uma máquina. As transições entre cenas ainda apresentam picos de tempo de quadro e o desempenho varia bastante ao longo do prólogo.

A primeira execução com cenário visível fechou por falta de memória virtual. Com mais margem de paginação, a repetição passou desse ponto e seguiu renderizando. O [relatório do teste](docs/testes/2026-11-28-rtx-3060.md) reúne a configuração, as medições e os limites do que foi validado.

## Máquina de referência

- **GPU:** NVIDIA GeForce RTX 3060 com 12 GB de VRAM
- **CPU:** AMD Ryzen 5 5500
- **RAM:** 32 GB; o SMBIOS lista um módulo DDR4-3200, hipótese relevante para investigar a largura de banda de memória
- **Sistema:** Windows 11 Pro, build 26300
- **Camada de compatibilidade:** VIctory-NVIDIA [v2026.11.28.01](https://github.com/trustno1-coder/VIctory-NVIDIA/releases/tag/v2026.11.28.01)

## Código-base e cache

O código do VIctory-NVIDIA está vinculado em [`upstream/VIctory-NVIDIA`](upstream/VIctory-NVIDIA) como submódulo Git, fixado no commit `63b902f` da versão testada. Para obter o código-base depois de clonar o VICY6, execute `git submodule update --init`.

O VIctory grava e reaproveita o cache local entre sessões. A [documentação de cache](docs/cache.md) explica como salvar uma cópia local e o que registrar nas próximas rodadas.

## Desempenho e ferramentas experimentais

O [comparativo de desempenho](docs/desempenho.md) reúne as métricas locais e os limites das comparações. Os perfis abaixo automatizam configurações de teste; seus nomes não representam estabilidade, qualidade máxima ou ganho de FPS comprovados.

Ferramentas disponíveis em [`tools/`](tools):

- [`tools/Iniciar-PerfilMaxFps.ps1`](tools/Iniciar-PerfilMaxFps.ps1): inicializador parametrizado para solicitar RT experimental (`MaxRtxRayTracing`), FSR 3 (`MaxQualidadeFsr3`) ou execução sem FG (`Qualidade720p` / `MaxFpsRenderizado`), com seleção de opções conforme CPU/GPU. Confira os recursos efetivamente ativos no log.
- [`tools/Compilar-VictoryZen3.ps1`](tools/Compilar-VictoryZen3.ps1): compilação nativa (`-C target-cpu=znver3`, `AVX2`/`BMI2`/`LZCNT`/`POPCNT` + LTO completo) e aquecimento de pipelines (`warm`).
- [`tools/Medir-Victory.ps1`](tools/Medir-Victory.ps1): extrator de telemetria de logs (FPS P10/mediana/pico, preparação, cópias, refreshes, agrupamento, espera `THIN` e recusas de `card_steps`). Consulte o [protocolo](docs/metodologia.md#medir-o-log-do-victory).
- [`tools/Backup-VictoryCache.ps1`](tools/Backup-VictoryCache.ps1): backup seguro de shaders e biblioteca de pipelines.
- [`tools/Consolidar-Testes.py`](tools/Consolidar-Testes.py): reproduz a exportação das 26 sessões a partir dos logs locais, com hashes SHA-256, percentis e contadores de falha.

## Prioridades

1. Repetir o percurso até o primeiro trecho interativo e medir quanto tempo a sessão permanece estável.
2. Medir o tempo de quadro nos carregamentos e separar o custo da compilação de pipelines, da preparação de comandos e da movimentação de dados.
3. Investigar falhas de renderização e pressão de memória em cenas novas.
4. Comparar perfis de DLSS e, com uma referência estável, avaliar a geração de quadros separadamente do FPS renderizado.

## Contribua

Consulte o [protocolo de testes](docs/metodologia.md) para comparar resultados e abra um [relato de compatibilidade](https://github.com/Silveira-Software/VICY6/issues/new?template=relato-de-compatibilidade.md) com o hardware, a versão do runtime e o ponto em que o problema aparece.

O VICY6 é independente e não tem vínculo com a Rockstar Games. O repositório publica documentação e medições de compatibilidade. Executáveis, arquivos do jogo, saves e chaves ficam fora do projeto.
