# Desempenho medido na RTX 3060

Atualizado em 28/11/2026. Ryzen 5 5500 (6C/12T), RTX 3060 12 GB, 32 GB de RAM, Windows 11 Pro build 26300 e driver NVIDIA 621.40. O runtime oficial de referência é o VIctory-NVIDIA `.01`, commit `63b902f`. O [histórico das falhas](testes/2026-11-28-falhas-e-metricas.md) identifica todas as sessões e seus erros.

**Ainda não há 30 FPS sustentados validados nesta máquina.** A renderização 3D funciona em parte do percurso, com variações grandes de tempo de quadro. Nenhum dos ajustes abaixo demonstrou uma solução geral de estabilidade ou desempenho.

## Como ler os números

Cada amostra é uma média periódica emitida pelo runtime. Os percentis são calculados pelo posto mais próximo, sem interpolação. **P95 das médias das janelas não é P95 por quadro nem 1% low.** A mediana usa o mesmo método, inclusive com quantidade par de amostras.

O filtro é de **pelo menos 500 desenhos por quadro**. Ele remove boa parte das telas leves, mas não reconhece a cena nem assegura imagem completa. “Aquecido” significa somente zero pipelines em compilação naquela janela. O cache pode continuar incompleto e ainda haver desenhos descartados.

As execuções percorreram momentos e cargas diferentes. Compare-as como histórico descritivo, sem atribuir causalidade ou percentual de ganho. FPS renderizado, FPS exibido, valor pontual do painel e resultado da comunidade têm fontes distintas.

## Referência e alterações de envio

