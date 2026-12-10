# Sudoku da Floresta

Aplicativo Flutter com uma floresta pixelada procedural como tela principal e
um tabuleiro Sudoku 9×9. Os níveis ficam marcados ao longo da trilha central;
concluir desafios faz a mata crescer.

## Estrutura

- `lib/main.dart`: tela Sudoku, navegação, validação do tabuleiro e gravação do
  progresso com `shared_preferences`.
- `lib/forest_painter.dart`: mundo Flame com streaming de blocos e
  `ForestMapGenerator`, que organiza tiles e objetos numa grade lógica de 16 px
  com sementes reproduzíveis por coordenada.
- `assets/images/forest/`: sprites independentes de grama, trilha, água,
  margens de lago, árvores, flores, pedras, troncos, lanternas e outros detalhes.
- `assets/reference/forest_sprite_reference.png`: atlas de referência fornecido
  para recortar árvores, arbustos, pedras, troncos e plantas.
- `tool/generate_forest_assets.py`: recorta e remove o fundo do atlas para criar
  sprites transparentes reutilizáveis, reduzidos para as dimensões lógicas da
  cena Flame sem perder a proporção.
- `test/widget_test.dart`: teste de abertura, navegação e leitura do progresso
  persistido.

Os marcos de capítulo estão em `ForestProgression.chapterThresholds`; o
gerador combina as peças por capítulo e aumenta a vegetação conforme o progresso.
Os marcos numerados na trilha abrem o desafio correspondente, com estados visuais
para fases concluídas, disponíveis e bloqueadas. A rota sobe do nível de menor
número ao maior e termina em um portão mágico que leva ao próximo capítulo após
a conclusão das dez fases.
O terreno, a trilha e a água usam tiles quadrados de 16 px com variações por
capítulo; lagos e rios são compostos desses tiles, com oito overlays transparentes
de margem combinados à paleta de cada floresta. Em mapas com rio, o curso nasce
no lago, cruza a trilha por baixo de seus tiles transparentes e compartilha a
mesma malha de água para evitar uma emenda entre rio e lago.
Os caminhos usam autotiles transparentes com ligações nas quatro direções e
variações de textura, permitindo curvas conectadas e transições sobre a grama.
As fases do protótipo derivam quebra-cabeças válidos por permutações
determinísticas de faixas, colunas e números, sem depender de uma quantidade
presumida de fases.

Para regenerar os sprites, instale `tool/requirements.txt` com pip e execute
`python3 tool/generate_forest_assets.py`.
