/* Modulo extraido da versao original de game.c; ordem de inclusao preservada. */
static void draw(void)
{

    Img want = IMG_NONE;
    if (state == PAUSED)                          want = IMG_PAUSA;
    else if (state == MENU)                       want = IMG_TITULO;
    else if (state == GAME_OVER)                  want = IMG_GAMEOVER;
    else if (state == VICTORY)                    want = IMG_VITORIA;
    else if ((state == PLAYING || state == PAUSED) && wave_notice_t > 0
             && wave_num >= 1 && wave_num <= WAVE_MAX)
        want = (Img)(IMG_WAVE1 + wave_num - 1);
    show_image(want);

    if (state == MENU) {
        draw_menu();
        return;
    }
    if (state == PAUSED) {
        /* Tela RLE de pausa: texto estatico + marcador de selecao. */
        gpu_bg_scroll((int)cam_x % 320, 0);
        clear_sprites();
        clear_polys();
        int my = 94 + pause_sel * 32;
        gpu_rect(0, 54, my + 5, 61, my + 16, COL_AMMO, 1);
        return;
    }
    if (state == GAME_OVER || state == VICTORY) {
        draw_end();
        return;
    }
    if (state == EXIT_GAME) {
        clear_sprites();
        clear_polys();
        return;
    }

    /* fundo: scroll bidirecional */
    gpu_bg_scroll((int)cam_x % 320, 0);

    /* Rects 0 e 1: plataformas nas Waves 4 e 5; na pausa, mantem plataformas
       visiveis (tempo congelado), sem gastar slots extras de OAM. */
    for (int i = 0; i < BOSS_PLAT_COUNT; ++i) {
        if (boss_plat_active[i]) {
            int phase = boss_plat_clock % BOSS_PLAT_PERIOD;
            int visible = phase < BOSS_PLAT_ON - BOSS_PLAT_WARN || ((phase / 6) % 2 == 0);
            int x = (int)(boss_plat_x[i] - cam_x);

// Define a altura da plataforma
float plat_y = (i == 0) ? BOSS_PLAT_Y : BOSS_PLAT_Y_ALTA;

// Desenha a plataforma na altura correta
gpu_rect((uint8_t)i, x, (int)plat_y,
         x + BOSS_PLAT_W - 1, (int)plat_y + BOSS_PLAT_H - 1,
         COL_PLATFORM, visible);
        } else {
            gpu_rect((uint8_t)i, 0, 0, 0, 0, 0, 0);
        }
    }
    /* Rect 2: bala amarela do rifle (traco horizontal compacto). */
    if (rifle_bullet_t > 0 && state == PLAYING) {
        int bx = (int)rifle_bx, by = (int)rifle_by;
        gpu_rect(2, bx - 3, by, bx + 3, by + 1, COL_AMMO, 1);
    } else {
        gpu_rect(2, 0, 0, 0, 0, 0, 0);
    }

    /* municao: rect 3 */
    int w = 0;
    if (reloading)
        w = (int)(60.0f * (1.0f - (float)reload_t / (float)RELOAD_TIME));
    else
        w = (weapon ? lanca_ammo * 20 : ammo * 5);
    if (w > 0)
        gpu_rect(3, 8, 14, 8 + w - 1, 19, COL_AMMO, 1);
    else
        gpu_rect(3, 0, 0, 0, 0, 0, 0);

    /* coracoes: tri 0..2 (silhueta triangular, limitada a 3 slots). */
    for (int i = 0; i < MAX_LIVES; i++) {
        int x = 6 + i * 14, y = 4;
        gpu_tri((uint8_t)i, x, y, x + 10, y, x + 5, y + 9,
                (uint8_t)(i < lives ? COL_HEART_ON : COL_HEART_OFF), 1);
    }

    /* Icone 8x8 da arma equipada: reutiliza a arte dos coletaveis.
       O sprite 16x16 tem somente o quadrante superior esquerdo preenchido.
       Posicao fixa no HUD, apos os tres coracoes (ultimo termina em x=44). */
    gpu_sprite(SPR_WEAPON_HUD, 51, 4,
               (uint8_t)(weapon && lanca_unlocked ? ITEM_TILE_LANCA : ITEM_TILE_RIFLE),
               state == PLAYING || state == PAUSED, 0, 0);

    /* HUD: municao no carregador / reserva real, sem zeros a esquerda.
       Exemplos: 12/24, 3/6, 12/0 e 0/0. Maximo de 6 sprites (25..30). */
    {
        const uint8_t digitos[10] = {16,17,18,19,48,49,50,51,24,25};
        int atual = weapon ? lanca_ammo : ammo;
        int reserva = weapon ? lanca_reserve : rifle_reserve;
        if (atual < 0) atual = 0;
        if (atual > 99) atual = 99;
        if (reserva < 0) reserva = 0;
        if (reserva > 999) reserva = 999;

        int d[6], n = 0;
        if (atual >= 10) d[n++] = atual / 10;
        d[n++] = atual % 10;
        d[n++] = -1; /* barra */
        if (reserva >= 100) d[n++] = reserva / 100;
        if (reserva >= 10) d[n++] = (reserva / 10) % 10;
        d[n++] = reserva % 10;

        int x0 = 320 - 4 - n * 9;
        for (int k = 0; k < 6; ++k) {
            int visible = k < n;
            uint8_t tile = visible ? (d[k] < 0 ? 8 : digitos[d[k]]) : 8;
            gpu_sprite((uint8_t)(SPR_AMMO_FIRST + k), x0 + 9*k, 5,
                       tile, visible, 0, 0);
        }
    }

    /* Canal de texto do SCORE: slot 31 transporta a pontuacao, nao ocupa sprite visivel.
       O motor_sprite.v interpreta tile 250 como HUD SCORE. */
    {
        unsigned int pts = (unsigned int)(score < 0 ? 0 : score);
        if (pts > 9999u) pts = 9999u;
        gpu_sprite(31, (int)(pts & 511u), (int)((pts >> 9) & 255u), 250, 0, 0, 0);
    }

    /* Mira: triangulo 3, sempre orientado para a direita do cursor.
       Hardware: gpu_tri envia vertices pela API Assembly. */
    gpu_tri(3, aim_x, aim_y - 3, aim_x + 6, aim_y,
            aim_x, aim_y + 3, COL_AMMO, 1);

    /* jogador — invul: pisca mais devagar (a cada 8 quadros) */
    int show = 1;
    if (invul > 0 && ((invul / 8) & 1))
        show = 0;

    int pxi = (int)(px + 0.5f);
    int pyi = (int)(feet - 16.0f + 0.5f);
    int dy = aim_y - (int)(feet - 8.0f);
    uint8_t ptile;
    if (weapon) {
        if (dy > 25) ptile = LANCA_AIM_BAIXO;
        else if (walk_t) ptile = (uint8_t)(LANCA_WALK_0 + 4 * ((walk_t / 8) % 2));   /* 2 quadros */
        else ptile = LANCA_AIM_FRENTE;
    } else {
        if (dy > 25) ptile = PLAYER_AIM_BAIXO;
        else if (walk_t) ptile = PLAYER_WALK_0;  /* rifle: 1 quadro de caminhada */
        else ptile = PLAYER_AIM_FRENTE;
    }
    gpu_sprite(SPR_PLAYER, pxi, pyi, ptile,
               show && (state == PLAYING || state == PAUSED || state == VICTORY || state == GAME_OVER), facing_left, 0);
    gpu_sprite(SPR_FLASH, 0, 0, 0, 0, 0, 0);

    /* Zumbis e chefe: mesmo hflip de hardware, sem sprites duplicados. */
    float pcd = px + 8.0f;
    for (int i = 0; i < MAX_ZOMBIES; i++) {
        const Zombie *z = &zom[i];
        int on = z->alive && z->x > -16.0f && z->x < (float)GPU_W;
        int zx = (int)(z->x + 0.5f);
        float zc = z->x + 8.0f;
        /* Arte-base dos zumbis: espelhar ao perseguir para a esquerda. */
        int hflip = (zc >= pcd) ? 1 : 0;
        uint8_t ztile;

        if (!z->alive) {
            gpu_sprite((uint8_t)(SPR_ZOMBIE0 + i), 0, 0, TILE_IDLE, 0, 0, 0);
            continue;
        }

        if (z->is_boss) {
            gpu_sprite((uint8_t)(SPR_ZOMBIE0 + i), 0, 0, TILE_IDLE, 0, 0, 0);
            continue;
        }
        if (z->dying) {
            int j = (ZOMBIE_DEATH_FRAMES * ZOMBIE_DEATH_RATE - z->dtimer) / ZOMBIE_DEATH_RATE;
            if (j < 0) j = 0;
            if (j >= ZOMBIE_DEATH_FRAMES) j = ZOMBIE_DEATH_FRAMES - 1;
            ztile = (uint8_t)ZOMBIE_DEATH_TILE(j);
        } else if (z->state == Z_ATTACK) {
            int f = z->atk_t / ZOMBIE_ATTACK_RATE;
            if (f >= ZOMBIE_ATTACK_FRAMES) f = ZOMBIE_ATTACK_FRAMES - 1;
            ztile = (uint8_t)ZOMBIE_ATTACK_TILE(f);
        } else {
            int k = (z->anim / ZOMBIE_ANIM_RATE) % ZOMBIE_WALK_FRAMES;
            ztile = (uint8_t)ZOMBIE_WALK_TILE(k);
        }

        gpu_sprite((uint8_t)(SPR_ZOMBIE0 + i), zx, (int)(FLOOR_Y - 16.0f), ztile,
                   on && (state == PLAYING || state == PAUSED), hflip, 0);
    }

    /* Boss ocupa OAM 10..18; limpar todas as partes a cada frame. */
    const Zombie *boss = NULL;
    for (int i = 0; i < MAX_ZOMBIES; ++i)
        if (zom[i].alive && zom[i].is_boss) { boss = &zom[i]; break; }
    int boss_visible = boss && !boss->dying &&
                       (state == PLAYING || state == PAUSED) &&
                       boss->x > -BOSS_SIZE && boss->x < GPU_W;
    int pose = boss && boss->state == Z_DASH ? 1 :
               boss && boss->state == Z_ATTACK ? 2 : 0;
    int flip = boss && boss->x + 24.0f < px + 8.0f;
    for (int p = 0; p < BOSS_PARTS; ++p) {
        int tile = boss_tiles[pose][p];
        int dx = flip ? BOSS_SIZE - 16 - boss_part_dx[p] : boss_part_dx[p];
        gpu_sprite((uint8_t)(SPR_BOSS0 + p),
                   boss ? (int)(boss->x + dx + 0.5f) : 0,
                   (int)(FLOOR_Y - BOSS_SIZE + boss_part_dy[p]),
                   (uint8_t)tile, boss_visible && tile != 0, flip, 0);
    }
    /* Coletaveis: sprites 8x8 (arte no quadrante TL do sprite 16x16). */
    if (state != PAUSED) {
        for (int i = 0; i < MAX_PICKUPS; ++i) {
            int on = pickups[i].active && pickups[i].x >= 0 && pickups[i].x < GPU_W - 8;
            uint8_t tile = pickups[i].kind == ITEM_LANCA ? ITEM_TILE_LANCA :
                           pickups[i].kind == ITEM_RIFLE ? ITEM_TILE_RIFLE :
                           pickups[i].kind == ITEM_GRANADA ? ITEM_TILE_GRANADA : ITEM_TILE_REMEDIO;
            gpu_sprite((uint8_t)(SPR_PICKUP0 + i), (int)pickups[i].x, (int)FLOOR_Y - 8, tile, on, 0, 0);
        }
    }
    /* Projeteis e explosoes em OAM 22..23. */
    gpu_sprite(SPR_PROJECTILE, (int)grenade_x - 8, (int)grenade_y - 8,
               56, grenade_active, 0, 0);
    gpu_sprite(SPR_EXPLOSION, (int)explosion_x - 8, (int)explosion_y - 8,
               LANCA_EXPL_0,   /* 1 quadro de explosao */
               explosion_t > 0, 0, 0);

}


/* Monitor leve: nao acessa registradores internos do FPGA.
 * --debug: imprime FPS, uso global da CPU Linux, RSS do processo,
 * onda, inimigos, sprites estimados e estado do Boss uma vez por segundo.
 */
