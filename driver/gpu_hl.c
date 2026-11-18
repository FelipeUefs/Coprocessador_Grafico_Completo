/* gpu_hl.c - wrappers de alto nivel limpos */
#include "gpu.h"

void gpu_bg_scroll(int x, int y)
{
    gpu_drv_bg_scroll(x, y);
}

void gpu_sprite(uint8_t id, int x, int y, uint8_t tile, int en, int hflip, int vflip)
{
    gpu_drv_spr_id(id);
    gpu_drv_spr_pos(x, y);
    gpu_drv_spr_tile(tile);
    gpu_drv_spr_flags(en ? 1 : 0, hflip ? 1 : 0, vflip ? 1 : 0);
}

void gpu_rect(uint8_t id, int x0, int y0, int x1, int y1, uint8_t color, int en)
{
    gpu_drv_rect_id(id);
    gpu_drv_rect_p0(x0, y0);
    gpu_drv_rect_p1(x1, y1);
    gpu_drv_rect_style(color, en ? 1 : 0);
}

void gpu_tri(uint8_t id, int x0, int y0, int x1, int y1, int x2, int y2, uint8_t color, int en)
{
    gpu_drv_tri_id(id);
    gpu_drv_tri_v0(x0, y0);
    gpu_drv_tri_v1(x1, y1);
    gpu_drv_tri_v2(x2, y2);
    gpu_drv_tri_style(color, en ? 1 : 0);
}
void gpu_tile(uint16_t addr, uint8_t tile)
{
    gpu_drv_tile_write(addr, tile);
}

void gpu_frame_commit(void)
{
    gpu_drv_frame_commit();
}

void gpu_vram(int on)
{
    gpu_drv_vram_enable(on ? 1 : 0);
}

/* Envia uma imagem 320x240 em RLE (pares count,valor) para o framebuffer. */
void gpu_fb_upload(const uint8_t *rle, unsigned n)
{
    gpu_drv_fb_set(0);
    int have = 0;
    uint8_t hold = 0;
    for (unsigned i = 0; i + 1 < n; i += 2) {
        unsigned count = rle[i];
        uint8_t v = rle[i + 1];
        for (unsigned k = 0; k < count; k++) {
            if (!have) { hold = v; have = 1; }
            else       { gpu_drv_fb_pair(hold, v); have = 0; }
        }
    }
}
