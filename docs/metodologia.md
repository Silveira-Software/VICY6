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
    -Desde '2026-11-28T12:33:00Z' -Ate '2026-11-28T12:35:10Z' -MinDesenhos 500 -ApenasAquecido
```

O JSON resume as janelas periódicas de `victory_gpu::host` e os contadores auxiliares de submissão da versão testada:

- **Quadro e FPS:** `fps_p10_das_janelas`, `fps_mediana_das_janelas`, `fps_melhor_janela`, `ms_mediana_das_janelas`, `ms_p90_das_janelas`, `ms_p95_das_janelas` e `ms_pior_janela`.
- **Decomposição de CPU/GPU:** `ms_preparacao_mediana_das_janelas`, `ms_copia_na_preparacao_mediana_das_janelas`, `ms_refreshes_submissao_mediana`, `ms_gpu_mediana_das_janelas` e `ms_copia_de_retorno_mediana_das_janelas`. A cópia na preparação já está incluída no tempo de preparação.
- **Paralelismo e gargalos de fila:** `submissoes_agrupadas_mediana` (`VICTORY_JOIN_PARTS`), `ms_espera_thin_mediana` e `ms_thin_todas_threads_mediana` (`VICTORY_THIN`), além de `submissoes_recusadas_card_steps_mediana`. Alterar `PLACED_ORDER` ou `PLACED_READS` precisa de comparação controlada; não há garantia de eliminar todas as recusas.
- **Carga e estado de aquecimento:** `desenhos_por_quadro_mediana_das_janelas`, `indiretos_por_quadro_mediana_das_janelas`, `janelas_aquecidas` e `janelas_com_pipelines_em_compilacao`. O campo histórico `indiretos_por_quadro_mediana_das_janelas` corresponde a **execuções indiretas descartadas**, não ao total de execuções indiretas.

O filtro padrão retém janelas com pelo menos 500 comandos de desenho por quadro. Use `-ApenasAquecido` para excluir janelas afetadas por compilação de pipelines em segundo plano ao comparar ajustes de CPU/GPU, e `-MinDesenhos 0` quando o propósito for medir uma transição inteira. Registre sempre a quantidade de janelas junto ao resultado.

Os percentis usam o posto mais próximo (sem interpolação) sobre médias de janelas periódicas. O P95 resultante **não é P95 por quadro nem 1% low**. “Aquecido” significa apenas zero pipelines em compilação naquela janela, e não integridade visual comprovada. `0,0 on the GPU` não comprova ausência de trabalho na GPU.

No `Medir-Victory.ps1`, os contadores auxiliares de agrupamento, THIN, refreshes e recusas usam as linhas disponíveis no intervalo de horário inteiro. Os filtros de desenhos e `-ApenasAquecido` se aplicam às amostras principais de FPS, não a esses contadores auxiliares. Evite atribuí-los exclusivamente ao subconjunto filtrado.

## Reproduzir o levantamento de 28/11/2026

O [exportador Python](../tools/Consolidar-Testes.py) lê uma fonte por sessão, incluindo logs do ScarlettPort, e gera o [resumo JSON](testes/dados/2026-11-28-resumo.json) e as [janelas em CSV](testes/dados/2026-11-28-janelas.csv). Requer Python 3.10 ou superior.

```powershell
python .\tools\Consolidar-Testes.py --raiz 'D:\Testes\VICY6-local' --saida '.\docs\testes\dados'
```

A raiz deve conter as fontes relativas listadas em `RUNS`, os dois CSVs de memória e os registros de apoio. O script não inicia sessões nem modifica os logs. Fontes ausentes interrompem a exportação; sem telemetria válida, o agregado da sessão é `null`. Os CSVs históricos de memória com vírgula decimal sem aspas são tratados explicitamente.

O CSV exporta somente janelas com pelo menos 500 desenhos. O JSON também contém agregados das janelas abaixo do filtro, para documentar tentativas que não chegaram a uma cena utilizável, sem chamar FPS de menu de gameplay. Os contadores de `and N indirect` e `left out on purpose` são separados. Erros são contagens de linhas, não uma estimativa automática de quantidade de crashes. Os hashes SHA-256 identificam as fontes locais usadas na exportação.

## Executar os perfis padronizados de FPS

Use [`tools/Iniciar-PerfilMaxFps.ps1`](../tools/Iniciar-PerfilMaxFps.ps1) para preparar uma configuração experimental. Os nomes dos modos não comprovam ganho nem estabilidade; identifique o cache usado e verifique no log se os recursos pedidos ficaram ativos:

- `-Modo MaxFpsRenderizado`: medição limpa de FPS renderizado (sem geração de quadros).
- `-Modo MaxFpsExibidoFsr3`: solicita AMD FSR 3 Frame Generation 2×. A seleção automática usa preset DLSS `default` em RTX 20/30 e `k` em RTX 40/50; é uma escolha do script, sem ganho isolado local comprovado.
- `-DryRun`: imprime em JSON todos os switches e argumentos resolvidos para auditoria antes do teste.
