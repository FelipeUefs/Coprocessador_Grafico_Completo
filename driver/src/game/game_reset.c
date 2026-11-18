/* Modulo extraido da versao original de game.c; ordem de inclusao preservada. */
static void game_reset(void)
{
    state = PLAYING;
    end_sel = 0;
    pause_sel = 0;
    px = 80.0f;
    feet = FLOOR_Y;
    pvy = 0.0f;
    on_ground = 1;
    boss_plat_clock = 0;
    for (int i = 0; i < BOSS_PLAT_COUNT; ++i) {
        boss_plat_active[i] = 0;
        boss_plat_x[i] = 0.0f; /* posicionadas ao iniciar a arena do Boss */
    }
    facing_left = 0;
    lives = MAX_LIVES;
    invul = 0;
    ammo = RIFLE_MAG;
    rifle_reserve = 24;
    lanca_ammo = 0; lanca_reserve = 0;
    lanca_unlocked = 0; weapon = 0; walk_t = 0;
    grenade_active = 0; explosion_t = 0; pickup_clock = 120;
    for (int i = 0; i < MAX_PICKUPS; ++i) pickups[i].active = 0;
    reloading = 0;
    reload_t = 0;
    cooldown = 0;
    shot_t = 0;
    rifle_bullet_t = 0;




    cam_x = 0.0f;
    wave_notice_t = 0;
    wave_num = 0;
    wave_to_spawn = 0;
    wave_spawn_cd = 60;       /* pequena espera antes da 1a onda */
    wave_break_t = 0;
    wave_spawned_total = 0;
    boss_spawned = 0;
    boss_defeated = 0;
    score = 0; score_saved = 0; wave_bonus_mask = 0;
    for (int i = 0; i < MAX_ZOMBIES; i++) {
        zom[i].alive = zom[i].dying = zom[i].anim = zom[i].dtimer = 0;
        zom[i].state = Z_WALK;
        zom[i].atk_t = zom[i].cool = zom[i].hit_done = 0;
        zom[i].is_boss = 0;
        zom[i].hp = 1;
        zom[i].x = 0.0f;
    }
}

/* ---------- Tiro (hitscan na direcao facing ou mira do mouse) ---------- */
