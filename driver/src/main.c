/* Ponto de entrada e composicao dos modulos do jogo (unidade unica de traducao).
 * Os arquivos da pasta src/game/ NAO devem ser compilados separadamente. */
#ifndef SRC_MAIN_C_INCLUDED
#define SRC_MAIN_C_INCLUDED
#include "src/game/game_state.c"
#include "src/game/score.c"
#include "src/game/random.c"
#include "src/game/game_reset.c"
#include "src/game/weapons.c"
#include "src/game/pickups.c"
#include "src/game/screens_input.c"
#include "src/game/game_update.c"
#include "src/game/screens_render.c"
#include "src/game/game_render.c"
#include "src/game/debug.c"
#include "src/game/main.c"
#endif
