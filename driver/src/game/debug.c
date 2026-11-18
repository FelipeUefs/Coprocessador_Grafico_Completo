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

static void debug_print(double fps, double cpu)
{
    int enemies = 0, pickups_on = 0, boss_hp = -1, boss_state = -1;
    int sprites = 1; /* jogador; estimativa de OAM visivel */
    for (int i = 0; i < MAX_ZOMBIES; ++i) {
        if (!zom[i].alive) continue;
        ++enemies;
        if (zom[i].is_boss) {
            boss_hp = zom[i].hp;
            boss_state = zom[i].state;
            sprites += 9;
        } else {
            ++sprites;
        }
    }
    for (int i = 0; i < MAX_PICKUPS; ++i) {
        if (pickups[i].active) ++pickups_on;
    }
    sprites += pickups_on + (grenade_active != 0) + (explosion_t > 0) + 1; /* HUD */
    fprintf(stderr,
        "[DEBUG] FPS=%.1f CPU(total)=%.1f%% RSS=%ldKB "
        "wave=%d/%d inimigos=%d sprites(estim.)=%d/32 "
        "boss_hp=%d boss_estado=%d Quadros(ms)=%.2f estado_jogo=%d "
        "FPGA=GPU_inicializada_sem_telemetria\n",
        fps, cpu, debug_rss_kb(), wave_num, WAVE_MAX, enemies,
        sprites, boss_hp, boss_state, fps > 0.0 ? 1000.0 / fps : 0.0, (int)state);
    fflush(stderr);
}

