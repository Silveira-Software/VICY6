# VICY6 — Compatibilidade de GTA VI no PC

O VICY6 é um projeto independente de pesquisa sobre a execução da versão Xbox Series de GTA VI no Windows. Usamos o [VIctory-NVIDIA](https://github.com/trustno1-coder/VIctory-NVIDIA) como camada de compatibilidade e documentamos o que funciona, o que falha e em quais configurações os resultados se repetem.

> Cada avanço documentado. Cada conquista testada.

## Primeiro marco

Em 28 de novembro de 2026, confirmamos a renderização do cenário e dos personagens em 3D durante o prólogo. O jogador chegou ao primeiro trecho interativo e confirmou que conseguiu movimentar o personagem. É um resultado inicial em uma máquina. As transições entre cenas ainda apresentam picos de tempo de quadro e o desempenho varia bastante ao longo do prólogo.

A primeira execução com cenário visível fechou por falta de memória virtual. Com mais margem de paginação, a repetição passou desse ponto e seguiu renderizando. O [relatório do teste](docs/testes/2026-11-28-rtx-3060.md) reúne a configuração, as medições e os limites do que foi validado.

## Máquina de referência

- **GPU:** NVIDIA GeForce RTX 3060 com 12 GB de VRAM
- **CPU:** AMD Ryzen 5 5500
- **RAM:** 32 GB
- **Sistema:** Windows 11 Pro, build 26300
- **Camada de compatibilidade:** VIctory-NVIDIA [v2026.11.28.01](https://github.com/trustno1-coder/VIctory-NVIDIA/releases/tag/v2026.11.28.01)

## Código-base e cache

O código do VIctory-NVIDIA está vinculado em [`upstream/VIctory-NVIDIA`](upstream/VIctory-NVIDIA) como submódulo Git, fixado no commit `63b902f` da versão testada. Para obter o código-base depois de clonar o VICY6, execute `git submodule update --init`.

O VIctory grava e reaproveita o cache local entre sessões. A [documentação de cache](docs/cache.md) explica como salvar uma cópia local e o que registrar nas próximas rodadas.

## Desempenho na RTX 3060

O [comparativo de desempenho](docs/desempenho.md) reúne os relatos do PortWatch, as medições na nossa máquina e a próxima hipótese a testar. O [medidor de logs](tools/Medir-Victory.ps1) extrai FPS renderizado, tempo de quadro e custos de preparação e cópia. O [protocolo](docs/metodologia.md#medir-o-log-do-victory) mostra como usá-lo.

## Prioridades

1. Repetir o percurso até o primeiro trecho interativo e medir quanto tempo a sessão permanece estável.
2. Medir o tempo de quadro nos carregamentos e separar o custo da compilação de pipelines, da preparação de comandos e da movimentação de dados.
3. Investigar falhas de renderização e pressão de memória em cenas novas.
4. Comparar perfis de DLSS e, com uma referência estável, avaliar a geração de quadros separadamente do FPS renderizado.

## Contribua

Consulte o [protocolo de testes](docs/metodologia.md) para comparar resultados e abra um [relato de compatibilidade](https://github.com/Silveira-Software/VICY6/issues/new?template=relato-de-compatibilidade.md) com o hardware, a versão do runtime e o ponto em que o problema aparece.

O VICY6 é independente e não tem vínculo com a Rockstar Games. O repositório publica documentação e medições de compatibilidade. Executáveis, arquivos do jogo, saves e chaves ficam fora do projeto.
