/* Modulo extraido da versao original de game.c; ordem de inclusao preservada. */
static void clear_sprites(void)
{
    /* Desliga todos os slots usados pelo jogo (evita lixo / sprite fantasma) */
    for (int i = 0; i <= SPR_AMMO_FIRST + 5; i++)
        gpu_sprite((uint8_t)i, 0, 0, TILE_IDLE, 0, 0, 0);
}

static void clear_polys(void)
{
    for (int i = 0; i < 4; i++)
        gpu_rect((uint8_t)i, 0, 0, 0, 0, 0, 0);
    for (int i = 0; i < 4; i++)
        gpu_tri((uint8_t)i, 0, 0, 0, 0, 0, 0, 0, 0);
}

static void draw_menu(void)
{
    /* Fundo do menu = imagem do framebuffer (titulo, painel e rotulos ja desenhados).
       Retangulos so marcam selecao (rect 1) e a dificuldade (rect 0). */
    gpu_bg_scroll((int)cam_x % 320, 0);
    clear_sprites();
    clear_polys();
    int my = (menu_sel == BTN_START) ? BTN_Y0_START
           : (menu_sel == BTN_DIFF)  ? BTN_Y0_DIFF
                                     : BTN_Y0_EXIT;
    gpu_rect(1, 74, my + 8, 80, my + BTN_H - 8, COL_AMMO, 1);          /* seta de selecao */
    gpu_rect(0, 228, BTN_Y0_DIFF + 6, 232, BTN_Y0_DIFF + BTN_H - 6,
             (uint8_t)diff_color(), 1);                                /* cor da dificuldade */
}

/* ---------- Telas de tela cheia (framebuffer) ---------- */
static Img cur_img = IMG_NONE;

static void show_image(Img want)
{
    if (want == cur_img) return;
    cur_img = want;

    if (want == IMG_NONE) {
        gpu_vram(0);
        return;
    }
    if (want == IMG_TITULO)   gpu_fb_upload(TELA_TITULO_RLE,   TELA_TITULO_LEN);
    if (want == IMG_GAMEOVER) gpu_fb_upload(TELA_GAMEOVER_RLE, TELA_GAMEOVER_LEN);
    if (want == IMG_VITORIA)  gpu_fb_upload(TELA_VITORIA_RLE,  TELA_VITORIA_LEN);
    if (want == IMG_WAVE1) gpu_fb_upload(WAVE_1_RLE, WAVE_1_LEN);
    if (want == IMG_WAVE2) gpu_fb_upload(WAVE_2_RLE, WAVE_2_LEN);
    if (want == IMG_WAVE3) gpu_fb_upload(WAVE_3_RLE, WAVE_3_LEN);
    if (want == IMG_WAVE4) gpu_fb_upload(WAVE_4_RLE, WAVE_4_LEN);
    if (want == IMG_WAVE5) gpu_fb_upload(WAVE_5_RLE, WAVE_5_LEN);
    if (want == IMG_PAUSA) gpu_fb_upload(TELA_PAUSA_RLE, TELA_PAUSA_LEN);
    gpu_vram(1);
}

#define END_X0 50
#define END_X1 270
#define END_Y0_A 150
#define END_Y0_B 180

static int end_button_at(int x, int y)
{
    if (x < END_X0 || x > END_X1) return -1;
    if (y >= END_Y0_A && y < END_Y0_A + BTN_H) return 0;
    if (y >= END_Y0_B && y < END_Y0_B + BTN_H) return 1;
    return -1;
}

static void end_update(const input_t *in)
{
    if (in->up || in->down) end_sel ^= 1;
    int hit = -1;
    if (in->click) hit = end_button_at(in->mouse_x, in->mouse_y);
    if (hit >= 0) end_sel = hit;
    if (hit >= 0 || in->enter) {
        if (end_sel == 0) {
            game_reset();                     /* tentar novamente / jogar novamente */
        } else {
            state = MENU;                     /* menu principal */
            menu_sel = BTN_START;
        }
    }
}

static void draw_end(void)
{
    gpu_bg_scroll((int)cam_x % 320, 0);
    clear_sprites();
    clear_polys();
    int my = (end_sel == 0) ? END_Y0_A : END_Y0_B;
    gpu_rect(1, 44, my + 8, 50, my + BTN_H - 8, COL_AMMO, 1);

    /* Modo de digitos 8x8 nos slots 0..24, sem texto RANK. */
    if (state == VICTORY || state == GAME_OVER) gpu_sprite(31, 0, 0, 252, 0, 0, 0);

    /* Placar nas telas de vitoria e game over, preservando os botoes originais.
       Digitos 8x8: slots 0..9; nenhum sprite do jogo e exibido aqui. */
    if (state == VICTORY || state == GAME_OVER) {
        const uint8_t digits[10] = {16,17,18,19,48,49,50,51,24,25};
        int values[2] = {score, rank_count > 0 ? rank_points[0] : score};
        for (int row = 0; row < 2; ++row) {
            unsigned int points = (unsigned int)(values[row] < 0 ? 0 : values[row]);
            if (points > 99999u) points = 99999u;
            int reverse[5], n = 0;
            do { reverse[n++] = points % 10u; points /= 10u; } while (points && n < 5);
            for (int col = 0; col < 5; ++col) {
                int visible = col < n;
                int digit = visible ? reverse[n - col - 1] : 0;
                gpu_sprite((uint8_t)(row * 5 + col), 211 + col * 9,
                           row == 0 ? 120 : 139, digits[digit], visible, 0, 0);
            }
        }
    }

}


