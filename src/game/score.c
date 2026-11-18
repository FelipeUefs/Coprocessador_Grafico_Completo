/* Modulo extraido da versao original de game.c; ordem de inclusao preservada. */
static void rank_load(void) {
    rank_count = 0;
    FILE *f = fopen(RANK_FILE, "r");
    if (!f) return;
    char line[128];
    while (rank_count < RANK_MAX && fgets(line, sizeof line, f)) {
        int points;
        char legacy_name[24];
        /* Aceita tanto o formato novo (numero) quanto o antigo (nome numero). */
        if (sscanf(line, "%d", &points) == 1 ||
            sscanf(line, "%23s %d", legacy_name, &points) == 2) {
            if (points >= 0) rank_points[rank_count++] = points;
        }
    }
    fclose(f);
    for (int i = 0; i < rank_count; ++i)
        for (int j = i + 1; j < rank_count; ++j)
            if (rank_points[j] > rank_points[i]) {
                int t = rank_points[i]; rank_points[i] = rank_points[j]; rank_points[j] = t;
            }
}
static void rank_save_result(void) {
    if (score_saved) return;
    score_saved = 1;
    rank_load();
    int entries[RANK_MAX + 1];
    for (int i = 0; i < rank_count; ++i) entries[i] = rank_points[i];
    entries[rank_count++] = score;
    for (int i = 0; i < rank_count; ++i)
        for (int j = i + 1; j < rank_count; ++j)
            if (entries[j] > entries[i]) {
                int t = entries[i]; entries[i] = entries[j]; entries[j] = t;
            }
    if (rank_count > RANK_MAX) rank_count = RANK_MAX;
    for (int i = 0; i < rank_count; ++i) rank_points[i] = entries[i];
    FILE *f = fopen(RANK_FILE, "w");
    if (!f) { perror("ranking.txt"); return; }
    for (int i = 0; i < rank_count; ++i) fprintf(f, "%d\n", rank_points[i]);
    fclose(f);
    printf("\n=== RANKING TOP 5 ===\n");
    for (int i = 0; i < rank_count; ++i)
        printf("%d. %d\n", i + 1, rank_points[i]);
    fflush(stdout);
}
static void award_wave_bonus(int w) {
    if (w >= 1 && w <= WAVE_MAX && !(wave_bonus_mask & (1 << w))) {
        wave_bonus_mask |= 1 << w;
        score += 50;
    }
}
static void award_kill(const Zombie *z) { score += z->is_boss ? 100 : 10; }


