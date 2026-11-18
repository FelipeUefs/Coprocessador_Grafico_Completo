/* Modulo extraido da versao original de game.c; ordem de inclusao preservada. */
static void fire(int mx, int my)
{
    float gx = px + (facing_left ? 2.0f : 14.0f);
    float gy = feet - 9.0f;
    float dx = (float)mx - gx;
    float dy = (float)my - gy;
    float len = sqrtf(dx * dx + dy * dy);
    if (len < 1.0f) {
        dx = facing_left ? -1.0f : 1.0f;
        dy = 0.0f;
    } else {
        dx /= len;
        dy /= len;
    }

    /* A bala agora causa dano somente quando toca um inimigo. */
    rifle_bx = gx; rifle_by = gy;
    rifle_vx = dx * 13.0f; rifle_vy = dy * 13.0f;
    rifle_bullet_t = 24;
    shot_t = 3;
}

/* Explosao: dano em area, sem ultrapassar a vida dos inimigos. */
static void explode_grenade(void)
{
    grenade_active = 0;
    explosion_x = grenade_x; explosion_y = grenade_y;
    explosion_t = EXPLOSION_FRAMES;
    for (int i = 0; i < MAX_ZOMBIES; ++i) {
        Zombie *z = &zom[i];
        if (!z->alive || z->dying) continue;
        float zx = z->x + (z->is_boss ? 24.0f : 8.0f);
        float zy = FLOOR_Y - (z->is_boss ? 24.0f : 8.0f);
        float dx = zx - explosion_x, dy = zy - explosion_y;
        if (dx * dx + dy * dy <= GRENADE_RADIUS * GRENADE_RADIUS) {
            z->hp -= GRENADE_DAMAGE;
            if (z->hp <= 0) {
                award_kill(z);
                z->dying = 1;
                z->dtimer = z->is_boss ? 24 : ZOMBIE_DEATH_FRAMES * ZOMBIE_DEATH_RATE;


                if (z->is_boss) boss_defeated = 1;
            }
        }
    }
}

static void launch_grenade(int mx, int my)
{
    float sx = px + 8.0f, sy = feet - 9.0f;
    float dx = mx - sx, dy = my - sy;
    float d = sqrtf(dx*dx + dy*dy);
    if (d < 1.0f) { dx = facing_left ? -1.0f : 1.0f; dy = 0; d = 1; }
    grenade_x = sx; grenade_y = sy;
    grenade_vx = GRENADE_SPEED * dx / d;
    grenade_vy = GRENADE_SPEED * dy / d;
    grenade_active = 1; shot_t = 3;
}

