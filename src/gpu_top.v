// =============================================================================
// gpu_top.v
// IP Avalon-MM do coprocessador (HPS → FIFO → decoder ISA)
//
// Conduit video_out inclui:
//   - Background (scroll, cor)
//   - Sprites (id, pos, tile, flags + wr_*)
//   - Polígonos OAM: rect_id/rect_wr e tri_id/tri_wr + geometry
//   - Paleta (wren, addr, data)
//
// Ping-pong de sprites/BG é controlado em ghrd_top (clk_25m), não aqui.
// =============================================================================
module gpu_top (
    input  wire        clk,
    input  wire        reset,
    input  wire        fim_de_quadro,

    input  wire [1:0]  avs_address,
    input  wire        avs_write,
    input  wire [31:0] avs_writedata,
    input  wire        avs_read,
    output wire [31:0] avs_readdata,

    output wire [8:0]  bg_scroll_x,
    output wire [7:0]  bg_scroll_y,
    output wire [7:0]  bg_color,

    output wire [4:0]  spr_id,
    output wire [8:0]  spr_x,
    output wire [7:0]  spr_y,
    output wire [7:0]  spr_tile,
    output wire        spr_enable,
    output wire        spr_hflip,
    output wire        spr_vflip,
    output wire        spr_wr_pos,
    output wire        spr_wr_tile,
    output wire        spr_wr_flags,

    // Polígonos — OAM via id + wr (Opção A)
    output wire [1:0]        rect_id,
    output wire [8:0]        rect_x0,
    output wire [7:0]        rect_y0,
    output wire [8:0]        rect_x1,
    output wire [7:0]        rect_y1,
    output wire [7:0]        rect_color,
    output wire              rect_enable,
    output wire              rect_wr,

    output wire [1:0]        tri_id,
    output wire signed [9:0] tri_x0,
    output wire signed [8:0] tri_y0,
    output wire signed [9:0] tri_x1,
    output wire signed [8:0] tri_y1,
    output wire signed [9:0] tri_x2,
    output wire signed [8:0] tri_y2,
    output wire [7:0]        tri_color,
    output wire              tri_enable,
    output wire              tri_wr,

    output wire        paleta_wren,
    output wire [7:0]  paleta_wr_addr,
    output wire [23:0] paleta_wr_data,

    // R1: canal de comandos com handshake para o dominio de 25 MHz
    output wire        cmd_valid,
    output wire [71:0] cmd_payload,
    input  wire        cmd_ready
);

    wire [31:0] fifo_q;
    wire        fifo_rdreq;
    wire        fifo_empty;
    wire        fifo_full;

    wire fifo_wrreq = avs_write && (avs_address == 2'b00);
    assign avs_readdata = (avs_read && (avs_address == 2'b01)) ? {30'd0, fifo_empty, fifo_full} : 32'd0;
    // Ping-pong de sprites/BG é controlado em ghrd_top (clk_25m).

    fifo_32bcomand u_fifo (
        .clock (clk),
        .data  (avs_writedata),
        .wrreq (fifo_wrreq),
        .rdreq (fifo_rdreq),
        .empty (fifo_empty),
        .full  (fifo_full),
        .q     (fifo_q),
        .usedw ()
    );

    mvp_interface_bg u_decodificador (
        .clk           (clk),
        .reset         (reset),
        .fim_de_quadro (fim_de_quadro),
        .fifo_q        (fifo_q),
        .fifo_empty    (fifo_empty),
        .fifo_rdreq    (fifo_rdreq),
        .bg_scroll_x   (bg_scroll_x),
        .bg_scroll_y   (bg_scroll_y),
        .bg_color      (bg_color),
        .spr_id        (spr_id),
        .spr_x         (spr_x),
        .spr_y         (spr_y),
        .spr_tile      (spr_tile),
        .spr_enable    (spr_enable),
        .spr_hflip     (spr_hflip),
        .spr_vflip     (spr_vflip),
        .spr_wr_pos    (spr_wr_pos),
        .spr_wr_tile   (spr_wr_tile),
        .spr_wr_flags  (spr_wr_flags),
        .rect_id       (rect_id),
        .rect_x0       (rect_x0),
        .rect_y0       (rect_y0),
        .rect_x1       (rect_x1),
        .rect_y1       (rect_y1),
        .rect_color    (rect_color),
        .rect_enable   (rect_enable),
        .rect_wr       (rect_wr),
        .tri_id        (tri_id),
        .tri_x0        (tri_x0),
        .tri_y0        (tri_y0),
        .tri_x1        (tri_x1),
        .tri_y1        (tri_y1),
        .tri_x2        (tri_x2),
        .tri_y2        (tri_y2),
        .tri_color     (tri_color),
        .tri_enable    (tri_enable),
        .tri_wr        (tri_wr),
        .paleta_wren   (paleta_wren),
        .paleta_wr_addr(paleta_wr_addr),
        .paleta_wr_data(paleta_wr_data),
        .cmd_valid     (cmd_valid),
        .cmd_payload   (cmd_payload),
        .cmd_ready     (cmd_ready)
    );
endmodule