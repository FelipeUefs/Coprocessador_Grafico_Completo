/* gpu.h - interface com o coprocessador.
 * Primitivas gpu_drv_* sao implementadas em assembly (gpu_driver.s).
 * Funcoes gpu_* de alto nivel sao wrappers finos em gpu_hl.c. */
#ifndef GPU_HDR_H
#define GPU_HDR_H

#include <stdint.h>

#define TELA_W 320
#define TELA_H 240
#define GPU_W  TELA_W     /* alias usado pelo game.c */
#define GPU_H  TELA_H

/* ---- assembly: acesso ao hardware (/dev/mem + FIFO) ---- */
int      gpu_init(void);          /* 0 = ok, -1 = erro */
void     gpu_close(void);
uint32_t gpu_read_status(void);

/* ---- assembly: primitivas por engine ---- */
int gpu_drv_bg_scroll(int x, int y);
int gpu_drv_bg_color(int color);

int gpu_drv_spr_id(int id);
int gpu_drv_spr_pos(int x, int y);
int gpu_drv_spr_tile(int tile);
int gpu_drv_spr_flags(int enable, int hflip, int vflip);

int gpu_drv_rect_id(int id);
int gpu_drv_rect_p0(int x0, int y0);
int gpu_drv_rect_p1(int x1, int y1);
int gpu_drv_rect_style(int color, int enable);

int gpu_drv_tri_id(int id);
int gpu_drv_tri_v0(int x0, int y0);
int gpu_drv_tri_v1(int x1, int y1);
int gpu_drv_tri_v2(int x2, int y2);
int gpu_drv_tri_style(int color, int enable);

int gpu_drv_pal_color(int index, int r, int g, int b);
int gpu_drv_tile_write(int addr, int tile);   /* R5: escreve tile no tilemap (banco oculto) */
int gpu_drv_frame_commit(void);              /* R4: fim do quadro; troca no VBlank */
int gpu_drv_vram_enable(int on);             /* engine 7: liga/desliga a imagem de fundo */
int gpu_drv_fb_set(int addr);                /* engine 8: endereco do framebuffer */
int gpu_drv_fb_pair(int p0, int p1);         /* engine 8: escreve dois pixels */

/* ---- C: wrappers de alto nivel (gpu_hl.c) usados pelo jogo ---- */
void gpu_bg_scroll(int x, int y);
void gpu_sprite(uint8_t id, int x, int y, uint8_t tile, int en, int hflip, int vflip);
void gpu_rect(uint8_t id, int x0, int y0, int x1, int y1, uint8_t color, int en);
void gpu_tile(uint16_t addr, uint8_t tile);
void gpu_frame_commit(void);
void gpu_vram(int on);
void gpu_fb_upload(const uint8_t *rle, unsigned n);   /* envia imagem RLE (count,valor) ao framebuffer */
void gpu_tri(uint8_t id, int x0, int y0, int x1, int y1, int x2, int y2, uint8_t color, int en);

#endif
