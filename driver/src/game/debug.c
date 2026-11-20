/* Modulo extraido da versao original de game.c; ordem de inclusao preservada. */
static double debug_now(void)
{
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (double)ts.tv_sec + (double)ts.tv_nsec / 1e9;
}

static int debug_cpu_sample(unsigned long long *idle, unsigned long long *total)
{
    FILE *f = fopen("/proc/stat", "r");
    unsigned long long a[10] = {0};
    int n;
    if (!f) return 0;
    n = fscanf(f, "cpu %llu %llu %llu %llu %llu %llu %llu %llu %llu %llu",
               &a[0], &a[1], &a[2], &a[3], &a[4], &a[5],
               &a[6], &a[7], &a[8], &a[9]);
    fclose(f);
    if (n < 4) return 0;
    *idle = a[3] + a[4];
    *total = 0;
    for (int i = 0; i < n; ++i) *total += a[i];
    return 1;
}

static long debug_rss_kb(void)
{
    FILE *f = fopen("/proc/self/status", "r");
    char line[256];
    long kb = -1;
    if (!f) return -1;
    while (fgets(line, sizeof(line), f)) {
        if (sscanf(line, "VmRSS: %ld kB", &kb) == 1) break;
    }
    fclose(f);
    return kb;
}

/* Contadores incrementados pelo caminho real de escrita MMIO no Assembly. */
extern unsigned int gpu_debug_cmd_ok;
extern unsigned int gpu_debug_timeout;
extern unsigned int gpu_debug_unmapped;
extern unsigned int gpu_debug_fifo_wait;

static const char *debug_state_name(GameState s)
{
    switch (s) {
        case MENU: return "MENU";
        case PLAYING: return "EXECUTANDO";
        case PAUSED: return "PAUSADO";
        case GAME_OVER: return "GAME_OVER";
        case VICTORY: return "VITORIA";
        case EXIT_GAME: return "SAINDO";
        default: return "DESCONHECIDO";
    }
}

static void debug_print(double fps, double cpu, double latency_sum_ms,
                        double latency_max_ms, unsigned latency_samples,
                        unsigned latency_over_100)
{
    /* O status bit 0 indica FIFO cheia somente no instante desta leitura. */
    unsigned status = gpu_read_status();
    fprintf(stderr,
        "[DEBUG] FPS=%.1f Quadro(ms)=%.2f CPU(total)=%.1f%% RSS=%ldKB "
        "estado=%s FIFO=%s comandos_aceitos=%u espera_fifo(polls)=%u "
        "timeout=%u mmio_sem_mapa=%u\n",
        fps, fps > 0.0 ? 1000.0 / fps : 0.0, cpu, debug_rss_kb(),
        debug_state_name(state), (status & 1u) ? "CHEIA" : "DISPONIVEL",
        gpu_debug_cmd_ok, gpu_debug_fifo_wait,
        gpu_debug_timeout, gpu_debug_unmapped);
    if (latency_samples)
        fprintf(stderr, "[DEBUG] Entrada->commit(ms): media=%.2f | max=%.2f | acima_100ms=%u | amostras=%u\n",
                latency_sum_ms / latency_samples, latency_max_ms, latency_over_100, latency_samples);
    else
        fprintf(stderr, "[DEBUG] Entrada->commit(ms): sem eventos na janela\n");
    fflush(stderr);
}
