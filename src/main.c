/* Ponto de entrada e composicao dos modulos do jogo.
 * Integracao em uma unica unidade de traducao para preservar as variaveis
 * static e a ordem de inicializacao do codigo original sem alterar a logica.
 * Os modulos arquivos de src NAO devem ser compilados separadamente.
 */
#include "src/game_state.c"
#include "src/score.c"
#include "src/random.c"
#include "src/game_reset.c"
#include "src/weapons.c"
#include "src/pickups.c"
#include "src/screens_input.c"
#include "src/game_update.c"
#include "src/screens_render.c"
#include "src/game_render.c"
#include "src/debug.c"
#include "src/main.c"
