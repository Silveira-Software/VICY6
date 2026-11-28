# 28/11/2026 — Histórico de falhas, tentativas e métricas

Este levantamento consolida **26 sessões locais identificadas**, incluindo tentativas sem cena 3D utilizável. A base contém **1.040 janelas com pelo menos 500 desenhos por quadro** e dois monitoramentos de memória. Os registros disponíveis vão da inicialização da manhã às tentativas de FSR 3 iniciadas às 14h. Os horários deste texto são de Brasília, **UTC−03:00**; os dados de telemetria preservam UTC.

**Resultado atual:** cenário e personagens chegaram a renderizar, e o jogador relatou controle do personagem. A estabilidade e o desempenho continuam insuficientes. Os testes não comprovaram 30 FPS sustentados, RT completo com imagem íntegra nem ganho geral dos perfis experimentais.

Os IDs T01–T26 identificam as fontes, não uma sequência cronológica rígida: algumas sessões se sobrepõem. Stderr e log interno da mesma execução são contados uma vez. A existência de duas fontes de uma sessão não constitui repetição independente.

## Ambiente e configuração de referência

- Ryzen 5 5500, 6 núcleos e 12 threads; RTX 3060 12 GB; 32 GB de RAM.
- Windows 11 Pro build 26300; driver NVIDIA 621.40.
- Título Xbox Series 1.0.2.1; perfil Series S na referência, Series X em uma tentativa inicial.
- VIctory-NVIDIA oficial `v2026.11.28.01`, commit `63b902fe1720a5188ee79d94a88c8de0470f6349`. SHA-256 do executável oficial usado pelo perfil FSR 3: `49cebc4fac51cede9c8cca151c37f34c82d4733aa95093ab3bea9af9d60fbb33`.
- Alternativas: Grosterr `ec4794610fb31f160a18d353ab4201fd2a9b4b24`, ScarlettPort v0.5.7 e AconteseNvidia v0.2.4. O Hydra `85e7e07` estava em preparação, sem resultado local concluído neste corte.
- Referência depois da recuperação: Series S, DLSS Performance, limite solicitado de 30 FPS, geração de quadros desligada, dois workers, THIN=0 e JOIN_PARTS=1. ASYNC_SUBMIT foi ligado nas rodadas indicadas.

As opções variaram ao longo do dia. O JSON preserva os switches permitidos encontrados no cabeçalho de cada fonte; um mapa vazio significa cabeçalho ausente, não opções desligadas. Scripts atuais podem ter sido editados depois da execução e não substituem o registro da sessão.

## Preparação e bloqueios anteriores ao 3D

Na abertura direta do título, apareceram dependências do ambiente Xbox (`d3d12_xs.dll`, `xmem.dll`, `chad.dll` e `xg_xs.dll`). Pela camada de compatibilidade, o log passou a registrar **zero imports ausentes**. Isso valida a resolução das dependências observadas, não a execução completa do jogo.

O VILauncher também não detectava corretamente o Rust. O winget já estava disponível (`1.29.380`), mas a tentativa de instalar/atualizar Rust terminou com `0x8a15002b`, informando pacote instalado sem atualização disponível. O ambiente foi corrigido para usar o toolchain `1.98.1-x86_64-pc-windows-msvc`; o launcher passou a reconhecer Rust/Cargo. Essa correção de instalação não é um ganho medido de FPS.

O aquecimento `warm --used` registrou **1.509 pipelines preparados em 327 s**, sem pipeline ausente ou processo de compilação encerrado nessa etapa. Tempos por pipeline: mediana **238,5 ms**, P90 **2.379,1 ms**, P99 **7.144,8 ms**, máximo **13.288 ms**. A soma de trabalho paralelo foi **1.257 s** e não deve ser confundida com o tempo decorrido de 327 s.

## Primeiras execuções e falta de memória

### T01 — boot bloqueado por memória virtual

A inicialização resolveu as dependências e falhou no erro Windows **1455**; o console também registrou exceção **`0x80000003`**. O diagnóstico local registrou tentativa de alocar **4.170.186.752 bytes**, com **47.976 MiB comprometidos de 49.915 MiB** no sistema. Esses MiB pertencem ao boot inicial, não ao CSV posterior de 43,84 GiB. Não houve medição válida de gameplay.

### T02 — repetição depois de fechar aplicativos, por volta de 08h20

A execução chegou ao seletor de jogador. O bloqueio imediato de memória não reapareceu nessa observação. Chegar ao seletor não comprova que cenário, personagens ou cinemática renderizam. Não houve janela com pelo menos 500 desenhos.

### T03 — perfil padrão, por volta de 08h24

