# Alternativas de renderização na RTX 3060

O dormitório é a primeira referência do VICY6 para comparar mudanças. A sessão oficial chegou a **8,4 FPS** de mediana em cinco janelas com 4.300–5.200 desenhos, 592 execuções indiretas e zero pipelines em compilação. O agrupamento de submissões teve **7,8 FPS** de mediana usando o mesmo filtro. As janelas aproximam a carga gráfica. A comparação de ganho exige repetir a cena.

A [retomada com o VIctory-NVIDIA oficial](testes/2026-11-28-rtx-3060.md#retomada-com-o-victory-nvidia-oficial) registrou 9,4 FPS de mediana em uma amostra posterior do prólogo, com cargas diferentes.

## Cortar trabalho do ray tracing desativado

O ScarlettPort v0.5.7 pula chamadas de compute que alimentam a estrutura de ray tracing quando o construtor está desativado. Em três testes alternados no dormitório, com RTX 3060 e aproximadamente 4.350–4.640 desenhos por quadro, a mediana passou de **7,4–8,1 para 12,2–13,6 FPS renderizados**. A imagem permaneceu equivalente na cena comparada. O autor aponta que a validação ainda cobre parte dos possíveis consumidores desses dados. O teste local deve conferir iluminação, animação e transições em movimento. [A/B do ScarlettPort](https://github.com/ZigZagBoi1/ScarlettPort/pull/399) · [Versão v0.5.7](https://github.com/ZigZagBoi1/ScarlettPort/releases/tag/v0.5.7)

Para medir no mesmo runtime, use perfil Series S, cache aquecido e `SCARLETT_BVH_BUILDER=0`, com uma cópia do save. A release inclui o modo de diagnóstico `SCARLETT_AB=20,SCARLETT_BVH_INPUT_SKIP`, que alterna a opção a cada 20 segundos na mesma sessão e registra P95 e P99 por quadro. Use apenas fases completas da mesma cena com carga gráfica parecida. Registre a faixa de desenhos, o contador de chamadas evitadas e o que apareceu na tela. [Implementação do A/B](https://github.com/ZigZagBoi1/ScarlettPort/blob/e47f23f49390fcf9741cd5af88ced88880c62659/engine/crates/scarlett-gpu/src/ab.rs)

O primeiro teste local do ScarlettPort v0.5.7 preparou **25.756 shaders**, mas a cinemática deixou de aparecer na entrada da cena 3D. O log registrava mais de **1.300 pipelines ainda sendo criados** no trecho final da sessão. Essa observação não isola a causa da tela nem mede um ganho de FPS com o cache de pipelines aquecido. O teste foi encerrado e o perfil oficial voltou a ser usado com o cache já preparado.

## Reduzir esperas por cópias no VIctory atual

O fork HypeLobbiesHD registrou **7,2 → 8,9 FPS medianos** em um teste isolado de ordenação de cópias na RTX 3060. A opção `VICTORY_PLACED_ORDER=1` já existe no VIctory-NVIDIA fixado pelo VICY6. Ela corta lotes onde uma dependência real exige ordem. Há recusas por dependência de cópia registradas no log local, mais frequentes na sessão longa do que nas rodadas curtas no dormitório. Compare a opção sozinha no mesmo trecho, com as demais configurações fixas. [Medições do fork](https://github.com/HypeLobbiesHD/VIctory-RTX3060/blob/36ba2541a9cddf2fcc7186a7b9935a0ef298b805/README.md) · [Implementação no `.01`](https://github.com/trustno1-coder/VIctory-NVIDIA/blob/63b902fe1720a5188ee79d94a88c8de0470f6349/crates/victory-gpu/src/host/card_steps.rs#L86)

## Diminuir a quantidade de objetos desenhados

O VIctory-Hydra Stage 14 registrou **18,2 FPS de mediana** e **69,3 ms de P99** na RTX 3060 com Ryzen 5 5600X, 1080p, escala interna de 0,667 e geração de quadros desligada. Na etapa anterior, a mediana foi de 17,41 FPS e o P99 de 75,3 ms. O perfil reduz o nível de detalhe à distância e descarta objetos pequenos mais cedo. Avalie esse perfil em uma rota externa com curvas de câmera e confira se objetos ou veículos aparecem abruptamente. [Medições do Stage 14](https://github.com/ToLIManl/VIctory-Hydra/blob/3d1eb9b1b2ba93cc8e860b35f7bc9fe5454d28ee/README.md) · [Configuração do benchmark](https://github.com/ToLIManl/VIctory-Hydra/blob/3d1eb9b1b2ba93cc8e860b35f7bc9fe5454d28ee/tools/bench-gta6.ps1#L998)

## AconteseNvidia v0.2.4

O launcher da AconteseNvidia ativa três otimizações que movem o reset e a reciclagem de listas para fora da thread de envio. O log local confirmou a ativação das três. O primeiro teste em Series S usou uma cópia do save e pediu o ray tracing experimental com `VICTORY_BVH_BUILDER=1`. A sessão chegou ao menu e depois encerrou no carregamento com a exceção `0xc0000005`. O construtor de ray tracing ainda não tinha registrado sucesso, e o carregamento do DLSS também não foi confirmado nessa rodada.

A instalação de teste passou a apontar para os arquivos oficiais do Streamline cujo Authenticode foi validado. Para comparar, altere só `VICTORY_BVH_BUILDER` entre `0` e `1`, mantendo Series S, modo de DLSS, cache e geração de quadros fixos. O log precisa confirmar `the ray-tracing structure builder runs` para contar o teste como ray tracing ativo. [Release](https://github.com/Rafa23xz/AconteseNvidia/releases/tag/v0.2.4) · [Configuração do launcher](https://github.com/Rafa23xz/AconteseNvidia/blob/v0.2.4/apps/acontese/src/launch.rs)

Na rodada seguinte, o DLSS Quality iniciou e o log confirmou os **53 pipelines do construtor de ray tracing**. A cinemática seguiu sem imagem no relato do jogador. Nas amostras finais houve **1,2–2,7 FPS**, com até **1.625 pipelines em criação** e **3.172 desenhos descartados** em uma das janelas. Os dados indicam que a cena ainda estava incompleta. O carregamento da biblioteca de vídeo e a inicialização do ray tracing ocorreram nessa sessão.

Na recuperação, o VIctory-NVIDIA oficial foi iniciado com ray tracing e geração de quadros desligados e carregou a biblioteca de pipelines que já existia. O personagem e o cenário externo voltaram a aparecer. Para a próxima rodada da Acontese, o perfil de teste ativa `VICTORY_STREAMLINE_PRESENT=1` com geração de quadros desligada. Isso permite ao Streamline receber a apresentação dos quadros e liberar recursos antigos. O efeito desse ajuste na cinemática ainda precisa de verificação. [Implementação da apresentação no Streamline](https://github.com/Rafa23xz/AconteseNvidia/blob/v0.2.4/crates/victory-gpu/src/streamline.rs#L988)
