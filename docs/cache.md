# Cache do VIctory-NVIDIA

O VIctory-NVIDIA salva as traduções de shaders e os pipelines gráficos no cache indicado por `VICTORY_CACHE_DIR`. Use a mesma pasta nas próximas inicializações com o perfil de teste para reaproveitar a preparação já gravada. A versão de referência é a [v2026.11.28.01](https://github.com/trustno1-coder/VIctory-NVIDIA/releases/tag/v2026.11.28.01), fixada em `upstream/VIctory-NVIDIA`.

O GitHub recebe medições e contagens agregadas do cache. Os arquivos brutos ficam no computador porque incluem shaders e outros dados derivados do jogo. [Política de arquivos do VIctory-NVIDIA](https://github.com/trustno1-coder/VIctory-NVIDIA/blob/63b902fe1720a5188ee79d94a88c8de0470f6349/docs/asset-policy.md)

## Salvar uma cópia local

Defina uma pasta de destino existente fora do repositório. Com o jogo aberto, o modo `-SomenteShaders` copia os shaders já gravados e pula arquivos temporários. Para incluir os pipelines, feche o VIctory normalmente e execute o mesmo comando sem `-SomenteShaders`.

```powershell
.\tools\Backup-VictoryCache.ps1 -Cache 'D:\Testes\cache-victory' -Destino 'D:\Backups\VICY6' -SomenteShaders
```

Cada execução grava uma nova pasta com data e um resumo local de contagem e tamanho. A pasta `images`, que contém imagens derivadas do executável do título, fica de fora.

Para restaurar, feche o runtime e preserve a pasta de cache em uso em outro lugar. Reponha as pastas copiadas no diretório indicado por `VICTORY_CACHE_DIR`, mantendo os nomes `shaders` e `pipelines`. Reutilize o cache na mesma configuração de runtime e driver. Ao comparar com outra configuração, registre se a rodada começou com cópia, cache aquecido ou cache limpo.

## Aquecer pipelines no mesmo hash de `play` (`VICTORY_EARLY_DEPTH=1`)

O comando `victory.exe play` ativa `VICTORY_EARLY_DEPTH=1` por padrão, o que altera a assinatura das traduções e da biblioteca de pipelines. Se `victory.exe warm --used` for executado sem `VICTORY_EARLY_DEPTH=1`, ele compila outro conjunto de pipelines que não será aproveitado em jogo. Use [`tools/Compilar-VictoryZen3.ps1`](../tools/Compilar-VictoryZen3.ps1) com `-AquecerPipelines` ou defina `VICTORY_HOST_WAVE=32` e `VICTORY_EARLY_DEPTH=1` antes do `warm --used`.

## Shaders traduzidos não equivalem a pipelines prontos

Há três estados diferentes: traduções em `shaders/`, biblioteca D3D12 em `host-pipelines*.bin` e cache do driver. Na versão `.01`, o comando `Warm` chama `warm::run`; `Preload` chama a tradução, `warm::run` e depois `warm::into_library`. Portanto, concluir `warm --used` não comprova por si só que a biblioteca `host-pipelines.bin` foi serializada e será carregada na próxima execução. [Fluxo no commit fixado](https://github.com/trustno1-coder/VIctory-NVIDIA/blob/63b902fe1720a5188ee79d94a88c8de0470f6349/apps/victory/src/main.rs#L483)

Registre o arquivo/biblioteca efetivamente carregado, o estado de compilação e a assinatura das opções. O script de compilação com `-AquecerPipelines` executa `warm --used`, não o `preload` completo. Não interprete a conclusão dele como cobertura completa da campanha.

No [histórico de 28/11](testes/2026-11-28-falhas-e-metricas.md), Grosterr e ScarlettPort abriram com muitas traduções prontas e ainda tinham mais de mil pipelines em criação na cena sem imagem. Na T14, cache, espera de pipeline, prioridade e várias opções mudaram juntos. Atribuir a tela preta somente à falta de biblioteca, ou dizer que o aquecimento a corrigiu definitivamente, excederia o que os dados demonstram.

O backup das 11h19 contém 23.288 arquivos de shaders (773.204.687 bytes) e oito arquivos de pipelines (276.698.316 bytes). Os [registros estruturados](testes/dados/2026-11-28-resumo.json) também preservam as contagens do backup anterior, os hashes dos resumos locais e a preparação de 1.509 pipelines em 327 segundos. Os arquivos de cache continuam fora do Git.
