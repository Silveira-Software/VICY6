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
