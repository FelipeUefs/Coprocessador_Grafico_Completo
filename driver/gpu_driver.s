.syntax unified
.arch armv7-a
.text

/* Constantes de Sistema Linux ARM EABI */
.equ SYS_OPEN,     5
.equ SYS_CLOSE,    6
.equ SYS_MUNMAP,   91
.equ SYS_MMAP2,    192
.equ O_RDWR_SYNC,  0x101002      /* O_RDWR | O_SYNC */
.equ PROT_RW,      0x3           /* PROT_READ | PROT_WRITE */
.equ MAP_SHARED,   0x1

/* Mapeamento Fisico HPS-to-FPGA Lightweight Bridge */
.equ LW_BRIDGE_BASE_PAGE, 0xFF200
.equ MAP_SIZE,            4096
.equ REG_CMD_OFFSET,      0x00
.equ REG_STATUS_OFFSET,   0x04
.equ POLL_TIMEOUT,        0x100000   /* B4: limite de espera da FIFO; retorna -1 se estourar */

/* =========================================================================
 * DECLARACAO DE FUNCOES
 * ========================================================================= */
.global gpu_init
.type gpu_init, %function
.global gpu_close
.type gpu_close, %function
.global gpu_read_status
.type gpu_read_status, %function
.global gpu_write_cmd
.type gpu_write_cmd, %function

.global gpu_drv_bg_scroll
.type gpu_drv_bg_scroll, %function
.global gpu_drv_bg_color
.type gpu_drv_bg_color, %function

.global gpu_drv_spr_id
.type gpu_drv_spr_id, %function
.global gpu_drv_spr_pos
.type gpu_drv_spr_pos, %function
.global gpu_drv_spr_tile
.type gpu_drv_spr_tile, %function
.global gpu_drv_spr_flags
.type gpu_drv_spr_flags, %function

.global gpu_drv_rect_id
.type gpu_drv_rect_id, %function
.global gpu_drv_rect_p0
.type gpu_drv_rect_p0, %function
.global gpu_drv_rect_p1
.type gpu_drv_rect_p1, %function
.global gpu_drv_rect_style
.type gpu_drv_rect_style, %function

.global gpu_drv_tri_id
.type gpu_drv_tri_id, %function
.global gpu_drv_tri_v0
.type gpu_drv_tri_v0, %function
.global gpu_drv_tri_v1
.type gpu_drv_tri_v1, %function
.global gpu_drv_tri_v2
.type gpu_drv_tri_v2, %function
.global gpu_drv_tri_style
.type gpu_drv_tri_style, %function

.global gpu_drv_pal_color
.type gpu_drv_pal_color, %function
.global gpu_drv_tile_write
.type gpu_drv_tile_write, %function
.global gpu_drv_frame_commit
.type gpu_drv_frame_commit, %function
.global gpu_drv_vram_enable
.type gpu_drv_vram_enable, %function
.global gpu_drv_fb_set
.type gpu_drv_fb_set, %function
.global gpu_drv_fb_pair
.type gpu_drv_fb_pair, %function


/* =========================================================================
 * Funcoes Base
 * ========================================================================= */
gpu_init:
    push {r4-r8, lr}
    ldr r0, =dev_mem_path
    ldr r1, =O_RDWR_SYNC
    mov r2, #0
    mov r7, #SYS_OPEN
    svc #0
    cmp r0, #0
    blt init_fail
    
    ldr r4, =mem_fd
    str r0, [r4]
    mov r4, r0                  /* r4 = fd */

    mov r0, #0
    mov r1, #MAP_SIZE
    mov r2, #PROT_RW
    mov r3, #MAP_SHARED
    ldr r5, =LW_BRIDGE_BASE_PAGE
    mov r7, #SYS_MMAP2
    svc #0
    
    cmn r0, #4096               /* Verifica erro no retorno do mmap2 */
    bhi init_fail_close
    
    ldr r1, =gpu_base_ptr
    str r0, [r1]
    mov r0, #0
    pop {r4-r8, pc}

init_fail_close:
    mov r0, r4
    mov r7, #SYS_CLOSE
    svc #0
init_fail:
    mov r0, #-1
    pop {r4-r8, pc}

gpu_close:
    push {r4, r6, r7, lr}
    ldr r4, =gpu_base_ptr
    ldr r0, [r4]
    cmp r0, #0
    beq close_fd
    mov r1, #MAP_SIZE
    mov r7, #SYS_MUNMAP
    svc #0
    mov r0, #0
    str r0, [r4]
