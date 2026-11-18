/* Modulo extraido da versao original de game.c; ordem de inclusao preservada. */
static int button_at(int x, int y)
{
    if (x < BTN_X0 || x > BTN_X1) return -1;
    if (y >= BTN_Y0_START && y < BTN_Y0_START + BTN_H) return BTN_START;
    if (y >= BTN_Y0_DIFF  && y < BTN_Y0_DIFF  + BTN_H) return BTN_DIFF;
    if (y >= BTN_Y0_EXIT  && y < BTN_Y0_EXIT  + BTN_H) return BTN_EXIT;
    return -1;
}

static void menu_update(const input_t *in)
{
    if (in->up)   menu_sel = (menu_sel + 2) % 3;   /* sobe (com volta) */
    if (in->down) menu_sel = (menu_sel + 1) % 3;   /* desce (com volta) */
    int hit = -1;
    if (in->click) hit = button_at(in->mouse_x, in->mouse_y);
    if (hit >= 0) menu_sel = hit;
    if (hit >= 0 || in->enter) {
        if (menu_sel == BTN_START) {
            game_reset();                 /* usa a dificuldade escolhida */
            state = PLAYING;
        } else if (menu_sel == BTN_DIFF) {
            difficulty = (difficulty + 1) % 3;   /* facil -> medio -> dificil */
        } else {
            state = EXIT_GAME;
        }
    }
}

/* ---------- Update ---------- */
static void end_update(const input_t *in);

