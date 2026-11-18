/* Modulo extraido da versao original de game.c; ordem de inclusao preservada. */
static void update_pickups(void)
{
    if (--pickup_clock <= 0) {
        pickup_clock = PICKUP_INTERVAL;
        for (int i = 0; i < MAX_PICKUPS; ++i) {
            if (!pickups[i].active) {
                pickups[i].active = 1;
                pickups[i].kind = !lanca_unlocked ? ITEM_LANCA : (int)(rnd() % 3) + 1;
                pickups[i].x = 40.0f + (float)(rnd() % 230);
                break;
            }
        }
    }
    for (int i = 0; i < MAX_PICKUPS; ++i) {
        Pickup *p = &pickups[i];
        /* Coleta somente com sobreposicao real dos corpos (AABB).
           Jogador: 16x16, posicionado por (px, feet-16).
           Item: 8x8, no chao em (p->x, FLOOR_Y-8).
           Pular por cima sem tocar o item nao coleta. */
        const float item_top = FLOOR_Y - 8.0f;
        const float player_top = feet - 16.0f;
        if (!p->active ||
            px >= p->x + 8.0f || px + 16.0f <= p->x ||
            player_top >= FLOOR_Y || feet <= item_top) continue;
        if (p->kind == ITEM_LANCA) {
            lanca_unlocked = 1; weapon = 1;
            lanca_ammo = LANCA_MAG; lanca_reserve = 6;
        } else if (p->kind == ITEM_RIFLE) {
            rifle_reserve += 18;
            if (rifle_reserve > RIFLE_RESERVE_MAX) rifle_reserve = RIFLE_RESERVE_MAX;
        } else if (p->kind == ITEM_GRANADA) {
            lanca_reserve += 4;
            if (lanca_reserve > LANCA_RESERVE_MAX) lanca_reserve = LANCA_RESERVE_MAX;
        } else if (p->kind == ITEM_MEDICINA && lives < MAX_LIVES) lives++;
        p->active = 0;
    }
}

