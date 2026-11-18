/* Modulo extraido da versao original de game.c; ordem de inclusao preservada. */
static void update(const input_t *in)
{
    if (state == MENU) {
        menu_update(in);
        return;
    }
    if (state == PAUSED) {
        if (in->pause) { state = PLAYING; return; }
        if (in->up) pause_sel = (pause_sel + 2) % 3;
        if (in->down) pause_sel = (pause_sel + 1) % 3;
        if (in->enter) {
            if (pause_sel == 0) state = PLAYING;
            else if (pause_sel == 1) game_reset();
            else { state = MENU; menu_sel = BTN_START; }
        }
        return; /* nenhuma simulacao avanca enquanto pausado */
    }
    if (state == GAME_OVER || state == VICTORY) {
        if (in->restart) { game_reset(); return; }
        end_update(in);
        return;
    }

    if (in->pause) { pause_sel = 0; state = PAUSED; return; }
    if (in->restart) { game_reset(); return; }
    if (wave_notice_t > 0) wave_notice_t--;
    if (in->weapon1) { weapon = 0; reloading = 0; }
    if (in->weapon2 && lanca_unlocked) { weapon = 1; reloading = 0; }
    /* --- movimento horizontal + camera que segue o avanco --- */
    float vx = 0.0f;
    if (in->left)  { vx -= MOVE_SPEED; facing_left = 1; }
    if (in->right) { vx += MOVE_SPEED; facing_left = 0; }

    /* Ao segurar o botao do mouse, o personagem olha para o cursor */
    if (in->shoot_held) {
        if (in->mouse_x < (int)(px + 8.0f)) facing_left = 1;
        else facing_left = 0;
    }

    /* Arena fechada na Wave 5: a camera fica parada e o jogador
       nao pode sair pelas bordas enquanto enfrenta o chefe.
       O bloqueio comeca na transicao para a onda, antes do spawn. */
    int arena_fechada = (wave_num == WAVE_BOSS && !boss_defeated);
    float oldpx = px;
    if (vx != 0.0f) walk_t++; else walk_t = 0;
    px += vx;
    if (arena_fechada) {
        /* Limites da arena em coordenadas de tela (personagem 16px). */
        if (px < 0.0f) px = 0.0f;
        if (px > PLAYER_MAX_X) px = PLAYER_MAX_X;
        /* Sem alterar cam_x, zumbis ou coletaveis: cenario congelado. */
    } else {
        if (px < 0.0f) px = 0.0f;
        if (px > PLAYER_MAX_X) px = PLAYER_MAX_X;
        if (px > CAM_LOCK_X && vx > 0.0f) {
            float shift = px - CAM_LOCK_X;
            px = CAM_LOCK_X;
            cam_x += shift;
            for (int i = 0; i < MAX_ZOMBIES; ++i)
                if (zom[i].alive) zom[i].x -= shift;
            for (int i = 0; i < MAX_PICKUPS; ++i)
                if (pickups[i].active) pickups[i].x -= shift;
        } else if (vx < 0.0f && cam_x > 0.0f && oldpx <= CAM_LOCK_X) {
            float shift = -vx;
            if (shift > cam_x) shift = cam_x;
            cam_x -= shift;
            px += shift;
            for (int i = 0; i < MAX_ZOMBIES; ++i)
                if (zom[i].alive) zom[i].x += shift;
            for (int i = 0; i < MAX_PICKUPS; ++i)
                if (pickups[i].active) pickups[i].x += shift;
        }
    }

    /* Duas plataformas sincronizadas nas ondas 4 e 5, fixas no mundo. */
    int arena_plataformas = (wave_num >= 4 && wave_num <= WAVE_BOSS && !boss_defeated);
    if (arena_plataformas) {
        boss_plat_clock++;
        for (int i = 0; i < BOSS_PLAT_COUNT; ++i) {
            int phase = boss_plat_clock % BOSS_PLAT_PERIOD;
            boss_plat_active[i] = (phase < BOSS_PLAT_ON);
        }
    } else {
        for (int i = 0; i < BOSS_PLAT_COUNT; ++i) boss_plat_active[i] = 0;
        boss_plat_clock = 0;
    }

    /* Pulo; plataformas solidas somente por cima (pode atravessar por baixo). */
    if (in->jump && on_ground) {
        pvy = JUMP_VY;
        on_ground = 0;
    }
    float previous_feet = feet;
    pvy += GRAVITY;
    if (pvy > MAX_FALL) pvy = MAX_FALL;
    feet += pvy;
    on_ground = 0;
    if (pvy >= 0.0f) {
    for (int i = 0; i < BOSS_PLAT_COUNT; ++i) {

        if (!boss_plat_active[i]) continue;

        float x = boss_plat_x[i] - cam_x;

        // Define a altura individual de cada plataforma
        float plat_y = (i == 0) ? BOSS_PLAT_Y : BOSS_PLAT_Y_ALTA;

        // Verifica se o jogador está sobre a plataforma
        if (px + 14.0f <= x || px + 2.0f >= x + BOSS_PLAT_W)
            continue;

        // Detecta quando o jogador pousa na plataforma
        if (previous_feet <= plat_y + 0.5f && feet >= plat_y) {

            feet = plat_y;
            pvy = 0.0f;
            on_ground = 1;

            break;
        }
    }
}
    if (feet >= FLOOR_Y) {
        feet = FLOOR_Y;
        pvy = 0.0f;
        on_ground = 1;
    }

    /* Carregadores e reservas independentes; recarga nao cria municao. */
    int *mag = weapon ? &lanca_ammo : &ammo;
    int *reserve = weapon ? &lanca_reserve : &rifle_reserve;
    int capacity = weapon ? LANCA_MAG : RIFLE_MAG;
    if (reloading) {
        if (--reload_t <= 0) {
            int need = capacity - *mag;
            int take = need < *reserve ? need : *reserve;
            *mag += take; *reserve -= take;
            reloading = 0;
        }
    } else if (((in->reload && *mag < capacity) || *mag == 0) && *reserve > 0) {
        reloading = 1; reload_t = RELOAD_TIME;
    }
    if (shot_t > 0) shot_t--;
    if (rifle_bullet_t > 0) {
        /* Passos de 1 px evitam atravessar sprites entre dois quadros. */
        for (int step = 0; step < 13 && rifle_bullet_t > 0; ++step) {
            rifle_bx += rifle_vx / 13.0f;
            rifle_by += rifle_vy / 13.0f;
            if (rifle_bx < 0 || rifle_bx >= GPU_W ||
                rifle_by < 0 || rifle_by >= FLOOR_Y) {
                rifle_bullet_t = 0;
                break;
            }
            for (int i = 0; i < MAX_ZOMBIES; ++i) {
                Zombie *z = &zom[i];
                if (!z->alive || z->dying) continue;
                float zx0 = z->x;
                float zx1 = z->x + (z->is_boss ? 48.0f : 16.0f);
                float zy0 = FLOOR_Y - (z->is_boss ? 48.0f : 16.0f);
                if (rifle_bx >= zx0 && rifle_bx < zx1 &&
                    rifle_by >= zy0 && rifle_by < FLOOR_Y) {
                    z->hp--;
                    if (z->hp <= 0) {
                        award_kill(z);
                        z->dying = 1;
                        z->dtimer = z->is_boss ? 24 :
                            ZOMBIE_DEATH_FRAMES * ZOMBIE_DEATH_RATE;


                        if (z->is_boss) boss_defeated = 1;
                    }
                    rifle_bullet_t = 0; /* bala para no primeiro impacto */
                    break;
                }
            }
        }
        if (rifle_bullet_t > 0) rifle_bullet_t--;
    }
    if (cooldown > 0) cooldown--;
    if (explosion_t > 0) explosion_t--;
    if (grenade_active) {
        grenade_x += grenade_vx; grenade_y += grenade_vy;
        if (grenade_x < 0 || grenade_x >= GPU_W || grenade_y < 0 || grenade_y >= FLOOR_Y)
            explode_grenade();
        else for (int i = 0; i < MAX_ZOMBIES; ++i) {
            Zombie *z = &zom[i];
            if (!z->alive || z->dying) continue;
            float zx = z->x + (z->is_boss ? 24.0f : 8.0f);
            float zy = FLOOR_Y - (z->is_boss ? 24.0f : 8.0f);
            if (fabsf(zx - grenade_x) < (z->is_boss ? 25.0f : 10.0f) &&
                fabsf(zy - grenade_y) < (z->is_boss ? 25.0f : 10.0f)) {
                explode_grenade(); break;
            }
        }
    }
    if (in->shoot_held && !reloading && *mag > 0 && cooldown == 0 &&
        (!weapon || !grenade_active)) {
        if (weapon) launch_grenade(in->mouse_x, in->mouse_y);
        else fire(in->mouse_x, in->mouse_y);
        (*mag)--;
        cooldown = weapon ? 28 : FIRE_COOLDOWN;
    }
    update_pickups();

    /* --- ondas de zumbis (escala ate a onda 4 = chefe) --- */
    {
        int alive_count = 0;
        for (int i = 0; i < MAX_ZOMBIES; i++)
            if (zom[i].alive) alive_count++;

        if (wave_break_t > 0) {
            wave_break_t--;
        } else if (wave_num == 0 && wave_spawn_cd > 0) {
            if (--wave_spawn_cd <= 0) {
                wave_num = 1;
                wave_notice_t = WAVE_NOTICE_FRAMES;
                wave_to_spawn = wave_common_count(1);
                wave_spawned_total = 0;
                wave_spawn_cd = 1;
            }
        } else if (wave_num == WAVE_BOSS && !boss_spawned && wave_to_spawn == 0
                   && alive_count == 0 && wave_break_t == 0) {
            /* Onda 5: cria o Boss Ogro com 48x48 e 9 partes de sprite. */
            for (int i = 0; i < MAX_ZOMBIES; i++) {
                if (!zom[i].alive) {
                    zom[i].alive = 1;
                    zom[i].dying = 0;
                    zom[i].anim = 0;
                    zom[i].state = Z_WALK;
                    zom[i].atk_t = zom[i].cool = zom[i].hit_done = 0;
                    zom[i].is_boss = 1;
                    zom[i].hp = CUR->boss_hp;        /* precisa de varios tiros */
                    zom[i].x = (rnd() & 1u) ? -BOSS_SIZE - 8.0f : (float)GPU_W + 8.0f;
                    boss_spawned = 1;
                    /* Plataformas ja posicionadas desde a onda 4. */
                    break;
                }
            }
        } else if (wave_to_spawn > 0) {
            if (--wave_spawn_cd <= 0) {
                int spawned = 0;
                for (int i = 0; i < MAX_ZOMBIES; i++) {
                    if (!zom[i].alive) {
                        zom[i].alive = 1;
                        zom[i].dying = 0;
                        zom[i].anim = 0;
                        zom[i].state = Z_WALK;
                        zom[i].atk_t = zom[i].cool = zom[i].hit_done = 0;
                        zom[i].is_boss = 0;
                        zom[i].hp = zombie_hp_for_wave(wave_num);
                        {
                            /* alterna: par nasce a direita, impar a esquerda */
                            float off = (float)((wave_spawned_total / 2 % 3) * 18);
                            if (wave_spawned_total & 1)
                                zom[i].x = -16.0f - off;              /* esquerda, fora da tela */
                            else
                                zom[i].x = (float)GPU_W + 8.0f + off; /* direita, fora da tela */
                        }
                        wave_to_spawn--;
                        wave_spawned_total++;
                        wave_spawn_cd = CUR->spawn_gap;
                        spawned = 1;
                        break;
                    }
                }
                if (!spawned)
                    wave_spawn_cd = 12; /* OAM cheia: tenta de novo em breve */
            }
        } else if (alive_count == 0 && wave_num > 0 && wave_num < WAVE_MAX) {
            /* onda limpa -> pausa -> proxima */
            wave_break_t = WAVE_BREAK_FRAMES;


            award_wave_bonus(wave_num);
            wave_num++;
            if (wave_num == 4 || wave_num == WAVE_BOSS) {
                boss_plat_clock = 0;
                for (int p = 0; p < BOSS_PLAT_COUNT; ++p)
                    boss_plat_x[p] = cam_x + (float)(54 + p * 88);
            }
            wave_notice_t = WAVE_NOTICE_FRAMES;
            wave_to_spawn = wave_common_count(wave_num);
            wave_spawned_total = 0;
            wave_spawn_cd = CUR->spawn_gap;
            if (wave_num == WAVE_BOSS)
                wave_to_spawn = 0; /* comuns = 0; o bloco do boss cuida */
        }
        /* Apos derrotar o chefe (boss_defeated): sem mais spawns */
    }

    float pc = px + 8.0f;
    for (int i = 0; i < MAX_ZOMBIES; i++) {
        Zombie *z = &zom[i];
        if (!z->alive) continue;

        if (z->dying) {
            if (--z->dtimer <= 0) z->alive = 0;
            continue;
        }

        float zc = z->x + (z->is_boss ? 24.0f : 8.0f);
        float dist = fabsf(zc - pc);
        float side = (zc >= pc) ? 1.0f : -1.0f;

        if (z->is_boss) {
            /* Chefao: anda, investe, ataca e recupera. */
            if (z->state == Z_WALK) {
                if (z->cool > 0) z->cool--;
                if (dist <= BOSS_ATTACK_RANGE) {
                    z->state = Z_ATTACK;
                    z->atk_t = z->hit_done = z->anim = 0;
                } else if (dist > BOSS_DASH_MIN && dist < BOSS_DASH_MAX && z->cool == 0) {
                    z->state = Z_DASH;
                    z->atk_t = z->anim = 0;
                } else {
                    z->x -= side * BOSS_WALK_SPEED;
                    z->anim++;
                }
            } else if (z->state == Z_DASH) {
                if (dist <= BOSS_ATTACK_RANGE) {
                    z->state = Z_ATTACK;
                    z->atk_t = z->hit_done = z->anim = 0;
                } else if (z->atk_t >= BOSS_DASH_DURATION) {
                    z->state = Z_COOL;
                    z->cool = BOSS_DASH_COOLDOWN;
                    z->anim = 0;
                } else {
                    float step = BOSS_DASH_SPEED;
                    float gap = dist - BOSS_ATTACK_RANGE;
                    if (step > gap) step = gap;
                    z->x -= side * step;
                    z->atk_t++;
                    z->anim++;
                    if (fabsf((z->x + 24.0f) - pc) <= BOSS_ATTACK_RANGE) {
                        z->state = Z_ATTACK;
                        z->atk_t = z->hit_done = z->anim = 0;
                    }
                }
            } else if (z->state == Z_ATTACK) {
                /* Recalcula alcance no instante do golpe. */
                float hit_dist = fabsf((z->x + 24.0f) - pc);
                if (z->atk_t >= BOSS_ATTACK_RATE && !z->hit_done &&
                    hit_dist <= BOSS_ATTACK_RANGE && invul == 0) {
                    z->hit_done = 1;
                    lives--;
                    invul = INVUL_TIME;
                    if (lives <= 0) { state = GAME_OVER; return; }
                }
                z->atk_t++;
                if (z->atk_t >= BOSS_ATTACK_FRAMES * BOSS_ATTACK_RATE) {
                    z->state = Z_COOL;
                    z->cool = BOSS_ATTACK_COOLDOWN;
                    z->anim = 0;
                }
            } else if (z->state == Z_COOL) {
                if (--z->cool <= 0) {
                    z->cool = 0;
                    z->state = Z_WALK;
                    z->anim = 0;
                }
            }
        } else {
            /* Zumbis comuns: mantem IA e ataque originais. */
            if (z->state == Z_WALK) {
                if (dist <= ZOMBIE_ATTACK_RANGE) {
                    z->state = Z_ATTACK;
                    z->atk_t = 0;
                    z->hit_done = 0;
                } else {
                    z->x -= side * CUR->zspeed;
                    z->anim++;
                }
            }
            if (z->state == Z_ATTACK) {
                float target = pc + side * ZOMBIE_ATTACK_DX - 8.0f;
                z->x += (target - z->x) * 0.25f;
                int frame = z->atk_t / ZOMBIE_ATTACK_RATE;
                if (frame >= ZOMBIE_HIT_FROM && frame <= ZOMBIE_HIT_TO &&
                    !z->hit_done && dist <= ZOMBIE_ATTACK_RANGE && invul == 0) {
                    z->hit_done = 1;
                    lives--;
                    invul = INVUL_TIME;
                    if (lives <= 0) { state = GAME_OVER; return; }
                }
                z->atk_t++;
                if (z->atk_t >= ZOMBIE_ATTACK_FRAMES * ZOMBIE_ATTACK_RATE) {
                    z->state = Z_COOL;
                    z->cool = CUR->cooldown;
                }
            } else if (z->state == Z_COOL) {
                if (--z->cool <= 0) z->state = Z_WALK;
            }
        }

        if (z->x < -80.0f || z->x > (float)GPU_W + 80.0f)
            z->alive = 0;
    }

    if (invul > 0) invul--;
    if (wave_num == WAVE_MAX && boss_spawned && boss_defeated &&
        wave_to_spawn == 0 && wave_break_t == 0) {
        int remaining = 0;
        for (int i = 0; i < MAX_ZOMBIES; ++i) remaining += zom[i].alive;
        if (!remaining) { award_wave_bonus(WAVE_MAX); state = VICTORY; }
    }
}

/* ---------- Draw ---------- */
