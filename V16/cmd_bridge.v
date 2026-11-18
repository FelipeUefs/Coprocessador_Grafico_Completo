// =============================================================================
// cmd_bridge.v  (R1, 25 MHz) Le o canal de comandos (async_fifo, 50->25 MHz) e
// gera os pulsos e registradores dos motores. Todas as saidas sao registradas
// no dominio de 25 MHz, entao os motores amostram sem cruzamento de clock.
// Escrita de tile (tipo 9) leva 2 ciclos: grava o banco oculto e depois o visivel.
// =============================================================================
module cmd_bridge (
    input  wire        clk,
    input  wire        reset,
    input  wire [71:0] rdata,
    input  wire        rempty,
    output wire        rd_en,
    input  wire        bank_read,

    output reg  [8:0]  bg_scroll_x,
    output reg  [7:0]  bg_scroll_y,
    output reg  [7:0]  bg_color,

    output reg  [4:0]  spr_id,
    output reg  [8:0]  spr_x,
    output reg  [7:0]  spr_y,
    output reg  [7:0]  spr_tile,
    output reg         spr_enable,
    output reg         spr_hflip,
    output reg         spr_vflip,
    output reg         spr_wr_pos,
    output reg         spr_wr_tile,
    output reg         spr_wr_flags,

    output reg  [1:0]  rect_id,
    output reg  [8:0]  rect_x0,
    output reg  [7:0]  rect_y0,
    output reg  [8:0]  rect_x1,
    output reg  [7:0]  rect_y1,
    output reg  [7:0]  rect_color,
    output reg         rect_enable,
    output reg         rect_wr,

    output reg  [1:0]  tri_id,
    output reg signed [9:0] tri_x0, tri_x1, tri_x2,
    output reg signed [8:0] tri_y0, tri_y1, tri_y2,
    output reg  [7:0]  tri_color,
    output reg         tri_enable,
    output reg         tri_wr,

    output reg         paleta_wren,
    output reg  [7:0]  paleta_wr_addr,
    output reg  [23:0] paleta_wr_data,

    output reg         commit_pulse,
    output reg         vram_en,
    output reg         fb_wr_en,
    output reg  [16:0] fb_wr_addr,
    output reg  [7:0]  fb_wr_data,
    output reg         tm_wr_en,
    output reg  [11:0] tm_wr_addr,
    output reg  [7:0]  tm_wr_data
);
    reg       tm_phase;          // 0 = proximo item; 1 = segunda gravacao do tilemap
    reg [10:0] tm_addr_hold;
    reg [7:0]  tm_data_hold;
    reg        tm_bank_first;
    reg        fb_phase;
    reg [16:0] fb_addr;
    reg [7:0]  fb_p1;

    assign rd_en = !rempty && !tm_phase && !fb_phase;
    wire [3:0]  t = rdata[71:68];
    wire [67:0] f = rdata[67:0];

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            tm_phase <= 1'b0;
            vram_en <= 1'b1;
            fb_wr_en <= 1'b0; fb_phase <= 1'b0; fb_addr <= 17'd0;
            bg_scroll_x <= 0; bg_scroll_y <= 0; bg_color <= 0;
            spr_wr_pos <= 0; spr_wr_tile <= 0; spr_wr_flags <= 0; spr_id <= 0;
            rect_wr <= 0; tri_wr <= 0; paleta_wren <= 0;
            commit_pulse <= 0; tm_wr_en <= 0;
            rect_id <= 0; tri_id <= 0; rect_enable <= 0; tri_enable <= 0;
        end else begin
            spr_wr_pos <= 0; spr_wr_tile <= 0; spr_wr_flags <= 0;
            rect_wr <= 0; tri_wr <= 0; paleta_wren <= 0;
            commit_pulse <= 0; tm_wr_en <= 0;
            fb_wr_en <= 1'b0;
            if (fb_phase) begin
                // segundo pixel do par
                fb_wr_en   <= 1'b1;
                fb_wr_addr <= fb_addr;
                fb_wr_data <= fb_p1;
                fb_addr    <= fb_addr + 17'd1;
                fb_phase   <= 1'b0;
            end else if (tm_phase) begin
                // segunda gravacao: banco visivel
                tm_wr_en   <= 1'b1;
                tm_wr_addr <= {bank_read, tm_addr_hold};
                tm_wr_data <= tm_data_hold;
                tm_phase   <= 1'b0;
            end else if (rd_en) begin
                case (t)
                    4'd0: begin paleta_wren <= 1'b1; paleta_wr_addr <= f[7:0]; paleta_wr_data <= f[31:8]; end
                    4'd1: begin bg_scroll_x <= f[8:0]; bg_scroll_y <= f[16:9]; end
                    4'd2: bg_color <= f[7:0];
                    4'd3: begin spr_id <= f[4:0]; spr_x <= f[13:5]; spr_y <= f[21:14]; spr_wr_pos <= 1'b1; end
                    4'd4: begin spr_id <= f[4:0]; spr_tile <= f[12:5]; spr_wr_tile <= 1'b1; end
                    4'd5: begin spr_id <= f[4:0]; spr_enable <= f[5]; spr_hflip <= f[6]; spr_vflip <= f[7]; spr_wr_flags <= 1'b1; end
                    4'd6: begin
                        rect_id <= f[1:0]; rect_x0 <= f[10:2]; rect_y0 <= f[18:11];
                        rect_x1 <= f[27:19]; rect_y1 <= f[35:28];
                        rect_color <= f[43:36]; rect_enable <= f[44]; rect_wr <= 1'b1;
                    end
                    4'd7: begin
                        tri_id <= f[1:0];
                        tri_x0 <= f[11:2]; tri_y0 <= f[20:12];
                        tri_x1 <= f[30:21]; tri_y1 <= f[39:31];
                        tri_x2 <= f[49:40]; tri_y2 <= f[58:50];
                        tri_color <= f[66:59]; tri_enable <= f[67]; tri_wr <= 1'b1;
                    end
                    4'd8: commit_pulse <= 1'b1;
                    4'd10: vram_en <= f[0];
                    4'd11: fb_addr <= f[16:0];
                    4'd12: begin
                        // primeiro pixel do par ja nesta fase; o segundo no proximo ciclo
                        fb_wr_en   <= 1'b1;
                        fb_wr_addr <= fb_addr;
                        fb_wr_data <= f[7:0];
                        fb_p1      <= f[15:8];
                        fb_addr    <= fb_addr + 17'd1;
                        fb_phase   <= 1'b1;
                    end
                    4'd9: begin
                        // grava primeiro o banco oculto (~visivel); o visivel no proximo ciclo
                        tm_wr_en   <= 1'b1;
                        tm_wr_addr <= {~bank_read, f[18:8]};
                        tm_wr_data <= f[7:0];
                        tm_addr_hold <= f[18:8];
                        tm_data_hold <= f[7:0];
                        tm_phase   <= 1'b1;
                    end
                    default: ;
                endcase
            end
        end
    end
endmodule
