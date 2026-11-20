/* platform_linux.c - entrada (teclado e mouse USB via evdev) e temporizacao em Linux.
 * Uma thread le /dev/input/event* e atualiza um estado protegido por mutex.
 * O laço principal copia esse estado a cada quadro (platform_poll_input).
 * Variavel de ambiente INPUT_DEV: usa um unico arquivo de eventos (para teste). */
#define _GNU_SOURCE
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/input.h>
#include <poll.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include "platform.h"

#define MAX_DEVS    16
#define MOUSE_SENS  0.5f          /* pixels logicos (320x240) por unidade de REL_X/REL_Y */
#define FRAME_NS    16666667L     /* 60 Hz */
#define LOG_W       320
#define LOG_H       240

static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
static double pending_event_time = 0.0;
static double frame_event_time = 0.0;
static double input_clock_now(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (double)t.tv_sec + (double)t.tv_nsec / 1e9;
}


/* estado compartilhado: escrito pela thread de entrada, lido pelo laço principal */
static float cur_x = LOG_W / 2, cur_y = LOG_H / 2;
static int held_left, held_right, held_jump, held_shoot;
static int ev_click, ev_up, ev_down, ev_enter, ev_reload, ev_pause, ev_restart, ev_weapon1, ev_weapon2;

static int devfd[MAX_DEVS];
static int ndev;
static pthread_t tid;
static struct timespec next_frame;

static float clampf(float v, float lo, float hi) { return v < lo ? lo : (v > hi ? hi : v); }

/* chamado com o mutex travado */
static void handle_event(const struct input_event *e)
{
    /* Registra apenas eventos de entrada relevantes para o jogo. */
    int relevant = (e->type == EV_REL && (e->code == REL_X || e->code == REL_Y)) ||
        (e->type == EV_KEY && (e->code == KEY_A || e->code == KEY_LEFT ||
        e->code == KEY_D || e->code == KEY_RIGHT || e->code == KEY_W ||
        e->code == KEY_SPACE || e->code == KEY_UP || e->code == KEY_DOWN ||
        e->code == KEY_ENTER || e->code == KEY_R || e->code == KEY_1 ||
        e->code == KEY_2 || e->code == KEY_P || e->code == KEY_F5 ||
        e->code == BTN_LEFT));
    if (relevant && pending_event_time == 0.0) pending_event_time = input_clock_now();
    if (e->type == EV_REL) {
        if (e->code == REL_X) cur_x = clampf(cur_x + e->value * MOUSE_SENS, 0, LOG_W - 1);
        if (e->code == REL_Y) cur_y = clampf(cur_y + e->value * MOUSE_SENS, 0, LOG_H - 1);
        return;
    }
    if (e->type != EV_KEY) return;

    int down  = (e->value != 0);
    int press = (e->value == 1);       /* borda de subida (ignora autorepeat = 2) */
    switch (e->code) {
    case KEY_A:     case KEY_LEFT:  held_left  = down; break;
    case KEY_D:     case KEY_RIGHT: held_right = down; break;
    case KEY_W:                     held_jump  = down; break;
    case KEY_SPACE:
        held_jump = down;
        if (press) ev_enter = 1;       /* Espaco tambem seleciona no menu */
        break;
    case KEY_UP:    if (press) ev_up    = 1; break;
    case KEY_DOWN:  if (press) ev_down  = 1; break;
    case KEY_ENTER: if (press) ev_enter = 1; break;
    case KEY_R:     if (press) ev_reload = 1; break;
    case KEY_1:     if (press) ev_weapon1 = 1; break;
    case KEY_2:     if (press) ev_weapon2 = 1; break;
    case KEY_P:     if (press) ev_pause = 1; break;
    case KEY_F5:    if (press) ev_restart = 1; break;
    case BTN_LEFT:
        held_shoot = down;
        if (press) ev_click = 1;
        break;
    default: break;
    }
}

static void *input_thread(void *arg)
{
    (void)arg;
    struct pollfd pfd[MAX_DEVS];
    struct input_event buf[64];
    for (;;) {
        for (int i = 0; i < ndev; i++) { pfd[i].fd = devfd[i]; pfd[i].events = POLLIN; }
        int r = poll(pfd, ndev, -1);
        if (r < 0) { if (errno == EINTR) continue; break; }
        for (int i = 0; i < ndev; i++) {
            if (!(pfd[i].revents & POLLIN)) continue;
            ssize_t n = read(devfd[i], buf, sizeof buf);
            if (n <= 0) continue;
            int count = (int)(n / sizeof(struct input_event));
            pthread_mutex_lock(&lock);
            for (int k = 0; k < count; k++) handle_event(&buf[k]);
            pthread_mutex_unlock(&lock);
        }
    }
    return NULL;
}

static void open_devices(void)
{
    const char *one = getenv("INPUT_DEV");
    if (one) {                                   /* modo teste: um arquivo de eventos */
        devfd[ndev] = open(one, O_RDONLY);
        if (devfd[ndev] >= 0) ndev++;
        else perror("INPUT_DEV");
        return;
    }
    DIR *d = opendir("/dev/input");
    if (!d) { perror("opendir /dev/input"); return; }
    struct dirent *de;
    while ((de = readdir(d)) && ndev < MAX_DEVS) {
        if (strncmp(de->d_name, "event", 5) != 0) continue;
        char path[300];
        snprintf(path, sizeof path, "/dev/input/%s", de->d_name);
        int fd = open(path, O_RDONLY);
        if (fd >= 0) devfd[ndev++] = fd;
        else fprintf(stderr, "aviso: sem acesso a %s (rode com sudo?)\n", path);
    }
    closedir(d);
}

void platform_init(void)
{
    open_devices();
    if (ndev == 0)
        fprintf(stderr, "aviso: nenhum dispositivo de entrada aberto; o jogo so responde a nada\n");
    pthread_create(&tid, NULL, input_thread, NULL);
    clock_gettime(CLOCK_MONOTONIC, &next_frame);
}

void platform_poll_input(input_t *in)
{
    pthread_mutex_lock(&lock);
    frame_event_time = pending_event_time;
    pending_event_time = 0.0;
    in->left       = held_left;
    in->right      = held_right;
    in->jump       = held_jump;
    in->shoot_held = held_shoot;
    in->mouse_x    = (int)cur_x;
    in->mouse_y    = (int)cur_y;
    in->weapon1 = ev_weapon1; in->weapon2 = ev_weapon2;
    in->pause = ev_pause; in->restart = ev_restart;
    in->click      = ev_click;   in->up     = ev_up;   in->down   = ev_down;
    in->enter      = ev_enter;   in->reload = ev_reload;
    /* bordas: consumidas a cada quadro */
    ev_click = ev_up = ev_down = ev_enter = ev_reload = ev_pause = ev_restart = ev_weapon1 = ev_weapon2 = 0;
    pthread_mutex_unlock(&lock);
}

void platform_wait_frame(void)
{
    /* alvo absoluto: evita deriva acumulada */
    next_frame.tv_nsec += FRAME_NS;
    if (next_frame.tv_nsec >= 1000000000L) { next_frame.tv_nsec -= 1000000000L; next_frame.tv_sec++; }
    clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &next_frame, NULL);
}

/* Leitura apenas pelo loop principal, depois de platform_poll_input(). */
double platform_input_event_time(void) { return frame_event_time; }
