/* Modulo extraido da versao original de game.c; ordem de inclusao preservada. */
static uint32_t rnd(void)
{
    rng = rng * 1103515245u + 12345u;
    return (rng >> 16) & 0x7FFFu;
}

/* ---------- Reset ---------- */
typedef enum { IMG_NONE, IMG_TITULO, IMG_GAMEOVER, IMG_VITORIA,
               IMG_WAVE1, IMG_WAVE2, IMG_WAVE3, IMG_WAVE4, IMG_WAVE5, IMG_PAUSA } Img;
static int end_sel = 0;                 /* 0 = primeira opcao, 1 = segunda (Game Over / Vitoria) */