Tela preta confirmada no teste inicial. Três janelas acima do filtro, nenhuma aquecida: mediana **3,6 FPS**, pico **3,7**, quadro **279,0 ms**, P95 **579,4 ms**. Haver comandos de desenho e FPS no log não comprova uma imagem correta.

### T04 — tentativa Series S, por volta de 08h40

O log disponível não contém janela de telemetria acima do filtro. Não há base para atribuir FPS de gameplay ou concluir sucesso. A passagem para o 3D continuou sendo o problema investigado.

### T05 — tentativa Series X, por volta de 08h42

A abertura apareceu, mas o cenário 3D não foi validado. Oito janelas, nenhuma aquecida: **3,3 FPS** de mediana, pico **3,4**, quadro **306,1 ms**, P95 **316,0 ms**. O processo terminou com `memory allocation of 6055902 bytes failed`.

### T06 — oficial com DLSS, por volta de 09h02

O registro contém apenas janelas abaixo de 500 desenhos. Terminou com falha ao alocar **6.553.665.536 bytes**. O FPS da abertura não entra como resultado do mundo 3D.

### T07 — primeiro cenário visível, por volta de 09h06

Cenário e personagens apareceram, mas a sessão terminou com falha ao alocar **1.179.648 bytes**. Foram 19 janelas acima do filtro, 11 aquecidas: **6,9 FPS** de mediana, pico **12,4**, quadro **145,8 ms**, P95 **597,8 ms**.

O CSV de memória contém **169 amostras**. O sistema chegou a **43,82 GiB de um limite de 43,84 GiB**, com pico de memória privada do processo de **20,24 GiB**. O tamanho pequeno da última alocação recusada não representa o consumo total do processo.

### T08 — repetição com paginação ampliada, por volta de 09h12

Foram ativados 32 GiB adicionais de paginação em SSD. O monitoramento de **177 amostras**, entre 09h11min58s e 09h17min57s, registrou pico de **50,80 GiB comprometidos de 71,78 GiB** e memória privada máxima de **21,29 GiB**. A sessão atravessou o ponto da queda anterior e avançou no prólogo; o jogador relatou que conseguiu andar.

A sessão contém 220 janelas acima do filtro, 164 aquecidas. Mediana geral **7,4 FPS**, pico **23,5**, P95 das médias das janelas **578,7 ms**; somente aquecidas: **8,5 FPS**, P95 **284,6 ms**. O pico não foi sustentado. O monitoramento de memória cobriu os seis minutos indicados, não a sessão inteira. [Relatório original e capturas](2026-11-28-rtx-3060.md)

## Ajustes de envio e runtimes alternativos

### T09 — envio assíncrono, por volta de 09h53

Series S, DLSS Performance, FG desligado, THIN=0, JOIN_PARTS=1 e ASYNC_SUBMIT=1. As 22 janelas estavam sem compilação: **7,7 FPS** de mediana, pico **9,7**, P95 **206,3 ms**, preparação **81,2 ms** e cópias **32,7 ms**. O jogador relatou que o desempenho permaneceu semelhante. A sessão terminou sem novo checkpoint confirmado; foi preservada uma cópia do save anterior.

### T10 — agrupamento de submissões, por volta de 10h03

Manteve envio assíncrono e THIN=0 e alterou JOIN_PARTS para 8. Onze janelas aquecidas: **6,8 FPS**, pico **8,9**, P95 **227,3 ms**, preparação **82,3 ms**, cópias **41,8 ms**. Não demonstrou ganho local. A comparação de cena controlada continua pendente.

### T11 — Grosterr `ec47946`, por volta de 10h14

Build alternativa compilada, com DLSS Quality e preset K no perfil preparado. Houve tela preta e mais de mil pipelines em compilação, depois retorno do 3D sem ganho conclusivo. Nas 152 janelas acima do filtro: **3,4 FPS** de mediana, pico **10,4**, P95 **386,3 ms**. Apenas seis estavam aquecidas, com mediana **8,9 FPS**. O painel enviado pelo jogador marcou cerca de **9,3 FPS e 108 ms** em uma captura pontual.

### T12 — ScarlettPort v0.5.7, por volta de 10h45

O teste preparou **25.756 shaders**, usou cópia do save e o corte experimental de trabalho BVH, mas **a cinemática não apareceu**. O log contém 23 janelas; nenhuma alcança 500 desenhos contabilizados. Na última: **3,9 FPS**, **239 desenhos**, **4.177 descartados sem pipeline**, **2.459 indiretos descartados** e **1.356 pipelines em criação**. A contagem baixa de desenhos está associada a uma cena incompleta, não a uma otimização validada. Não houve A/B local concluído com imagem íntegra e cache aquecido.

