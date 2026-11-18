/* Modulo extraido da versao original de game.c; ordem de inclusao preservada. */
int main(int argc, char **argv)
{
    input_t in = {0};
    int debug = 0;
    for (int i = 1; i < argc; ++i) {
        if (strcmp(argv[i], "--debug") == 0) debug = 1;
        else {
            fprintf(stderr, "Uso: %s [--debug]\n", argv[0]);
            return 2;
        }
    }
    double debug_start = 0.0;
    unsigned debug_frames = 0;
    unsigned long long old_idle = 0, old_total = 0;
    if (debug) {
        debug_start = debug_now();
        debug_cpu_sample(&old_idle, &old_total);
        fprintf(stderr, "[DEBUG] Monitor iniciado; CPU = uso global do Linux; sprites = estimativa.\n");
    }
    platform_init();
    if (gpu_init() != 0) {
        fprintf(stderr, "Falha ao inicializar GPU; execute na DE1-SoC.\n");
        return 1;
    }
    /* cores dos modos (verde, laranja, vermelho) gravadas na paleta */
    gpu_drv_pal_color(COL_DIFF_EASY, 0, 200, 0);
    gpu_drv_pal_color(COL_DIFF_MED, 255, 140, 0);
    gpu_drv_pal_color(COL_DIFF_HARD, 220, 0, 0);
    gpu_drv_pal_color(204, 12, 25, 75);    /* azul-escuro do menu de pausa */
    gpu_drv_pal_color(205, 255, 255, 255); /* letras brancas */
    gpu_drv_pal_color(206, 13, 33, 87);   /* azul do painel */
    gpu_drv_pal_color(207, 112, 170, 231); /* borda clara */
    gpu_drv_pal_color(COL_PLATFORM, 255, 35, 35); /* plataformas vermelhas */

    state = MENU;
    menu_sel = BTN_START;
    cam_x = 0.0f;

    for (;;) {
        platform_wait_frame();
        platform_poll_input(&in);
        aim_x = in.mouse_x; aim_y = in.mouse_y;
        update(&in);
        if ((state == GAME_OVER || state == VICTORY) && !score_saved) rank_save_result();
        draw();
        gpu_frame_commit();        /* R4: o quadro esta pronto; o hardware troca no VBlank */
        if (debug) {
            ++debug_frames;
            double now = debug_now();
            double dt = now - debug_start;
            if (dt >= 1.0) {
                unsigned long long idle = 0, total = 0;
                double cpu = -1.0;
                if (debug_cpu_sample(&idle, &total) && total > old_total) {
                    cpu = 100.0 * (double)((total - old_total) - (idle - old_idle))
                          / (double)(total - old_total);
                    old_idle = idle;
                    old_total = total;
                }
                debug_print((double)debug_frames / dt, cpu);
                debug_start = now;
                debug_frames = 0;
            }
        }
        if (state == EXIT_GAME) break;
    }
    return 0;
}