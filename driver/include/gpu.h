/* gpu.h - interface com o coprocessador.
 * API grafica implementada integralmente em gpu_driver.s. */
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

/* API publica implementada em gpu_driver.s. */
int gpu_drv_pal_color(int index, int r, int g, int b);
void gpu_bg_scroll(int x, int y);
void gpu_sprite(uint8_t id, int x, int y, uint8_t tile, int en, int hflip, int vflip);
void gpu_rect(uint8_t id, int x0, int y0, int x1, int y1, uint8_t color, int en);
void gpu_tile(uint16_t addr, uint8_t tile);
void gpu_frame_commit(void);
void gpu_vram(int on);
void gpu_fb_upload(const uint8_t *rle, unsigned n);   /* envia imagem RLE (count,valor) ao framebuffer */
void gpu_tri(uint8_t id, int x0, int y0, int x1, int y1, int x2, int y2, uint8_t color, int en);

#endif