### T13 — retorno ao oficial, por volta de 10h48

O cache anterior recuperou a renderização do trecho 3D. Setenta janelas aquecidas: **8,6 FPS**, pico **15,2**, P95 **231,9 ms**. No recorte de 10h49min20s a 10h50min20s, foram **9,4 FPS** de mediana e **10,8** de pico em 11 janelas com pelo menos 4.000 desenhos. Na sala densa, o painel marcou **3,5 FPS e 284,7 ms**; cinco janelas próximas com pelo menos 8.000 desenhos tiveram mediana **6,9 FPS**. O painel e o log cobrem intervalos diferentes.

### T14 — perfil agressivo, por volta de 11h49

THIN=1, ASYNC_SUBMIT=1, JOIN_PARTS=8, espera de pipeline de 16 ms, três workers, PLACED_ORDER=1, preset K e FG solicitado. O relato registrou tela preta. Quatorze janelas acima do filtro, nenhuma aquecida: **6,9 FPS**, pico **9,5**, P95 **709,3 ms**, preparação **108,6 ms**, cópias **59,7 ms**. Há milhares de descartes; a mediana de indiretos descartados foi **3.115**.

Havia diferença de cache/biblioteca e de prioridade do processo, além das opções acima. Competição de CPU e espera insuficiente são hipóteses, não causas isoladas demonstradas. Ter apresentações com FG ativo nessa sessão não valida a imagem resultante. [Separação dos caches](../cache.md)

### T15 — DLSS Quality/K, por volta de 12h26

THIN=0, ASYNC_SUBMIT=1, JOIN_PARTS=1, quatro workers e limite solicitado de 1.000 FPS. Dezenove janelas aquecidas: **4,8 FPS**, pico **6,3**, P95 **876,1 ms**. O FG foi solicitado, mas os contadores registrados ficaram em zero apresentações com ele ativo. Não alcançou o objetivo de FPS.

### T16 — repetição Quality/K, por volta de 12h34

Vinte e três janelas aquecidas: **4,8 FPS**, pico **6,2**, P95 **349,3 ms**. O FSR 3 registrou apresentações ativas em parte da sessão, mas o FPS renderizado permaneceu baixo.

### T17 — tentativa curta, por volta de 12h40

Nenhuma janela atingiu o filtro de 500 desenhos. Os contadores disponíveis não registraram FG ativo. Não conta como benchmark de gameplay nem comprova crash: é um registro insuficiente para essa conclusão.

### T18 — sessão longa Quality/K, por volta de 12h41

137 janelas acima do filtro, 130 aquecidas: **5,3 FPS**, pico **14,0**, P95 **368,3 ms**, preparação **132,9 ms**, cópias **58,3 ms**. Os contadores de FSR 3 permaneceram sem apresentações ativas. O pico não demonstra estabilidade.

### T19 — sessão longa Quality/default, por volta de 13h12

304 janelas, 283 aquecidas: **6,8 FPS**, pico **13,1**, P95 **340,3 ms**, preparação **108,3 ms**, cópias **46,3 ms**. Houve FSR 3 ativo em parte da execução. A troca de preset não foi um A/B isolado na mesma cena; não é possível concluir que ela economiza uma quantidade fixa de milissegundos na GPU.

## Acontese e recuperacao

### T20 — Acontese v0.2.4: crash, por volta de 13h09

O primeiro teste chegou ao menu e encerrou durante o carregamento com **`0xc0000005`**. Não teve janela acima de 500 desenhos. RT em cena e DLSS não foram confirmados nessa rodada. A instalação passou a apontar para arquivos oficiais do Streamline com assinatura validada, após a tentativa inicial de carregamento não ser aceita.

### T21 — Acontese: construtor BVH ativo, por volta de 13h45

DLSS Quality iniciou e o log confirmou **53 pipelines do construtor BVH**. A cinemática continuou sem imagem no relato do jogador. Três janelas acima do filtro, todas com compilação: faixa **1,2–2,7 FPS**, mediana **1,5**, P95 **849,2 ms**. Houve até **1.625 pipelines em criação** e **3.172 descartes sem pipeline** em uma janela.

Carregar a biblioteca de vídeo e inicializar o construtor não comprova cinemática correta nem todos os efeitos de RT. Foi necessário retornar ao oficial.

### T22 — Acontese: tentativa curta, por volta de 13h48

O arquivo disponível não contém amostras de gameplay acima do filtro. Não há base para atribuir FPS ou classificar a sessão como sucesso. Ausência de mensagem de crash no log não comprova estabilidade.

### T23 — Acontese: nova falha de alocação, por volta de 13h56

