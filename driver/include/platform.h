/* platform.h - o que depende da placa/SO: entrada (mouse/teclado) e temporizacao de quadro */
#ifndef PLATFORM_H
#define PLATFORM_H

typedef struct {
    int left, right, jump;     /* andar e pular                          */
    int shoot_held;            /* botao do mouse pressionado             */
    int reload;                /* tecla de recarga (edge)                */
    int mouse_x, mouse_y;      /* mira em coordenadas logicas 320x240    */
    int click;                 /* clique do mouse (borda de subida)      */
    int weapon1, weapon2;       /* teclas 1 e 2 (borda de subida) */
    int pause, restart;
    int up, down, enter;       /* navegacao do menu (bordas)             */
} input_t;

void platform_init(void);
void platform_poll_input(input_t *in);
/* Timestamp do evento evdev mais recente consumido no quadro; 0 = sem evento. */
double platform_input_event_time(void);
void platform_wait_frame(void);   /* bloqueia ate o proximo quadro (~60 Hz) */

#endif
