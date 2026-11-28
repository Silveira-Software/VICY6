# Protocolo de testes de compatibilidade

Use um percurso curto e repetível. A referência inicial vai do menu ao primeiro trecho em que o jogador controla o personagem, passando pelo prólogo e pelas transições que antecedem esse trecho.

1. Registre CPU, GPU, VRAM, RAM, versão do Windows, driver, versão do título e versão ou commit do runtime.
2. Anote o perfil Series S ou Series X, a resolução, o modo de DLSS, o limite de FPS, as opções do runtime e o limite de memória comprometida informado pelo Windows.
3. Indique se o cache começou frio ou já estava preparado. Quando comparar duas opções, mantenha o mesmo ponto de partida e altere uma opção por vez. Separe rodadas com estados de cache diferentes.
4. Marque os momentos em que o cenário 3D apareceu e o personagem ficou controlável. Registre também o início e o fim das transições que apresentarem pausas ou picos de tempo de quadro.
5. Na cena 3D, registre tempo de quadro típico, P95 se houver dados por quadro, FPS renderizado e pico de memória comprometida. Se houver geração de quadros, registre também o FPS exibido. Um valor instantâneo do painel é uma amostra pontual.
6. Em caso de falha, anote o ponto, o tempo desde o início da execução e a mensagem do erro. Se tiver os dados, inclua a memória comprometida e seu limite imediatamente antes da falha.

Publique trechos de diagnóstico revisados ou agregados. Remova caminhos locais, nomes de conta e outros dados pessoais. Descreva o ponto da campanha em termos gerais e mantenha arquivos do jogo, executáveis, saves e capturas com conteúdo do jogo fora do histórico Git.

## Medir o log do VIctory

Com o log de nível `info` de cada execução, informe o intervalo marcado no percurso. Use horários com fuso explícito. O início é inclusivo e o fim é exclusivo.

```powershell
.\tools\Medir-Victory.ps1 -Log '.\victory.log' `
    -Desde '2026-11-28T12:33:00Z' -Ate '2026-11-28T12:35:10Z' -MinDesenhos 500
```

O JSON resume as janelas periódicas de `victory_gpu::host` da versão testada. As medianas e o P90 usam a posição no conjunto ordenado, arredondada para cima. O P90 de tempo de quadro é calculado sobre as médias das janelas. Um percentil por quadro exige uma captura com uma amostra para cada quadro. A cópia na preparação já está incluída no tempo de preparação.

O filtro padrão retém janelas com pelo menos 500 comandos de desenho por quadro. Use o mesmo filtro em todas as rodadas e marque o trecho manualmente. Use `-MinDesenhos 0` quando o propósito for medir uma transição inteira, incluindo janelas com poucos desenhos. Registre a quantidade de janelas junto ao resultado.