- **T08 — referência após ampliar paginação:** 220 janelas; 164 aquecidas. Todas: **7,4 FPS** de mediana, pico **23,5**, quadro mediano **135,0 ms** e P95 **578,7 ms**. Somente aquecidas: **8,5 FPS**, quadro **117,9 ms**, P95 **284,6 ms**, preparação **84,2 ms**, cópias **31,0 ms**. A amostra completa inclui transições e preparação.
- **T09 — envio assíncrono, THIN=0, JOIN_PARTS=1:** 22/22 aquecidas; **7,7 FPS**, pico **9,7**, quadro **124,7 ms**, P95 **206,3 ms**, preparação **81,2 ms**, cópias **32,7 ms**. O usuário observou desempenho semelhante à referência. O menor P95 desta amostra não comprova menor latência em uma comparação controlada.
- **T10 — JOIN_PARTS=8, assíncrono, THIN=0:** 11/11 aquecidas; **6,8 FPS**, pico **8,9**, quadro **147,3 ms**, P95 **227,3 ms**, preparação **82,3 ms**, cópias **41,8 ms**. Não demonstrou ganho na rodada local.
- **T13 — retomada oficial:** 70/70 aquecidas; **8,6 FPS**, pico **15,2**, quadro **114,5 ms**, P95 **231,9 ms**, preparação **82,9 ms**, cópias **29,5 ms**. Em um recorte de um minuto do prólogo, foram **9,4 FPS** de mediana e **10,8** de pico. Na sala densa, o painel marcou **3,5 FPS**. [Contexto e capturas](testes/2026-11-28-rtx-3060.md#queda-de-desempenho-na-sala-cheia)
- **T24 — recuperação sem RT/FG:** 27 janelas, 25 aquecidas; **7,8 FPS**, pico **12,9**, quadro **127,8 ms**, P95 **308,4 ms**. Personagem e cenário voltaram a aparecer; não há comprovação de recuperação de todas as cinemáticas.

## Rodadas que não entregaram o ganho esperado

- **T11 — Grosterr `ec47946`:** 152 janelas, apenas seis aquecidas. Mediana geral **3,4 FPS**, pico **10,4**, P95 **386,3 ms**. Nas seis aquecidas, mediana **8,9 FPS**. Houve tela preta, seguida de retorno do 3D, ainda na faixa de 8–10 FPS. Até **1.292 pipelines** em compilação; não há ganho conclusivo sobre o oficial.
- **T12 — ScarlettPort v0.5.7:** a cinemática não apareceu. Nenhuma janela alcançou 500 desenhos efetivamente contabilizados; houve muitos comandos descartados. No final: **1.356 pipelines** em compilação e **4.177 descartes sem pipeline** em uma janela. Traduzir 25.756 shaders não equivale a ter todos os pipelines preparados.
- **T14 — THIN=1, JOIN_PARTS=8, PIPELINE_WAIT_MS=16:** 14 janelas, nenhuma aquecida; **6,9 FPS**, pico **9,5**, P95 **709,3 ms**, preparação **108,6 ms**, cópias **59,7 ms**. Tela preta relatada. Cache, prioridade, preset e outras opções também mudaram; não é um teste isolado de THIN.
- **T15/T16 — DLSS Quality preset K:** medianas de **4,8 FPS** em 19 e 23 janelas aquecidas; P95 de **876,1 e 349,3 ms**. T15 pediu FG, mas os contadores registraram zero apresentações com ele ativo; T16 registrou ativação em parte da execução.
- **T17 — tentativa curta com Quality/K:** nenhuma janela acima do filtro; não permite afirmar desempenho em gameplay.
- **T18 — sessão longa com Quality/K:** 137 janelas, 130 aquecidas; **5,3 FPS**, pico **14,0**, P95 **368,3 ms**. O FG solicitado permaneceu desligado nos contadores registrados.
- **T19 — sessão longa com Quality/default:** 304 janelas, 283 aquecidas; **6,8 FPS**, pico **13,1**, P95 **340,3 ms**. O FSR 3 teve apresentações ativas em parte da execução. A cena, a carga e outras condições diferem de T18; não foi medido um ganho isolado de preset nem uma economia garantida de tempo de GPU.
- **T21 — Acontese v0.2.4, construtor BVH confirmado com 53 pipelines:** três janelas, nenhuma aquecida; **1,5 FPS**, faixa **1,2–2,7**, P95 **849,2 ms**, preparação **240,0 ms**, cópias **142,9 ms**. Cena incompleta e até **1.625 pipelines** em compilação. T20 teve crash `0xc0000005`; T23 terminou por falha de alocação de **1.048.576 bytes**. [Histórico da Acontese](testes/2026-11-28-falhas-e-metricas.md#acontese-e-recuperacao)

## FSR 3: ativação não resolveu o FPS de base

T25 e T26 usam o oficial `.01`, Series S, THIN=0, ASYNC_SUBMIT=1, JOIN_PARTS=1, dois workers de pipeline, PLACED_ORDER=1, BVH_BUILDER=0, preset DLSS `default` e limite solicitado de 30 FPS renderizados.

- **T25 — Quality, 1280×720 → 1920×1080:** cinco janelas aquecidas; **6,0 FPS** de mediana, faixa **1,6–11,9**, quadro **166,7 ms**, P95 **626,4 ms**.
- **T26 — Performance, 960×540 → 1920×1080:** três janelas aquecidas; **2,5 FPS** de mediana, faixa **2,3–8,1**, quadro **396,4 ms**, P95 **444,2 ms**.

Ambas registraram apresentações com FSR 3 ligado e desligado. As amostras são curtas e de momentos diferentes: não demonstram que Performance seja intrinsecamente mais lento. Também **não há medição de FPS exibido sustentado**. Multiplicar FPS renderizado por dois não substitui medir a apresentação real e o ritmo dos quadros. A redução da resolução, sozinha, não alcançou a meta local.

## O que os contadores permitem concluir

A preparação de comandos e as cópias continuam relevantes mesmo em janelas sem compilação. Isso sustenta investigar CPU, tradução, sincronização e tráfego de dados; não identifica sozinho um único gargalo. `0,0 on the GPU` é o valor registrado pelo runtime e não prova GPU ociosa: depende da instrumentação e do modo de envio.

O campo `and N indirect` do log conta **execuções indiretas descartadas**, conforme `list::take_indirect`, e não todas as execuções indiretas da cena. O contador `left out on purpose` identifica trabalho omitido deliberadamente, incluindo passes de RT sem construtor; não deve ser tratado inteiro como compilação pendente. [Implementação fixada](https://github.com/trustno1-coder/VIctory-NVIDIA/blob/63b902fe1720a5188ee79d94a88c8de0470f6349/crates/victory-gpu/src/list.rs#L2065)

## Resultados externos e próximos testes

Os relatos #104, #191, #236 e #256 do PortWatch e os benchmarks de ScarlettPort/Hydra orientam hipóteses. Eles não são resultados do Ryzen 5 5500 do VICY6. O [comparativo de alternativas](alternativas-renderizacao.md) preserva as fontes e versões, incluindo o Hydra `85e7e07`, preparado para avaliação local, ainda sem resultado local concluído neste levantamento.

Referências externas consultadas nas rodadas anteriores:

- **#104, Grosterr, RTX 3060 12 GB e Ryzen 7 5700X (8C/16T):** o relato atualizado com Series S, DLSS Quality e FSR 3 2× informou cerca de **24 FPS renderizados/46 exibidos** na cinemática, **16/31** no barco e **15/30** no trecho denso. O relato inicial em Series X tinha aproximadamente 3 FPS. [Relato e atualização](https://github.com/4lwayz/portwatch-vi/issues/104#issuecomment-7229751261)
- **#236, Maykzera, RTX 3060 12 GB e Ryzen 5 5600X (6C/12T):** informou **14–17 FPS** no mundo aberto aquecido e **3–4 FPS** em área com aproximadamente 8.000 desenhos. O A/B citado no levantamento anterior reduziu a preparação de **72 para 55 ms** e passou de **13 para 14 FPS**. A mesma quantidade de núcleos não torna o 5600X equivalente ao 5500. [Medições do Maykzera](https://github.com/4lwayz/portwatch-vi/issues/236)
- **#191:** registrou **1–4 FPS em jogo** e **30 FPS no carregamento**, reforçando a necessidade de identificar a cena. [Relato #191](https://github.com/4lwayz/portwatch-vi/issues/191)
- **#256, LGlong1, RX 6750 GRE 12 GB:** informou **16–19 FPS** com materiais pretos e aproximadamente **15 FPS** com imagem íntegra após mudar uma otimização de memória. Desempenho com materiais ausentes não é referência de qualidade equivalente. [Relato #256](https://github.com/4lwayz/portwatch-vi/issues/256)

São relatos da comunidade, em versões, cenas e condições próprias; não substituem reprodução local. [Tracker PortWatch](https://github.com/4lwayz/portwatch-vi)

O próximo comparativo deve repetir o mesmo save, cena e movimento de câmera, com carga semelhante, cache identificado e uma opção alterada por vez. Registrar imagem completa, FPS renderizado, intervalos por quadro e memória comprometida antes de avaliar FG separadamente. Os scripts `Iniciar-PerfilMaxFps.ps1` e `Compilar-VictoryZen3.ps1` são ferramentas experimentais; não validam RT completo, ganho de CPU, preservação visual ou 30 FPS por existirem.

## Dados e reprodução

O [JSON](testes/dados/2026-11-28-resumo.json) contém as 26 fontes com SHA-256, horários, switches permitidos do cabeçalho, agregados completos e aquecidos, erros e contadores de BVH/FSR 3. O [CSV](testes/dados/2026-11-28-janelas.csv) contém as 1.040 janelas acima do filtro. Os hashes identificam os logs locais; os logs brutos, caminhos pessoais, saves, executáveis, shaders e chaves ficam fora do Git.

```powershell
python .\tools\Consolidar-Testes.py --raiz 'D:\Testes\VICY6-local' --saida '.\docs\testes\dados'
```

A raiz precisa conter as fontes relativas listadas no script. A exportação lê arquivos existentes e não inicia o jogo. [Protocolo e limitações](metodologia.md)