close_fd:
    ldr r4, =mem_fd
    ldr r0, [r4]
    cmp r0, #0
    blt close_done
    mov r7, #SYS_CLOSE
    svc #0
    mov r0, #-1
    str r0, [r4]
close_done:
    pop {r4, r6, r7, pc}

gpu_read_status:
    ldr r1, =gpu_base_ptr
    ldr r1, [r1]
    cmp r1, #0
    moveq r0, #0
    bxeq lr
    ldr r0, [r1, #REG_STATUS_OFFSET]
    bx lr

gpu_write_cmd:
    ldr r1, =gpu_base_ptr
    ldr r1, [r1]
    cmp r1, #0
    beq write_fail
    
    ldr r2, =POLL_TIMEOUT
poll_busy:
    ldr r3, [r1, #REG_STATUS_OFFSET]
    tst r3, #1                  /* Bit 0 = FIFO Full (BUSY) */
    beq fifo_ready
    subs r2, r2, #1
    bne poll_busy
    b write_fail

fifo_ready:
    str r0, [r1, #REG_CMD_OFFSET]
    dmb sy
    mov r0, #0
    bx lr

write_fail:
    mov r0, #-1
    bx lr

/* =========================================================================
 * ENGINE 1: BACKGROUND
 * ========================================================================= */
gpu_drv_bg_scroll:
    ubfx r0, r0, #0, #9         /* X: 9 bits (value[8:0] no decodificador) */
    ubfx r1, r1, #0, #8         /* Y: 8 bits (value[16:9] no decodificador) */
    orr  r0, r0, r1, lsl #9     /* Y deslocado 9 posições (casa com mvp_interface_bg.v) */
    orr  r0, r0, #(0x1 << 27)
    b    gpu_write_cmd

gpu_drv_bg_color:
    and  r0, r0, #0xFF
    orr  r0, r0, #(0x1 << 27)
    orr  r0, r0, #(0x1 << 23)
    b    gpu_write_cmd

/* =========================================================================
 * ENGINE 2: SPRITES
 * ========================================================================= */
gpu_drv_spr_id:
    and  r0, r0, #0x1F
    orr  r0, r0, #(0x2 << 27)
    b    gpu_write_cmd

gpu_drv_spr_pos:
    ubfx r0, r0, #0, #9         /* X: 9 bits (value[8:0]) */
    ubfx r1, r1, #0, #8         /* Y: 8 bits (value[16:9]) */
    orr  r0, r0, r1, lsl #9     /* Y deslocado 9 posições (casa com mvp_interface_bg.v) */
    orr  r0, r0, #(0x2 << 27)
    orr  r0, r0, #(0x1 << 23)
    b    gpu_write_cmd

gpu_drv_spr_tile:
    and  r0, r0, #0xFF
    orr  r0, r0, #(0x2 << 27)
    orr  r0, r0, #(0x2 << 23)
    b    gpu_write_cmd

gpu_drv_spr_flags:
    and  r0, r0, #1
    and  r1, r1, #1
    and  r2, r2, #1
    orr  r0, r0, r1, lsl #1
    orr  r0, r0, r2, lsl #2
    orr  r0, r0, #(0x2 << 27)
    orr  r0, r0, #(0x3 << 23)
    b    gpu_write_cmd

/* =========================================================================
 * ENGINE 3: RETANGULO
 * ========================================================================= */
gpu_drv_rect_id:
    and  r0, r0, #3
    orr  r0, r0, #(0x3 << 27)       /* REG 0 */
    b    gpu_write_cmd

gpu_drv_rect_p0:
    ubfx r0, r0, #0, #9         /* X: 9 bits (value[8:0]) */
    ubfx r1, r1, #0, #8         /* Y: 8 bits (value[16:9]) */
    orr  r0, r0, r1, lsl #9
    orr  r0, r0, #(0x3 << 27)
    orr  r0, r0, #(0x1 << 23)       /* REG 1 */
    b    gpu_write_cmd

gpu_drv_rect_p1:
    ubfx r0, r0, #0, #9         /* X: 9 bits (value[8:0]) */
    ubfx r1, r1, #0, #8         /* Y: 8 bits (value[16:9]) */
    orr  r0, r0, r1, lsl #9
    orr  r0, r0, #(0x3 << 27)
    orr  r0, r0, #(0x2 << 23)       /* REG 2 */
    b    gpu_write_cmd

gpu_drv_rect_style:
    and  r0, r0, #0xFF
    and  r1, r1, #1
    orr  r0, r0, r1, lsl #8
    orr  r0, r0, #(0x3 << 27)
    orr  r0, r0, #(0x3 << 23)       /* REG 3 (Gera rect_wr) */
    b    gpu_write_cmd

/* =========================================================================
 * ENGINE 4: TRIANGULO
 * ========================================================================= */
gpu_drv_tri_id:
    and  r0, r0, #3
    orr  r0, r0, #(0x4 << 27)       /* REG 0 */
    b    gpu_write_cmd

gpu_drv_tri_v0:
    ubfx r0, r0, #0, #10
    ubfx r1, r1, #0, #9
    orr  r0, r0, r1, lsl #10
    orr  r0, r0, #(0x4 << 27)
    orr  r0, r0, #(0x1 << 23)       /* REG 1 */
    b    gpu_write_cmd

gpu_drv_tri_v1:
    ubfx r0, r0, #0, #10
    ubfx r1, r1, #0, #9
    orr  r0, r0, r1, lsl #10
    orr  r0, r0, #(0x4 << 27)
    orr  r0, r0, #(0x2 << 23)       /* REG 2 */
    b    gpu_write_cmd

gpu_drv_tri_v2:
    ubfx r0, r0, #0, #10
    ubfx r1, r1, #0, #9
    orr  r0, r0, r1, lsl #10
    orr  r0, r0, #(0x4 << 27)
    orr  r0, r0, #(0x3 << 23)       /* REG 3 */
    b    gpu_write_cmd

gpu_drv_tri_style:
    and  r0, r0, #0xFF
    and  r1, r1, #1
    orr  r0, r0, r1, lsl #8
    orr  r0, r0, #(0x4 << 27)
    orr  r0, r0, #(0x4 << 23)       /* REG 4 (Gera tri_wr) */
    b    gpu_write_cmd

/* =========================================================================
 * ENGINE 5: PALETA
 * ========================================================================= */
gpu_drv_pal_color:
    push {r4, r5, r6, lr}
    mov  r4, r2
    mov  r5, r3
    
    and  r0, r0, #0xFF
    and  r1, r1, #0xFF
    orr  r0, r1, r0, lsl #8
    orr  r0, r0, #(0x5 << 27)
    bl   gpu_write_cmd
    cmp  r0, #0
    bne  pal_end

    and  r4, r4, #0xFF
    and  r5, r5, #0xFF
    orr  r0, r5, r4, lsl #8
    orr  r0, r0, #(0x5 << 27)
    orr  r0, r0, #(0x1 << 23)
    bl   gpu_write_cmd

pal_end:
    pop  {r4, r5, r6, pc}


/* =========================================================================
 * ENGINE 6: TILEMAP E QUADRO (R4, R5)
 *   gpu_drv_tile_write(addr, tile): addr = indice 0..1199 (40x30), tile 0..255
 *   gpu_drv_frame_commit(): o jogo terminou o quadro; o hardware troca o banco no VBlank
 * ========================================================================= */
gpu_drv_tile_write:
    ubfx r0, r0, #0, #11         /* addr */
    and  r1, r1, #0xFF           /* tile */
    orr  r0, r1, r0, lsl #8
    orr  r0, r0, #(0x6 << 27)    /* engine 6, reg 0 */
    b    gpu_write_cmd

gpu_drv_frame_commit:
    mov  r0, #(0x6 << 27)
    orr  r0, r0, #(0x1 << 23)    /* engine 6, reg 1 */
    b    gpu_write_cmd

/* ENGINE 7: camada de imagem (framebuffer). on=1 mostra, on=0 esconde */
gpu_drv_vram_enable:
    and  r0, r0, #1
    orr  r0, r0, #(0x7 << 27)
    b    gpu_write_cmd

/* ENGINE 8: escrita no framebuffer (imagem de tela cheia, 320x240)
 *   gpu_drv_fb_set(addr): define o endereco (17 bits) do proximo par
 *   gpu_drv_fb_pair(p0, p1): grava dois pixels (8 bits cada) e avanca 2 */
gpu_drv_fb_set:
    ubfx r0, r0, #0, #17
    orr  r0, r0, #(0x8 << 27)
    b    gpu_write_cmd

gpu_drv_fb_pair:
    and  r0, r0, #0xFF
    and  r1, r1, #0xFF
    orr  r0, r0, r1, lsl #8
    orr  r0, r0, #(0x8 << 27)
    orr  r0, r0, #(0x1 << 23)
    b    gpu_write_cmd


/* API publica: sequenciamento e RLE inteiramente no driver. */

.global gpu_bg_scroll
.type gpu_bg_scroll, %function
gpu_bg_scroll:
    b gpu_drv_bg_scroll

.global gpu_tile
.type gpu_tile, %function
gpu_tile:
    b gpu_drv_tile_write

.global gpu_frame_commit
.type gpu_frame_commit, %function
gpu_frame_commit:
    b gpu_drv_frame_commit

.global gpu_vram
.type gpu_vram, %function
gpu_vram:
    cmp r0, #0
    movne r0, #1
    b gpu_drv_vram_enable

.global gpu_sprite
.type gpu_sprite, %function
gpu_sprite:
    push {r4-r8, lr}
    mov r4, r1
    mov r5, r2
    mov r6, r3
    bl gpu_drv_spr_id
    mov r0, r4
    mov r1, r5
    bl gpu_drv_spr_pos
    mov r0, r6
    bl gpu_drv_spr_tile
    ldr r0, [sp, #24]
    ldr r1, [sp, #28]
    ldr r2, [sp, #32]
    cmp r0, #0
    movne r0, #1
    cmp r1, #0
    movne r1, #1
    cmp r2, #0
    movne r2, #1
    bl gpu_drv_spr_flags
    pop {r4-r8, pc}

.global gpu_rect
.type gpu_rect, %function
gpu_rect:
    push {r4-r8, lr}
    mov r4, r1
    mov r5, r2
    mov r6, r3
    bl gpu_drv_rect_id
    mov r0, r4
    mov r1, r5
    bl gpu_drv_rect_p0
    mov r0, r6
    ldr r1, [sp, #24]
    bl gpu_drv_rect_p1
    ldr r0, [sp, #28]
    ldr r1, [sp, #32]
    cmp r1, #0
    movne r1, #1
    bl gpu_drv_rect_style
    pop {r4-r8, pc}

.global gpu_tri
.type gpu_tri, %function
gpu_tri:
    push {r4-r8, lr}
    mov r4, r1
    mov r5, r2
    mov r6, r3
    bl gpu_drv_tri_id
    mov r0, r4
    mov r1, r5
    bl gpu_drv_tri_v0
    mov r0, r6
    ldr r1, [sp, #24]
    bl gpu_drv_tri_v1
    ldr r0, [sp, #28]
    ldr r1, [sp, #32]
    bl gpu_drv_tri_v2
    ldr r0, [sp, #36]
    ldr r1, [sp, #40]
    cmp r1, #0
    movne r1, #1
    bl gpu_drv_tri_style
    pop {r4-r8, pc}

.global gpu_fb_upload
.type gpu_fb_upload, %function
gpu_fb_upload:
    push {r4-r10, lr}
    mov r4, r0              /* cursor RLE */
    mov r5, r1              /* bytes restantes */
    mov r6, #0              /* pixel pendente? */
    mov r0, #0
    bl gpu_drv_fb_set
.Lrle_next:
    cmp r5, #2
    blo .Lrle_done
    ldrb r7, [r4], #1       /* quantidade */
    ldrb r8, [r4], #1       /* cor */
    sub r5, r5, #2
.Lrle_pixel:
    cmp r7, #0
    beq .Lrle_next
    sub r7, r7, #1
    cmp r6, #0
    bne .Lrle_pair
    mov r9, r8
    mov r6, #1
    b .Lrle_pixel
.Lrle_pair:
    mov r0, r9
    mov r1, r8
    bl gpu_drv_fb_pair
    mov r6, #0
    b .Lrle_pixel
.Lrle_done:
    pop {r4-r10, pc}

/* =========================================================================
 * VARIAVEIS GLOBAIS ALINHADAS
 * ========================================================================= */
.data
.balign 4
dev_mem_path: .asciz "/dev/mem"
.balign 4
mem_fd:       .word -1
gpu_base_ptr: .word 0

.section .note.GNU-stack,"",%progbits