O log confirmou novamente o construtor com 53 pipelines e terminou com **`memory allocation of 1048576 bytes failed`**. Não houve janela acima do filtro. Não há medição simultânea do commit para determinar o consumo total nesse instante. Esta falha é adicional ao crash T20 e à cena incompleta T21.

### T24 — recuperação oficial, por volta de 13h51

RT e FG desligados e biblioteca de pipelines anterior carregada. Personagem e cenário externo voltaram a aparecer. Vinte e sete janelas acima do filtro, 25 aquecidas: **7,8 FPS**, pico **12,9**, P95 **308,4 ms**. A cinemática específica continuou sem validação completa. O ajuste `VICTORY_STREAMLINE_PRESENT=1` preparado para a Acontese ainda não tinha efeito visual isolado comprovado.

## FSR 3 sem atingir a meta

### T25 — FSR 3 2× e DLSS Quality, por volta de 13h59

Oficial `.01`, Series S, DLSS `default`, THIN=0, ASYNC_SUBMIT=1, JOIN_PARTS=1, PLACED_ORDER=1, dois workers, BVH=0 e limite de 30 FPS. Houve apresentações com FSR 3 ativo e inativo. Cinco janelas acima do filtro, todas aquecidas: **6,0 FPS renderizados** de mediana, faixa **1,6–11,9**, quadro **166,7 ms**, P95 **626,4 ms**. Amostra curta; sem FPS exibido sustentado medido.

### T26 — FSR 3 2× e DLSS Performance, por volta de 14h01

Mesma configuração declarada, alterando o modo de DLSS para Performance. Três janelas acima do filtro, todas aquecidas: **2,5 FPS renderizados**, faixa **2,3–8,1**, quadro **396,4 ms**, P95 **444,2 ms**. Também alternou apresentações com FG ativo e inativo. O usuário relatou que não sustentava nem 10 FPS. As cenas diferem de T25; os dados não isolam o custo da resolução. **Não validou 30 FPS de saída.**

## Cache preservado e trabalho pendente

O backup das 09h30 registrou **23.270 arquivos de shaders, 773.126.893 bytes (737,3 MiB)**. O das 11h19 registrou **23.288 arquivos de shaders, 773.204.687 bytes**, além de **oito arquivos de pipelines, 276.698.316 bytes**. Contagem de arquivos não equivale a shaders únicos; tamanho do cache não comprova cobertura completa da campanha. Os dados brutos permanecem locais.

O Hydra Max-FPS `85e7e07` foi compilado e preparado com SDK gráfico verificado e cópia do save. **Não há resultado local concluído incluído aqui.** Os 21,67 FPS publicados pelo autor pertencem a outro processador e percurso, com reduções de sombras, reflexos e detalhes. A compilação Zen 3 e os perfis chamados “Max” também não têm ganho local isolado comprovado.

Persistem: repetição do mesmo percurso sem queda, imagem completa em cinemáticas e transições, medição por quadro, monitoramento de memória durante toda a sessão, A/B com uma variável, validação do Hydra e medição real de apresentação com FG.

## Evidências, limites e reprodução

- [Resumo JSON das 26 sessões](dados/2026-11-28-resumo.json): fonte relativa, bytes, SHA-256, horários, opções permitidas do cabeçalho, estatísticas com e sem aquecimento, erros de alocação/exceção e contadores BVH/FSR 3.
- [CSV das 1.040 janelas](dados/2026-11-28-janelas.csv): horário UTC, FPS renderizado, tempo médio de quadro, preparação, cópias, valor GPU registrado, desenhos e descartes.
- [Comparativo de desempenho](../desempenho.md), [protocolo](../metodologia.md), [cache](../cache.md) e [alternativas com fontes externas](../alternativas-renderizacao.md).
- [Exportador](../../tools/Consolidar-Testes.py): lê as fontes locais listadas, remove ANSI, extrai campos numéricos e exporta dados revisáveis. Requer Python 3.10 ou superior; não inicia o runtime.

P95 se refere às **médias das janelas**, não a quadros individuais. O filtro de desenhos não reconhece cenas. “Aquecido” não garante todos os pipelines presentes. Valores nulos indicam ausência de amostra/campo. Contadores FSR 3 não medem FPS exibido. As ocorrências de erro no JSON contam linhas correspondentes, não necessariamente falhas independentes.

Os logs brutos e os hashes de suas fontes ficam separados: o hash permite conferir a versão local usada no levantamento, mas não revela o conteúdo. Não foram incluídos executáveis, arquivos do jogo, saves, chaves, dumps ou cache bruto. As observações visuais são relatos/capturas da sessão; os números são do log, salvo indicação explícita de painel ou comunidade.
