# Protocolo de testes de compatibilidade

Use um percurso curto e repetível. A referência inicial vai do menu ao primeiro trecho em que o jogador controla o personagem, passando pelo prólogo e pelas transições que antecedem esse trecho.

1. Registre CPU, GPU, VRAM, RAM, versão do Windows, driver, versão do título e versão ou commit do runtime.
2. Anote o perfil Series S ou Series X, a resolução, o modo de DLSS, o limite de FPS, as opções do runtime e o limite de memória comprometida informado pelo Windows.
3. Indique se o cache começou frio ou já estava preparado. Quando comparar duas opções, mantenha o mesmo ponto de partida e altere uma opção por vez. Separe rodadas com estados de cache diferentes.
4. Marque os momentos em que o cenário 3D apareceu e o personagem ficou controlável. Registre também o início e o fim das transições que apresentarem pausas ou picos de tempo de quadro.
5. Na cena 3D, registre tempo de quadro típico, P95 se houver dados por quadro, FPS renderizado e pico de memória comprometida. Se houver geração de quadros, registre também o FPS exibido. Um valor instantâneo do painel é uma amostra pontual.
6. Em caso de falha, anote o ponto, o tempo desde o início da execução e a mensagem do erro. Se tiver os dados, inclua a memória comprometida e seu limite imediatamente antes da falha.

Publique trechos de diagnóstico revisados ou agregados. Remova caminhos locais, nomes de conta e outros dados pessoais. Descreva o ponto da campanha em termos gerais e mantenha arquivos do jogo, executáveis, saves e capturas com conteúdo do jogo fora do histórico Git.
