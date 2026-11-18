// =============================================================================
// motor_sprite.v  (corrigido: B2 prioridade por pixel; B3 X negativo)
//
// B3 - X: o campo spr_x tem 9 bits. Valores 448..511 sao lidos como negativos
//      (-64..-1), para que sprites possam sair pela borda esquerda. Valores
//      320..447 ficam fora da tela (usado para spawn a direita).
// B2 - Prioridade: os dois primeiros sprites (menor indice) cujo bounding box
//      contem o pixel sao lidos na ROM (porta A e porta B). Vence o primeiro
//      cujo texel nao e zero; texel zero = transparente, deixa ver o proximo.
//      Limitacao: com 3+ sprites transparentes sobrepostos, o 3o nao aparece.
// Latencia identica a versao anterior (1 ciclo de ROM + 1 registro).
// =============================================================================
module motor_sprite (
    input  wire        clk,
    input  wire        reset,

    input  wire [8:0]  logical_x,
    input  wire [7:0]  logical_y,

    input  wire [4:0]  spr_id,
    input  wire [8:0]  spr_x,
    input  wire [7:0]  spr_y,
    input  wire [7:0]  spr_tile,
    input  wire        spr_enable,
    input  wire        spr_hflip,
    input  wire        spr_vflip,

    input  wire        spr_wr_pos,
    input  wire        spr_wr_tile,
    input  wire        spr_wr_flags,

    input  wire        bank_read,

    // ROM de padroes: porta B = candidato 1, porta A = candidato 2
    output wire [13:0] rom_addr,
    input  wire [7:0]  rom_data_in,
    output wire [13:0] rom_addr2,
    input  wire [7:0]  rom_data_in2,

    output reg  [7:0]  sprite_color_idx,
    output reg         sprite_active
);

    // =========================================================================
    // 1. OAM (64 posicoes = banco A 0..31 + banco B 32..63)
    // =========================================================================
    reg [8:0] oam_x      [0:63];
    reg [7:0] oam_y      [0:63];
    reg [7:0] oam_tile   [0:63];
    reg       oam_enable [0:63];
    reg       oam_hflip  [0:63];
    reg       oam_vflip  [0:63];

    integer i;
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            for (i = 0; i < 64; i = i + 1) begin
                oam_x[i] <= 9'd0; oam_y[i] <= 8'd0; oam_tile[i] <= 8'd0;
                oam_enable[i] <= 1'b0; oam_hflip[i] <= 1'b0; oam_vflip[i] <= 1'b0;
            end
            oam_tile[0] <= 8'd32; oam_enable[0] <= 1'b1;
            oam_tile[32] <= 8'd32; oam_enable[32] <= 1'b1;
        end else begin
            if (spr_wr_pos) begin
                oam_x[{~bank_read, spr_id}] <= spr_x;
                oam_y[{~bank_read, spr_id}] <= spr_y;
            end
            if (spr_wr_tile)
                oam_tile[{~bank_read, spr_id}] <= spr_tile;
            if (spr_wr_flags) begin
                oam_enable[{~bank_read, spr_id}] <= spr_enable;
                oam_hflip[{~bank_read, spr_id}]  <= spr_hflip;
                oam_vflip[{~bank_read, spr_id}]  <= spr_vflip;
            end
        end
    end

    // =========================================================================
    // 2. Conversao de X com sinal (B3)
    // =========================================================================
    function integer x_signed;
        input [8:0] raw;
        integer r;
        begin
            r = raw;
            x_signed = (r >= 448) ? (r - 512) : r;
        end
    endfunction

    // Endereco de textura para um pixel dentro de um sprite 16x16
    function [13:0] tex_addr;
        input integer lx, ly, xs, ys;
        input [7:0]   base;
        input         hf, vf;
        input         is_hud8;
        reg [3:0] dx, dy, edx, edy;
        reg [7:0] t;
        begin
            dx  = lx - xs;          // 4 bits = (lx - xs) mod 16 (dentro da caixa)
            dy  = ly - ys;
            edx = hf ? (4'd15 - dx) : dx;
            edy = vf ? (4'd15 - dy) : dy;
            t   = is_hud8 ? base : base + (edy[3] ? 8'd2 : 8'd0) + (edx[3] ? 8'd1 : 8'd0);
            tex_addr = {t, edy[2:0], edx[2:0]};
        end
    endfunction

    // =========================================================================
    // 3. Deteccao de candidatos (dois menores indices com bounding box)
    // =========================================================================
    integer lx, ly;
    integer j;
    integer xs, ys, ye;
    reg        c1_ok, c2_ok;
    reg [4:0]  c1, c2;
    integer    x1, y1, x2, y2;
    reg [7:0]  t1, t2;
    reg        h1, v1, h2, v2;
    reg [13:0] a1, a2;

    always @(*) begin
        lx = {1'b0, logical_x};
        ly = {1'b0, logical_y};
        c1_ok = 1'b0; c2_ok = 1'b0; c1 = 5'd0; c2 = 5'd0;
        for (j = 0; j < 32; j = j + 1) begin
            xs = x_signed(oam_x[{bank_read, j[4:0]}]);
            ys = oam_y[{bank_read, j[4:0]}];
            ye = (ys + 16) & 255;                 // compara em 8 bits, como no RTL original
            if (oam_enable[{bank_read, j[4:0]}] &&
                lx >= xs && lx < xs + (((j >= 25 && j <= 30) || ((oam_tile[{bank_read, 5'd31}] == 8'd251 || oam_tile[{bank_read, 5'd31}] == 8'd252) && j <= 24)) ? 8 : 16) &&
                ly >= ys && ly < (((j >= 25 && j <= 30) || ((oam_tile[{bank_read, 5'd31}] == 8'd251 || oam_tile[{bank_read, 5'd31}] == 8'd252) && j <= 24)) ? ((ys + 8) & 255) : ye)) begin
                if (!c1_ok) begin c1_ok = 1'b1; c1 = j[4:0]; end
                else if (!c2_ok) begin c2_ok = 1'b1; c2 = j[4:0]; end
            end
        end
        x1 = x_signed(oam_x[{bank_read, c1}]); y1 = oam_y[{bank_read, c1}];
        t1 = oam_tile[{bank_read, c1}];
        h1 = oam_hflip[{bank_read, c1}];  v1 = oam_vflip[{bank_read, c1}];
        x2 = x_signed(oam_x[{bank_read, c2}]); y2 = oam_y[{bank_read, c2}];
        t2 = oam_tile[{bank_read, c2}];
        h2 = oam_hflip[{bank_read, c2}];  v2 = oam_vflip[{bank_read, c2}];
        a1 = tex_addr(lx, ly, x1, y1, t1, h1, v1, ((c1 >= 25 && c1 <= 30) || ((oam_tile[{bank_read, 5'd31}] == 8'd251 || oam_tile[{bank_read, 5'd31}] == 8'd252) && c1 <= 24)));
        a2 = tex_addr(lx, ly, x2, y2, t2, h2, v2, ((c2 >= 25 && c2 <= 30) || ((oam_tile[{bank_read, 5'd31}] == 8'd251 || oam_tile[{bank_read, 5'd31}] == 8'd252) && c2 <= 24)));
    end

    assign rom_addr  = a1;
    assign rom_addr2 = a2;


    // Fonte 3x5 independente da ROM de sprites (sem consumir slots extras).
    function [14:0] glyph;
        input [4:0] ch;
        begin
            case (ch)
            5'd0: glyph = 15'b111101101101111;
            5'd1: glyph = 15'b010110010010111;
            5'd2: glyph = 15'b111001111100111;
            5'd3: glyph = 15'b111001111001111;
            5'd4: glyph = 15'b101101111001001;
            5'd5: glyph = 15'b111100111001111;
            5'd6: glyph = 15'b111100111101111;
            5'd7: glyph = 15'b111001001001001;
            5'd8: glyph = 15'b111101111101111;
            5'd9: glyph = 15'b111101111001111;
            5'd10: glyph = 15'b111100111001111;
            5'd11: glyph = 15'b111100100100111;
            5'd12: glyph = 15'b111101101101111;
            5'd13: glyph = 15'b110101110101101;
            5'd14: glyph = 15'b111100110100111;
            5'd15: glyph = 15'b010101111101101;
            5'd16: glyph = 15'b101111111111101;
            5'd17: glyph = 15'b101101110101101;
            default: glyph = 15'b0;
            endcase
        end
    endfunction
    function font_pixel;
        input [4:0] ch;
        input integer fx, fy;
        reg [14:0] bits;
        begin
            bits = glyph(ch);
            font_pixel = (fx >= 0 && fx < 3 && fy >= 0 && fy < 5)
                ? bits[14 - (fy*3 + fx)] : 1'b0;
        end
    endfunction
    integer text_ch, text_dx, text_dy, text_digit, text_score, text_base;
    reg text_hit, text_hit_d;
    reg [4:0] text_code;
    always @(*) begin
        text_hit = 1'b0;
        text_ch = 0; text_dx = 0; text_dy = 0;
        text_digit = 0; text_score = 0; text_code = 0;
        if (oam_tile[{bank_read, 5'd31}] == 8'd250 &&
            logical_y >= 5 && logical_y < 10) begin
            // SCORE: x=116..140; valor x=158..176 (ate quatro digitos)
            if (logical_x >= 116 && logical_x < 141) begin
                text_ch = (logical_x - 116) / 5;
                text_dx = (logical_x - 116) % 5;
                case (text_ch)
                    0: text_code=5'd10; // S
                    1: text_code=5'd11; // C
                    2: text_code=5'd12; // O
                    3: text_code=5'd13; // R
                    4: text_code=5'd14; // E
                    default: text_code=0;
                endcase
                text_hit = font_pixel(text_code, text_dx, logical_y - 5);
            end
            if (logical_x >= 158 && logical_x < 178) begin
                text_ch = (logical_x - 158) / 5;
                text_dx = (logical_x - 158) % 5;
                text_score = {oam_y[{bank_read, 5'd31}], oam_x[{bank_read, 5'd31}]};
                if (text_score > 9999) text_score = 9999;
                case (text_ch)
                    0: text_digit = (text_score / 1000) % 10;
                    1: text_digit = (text_score / 100) % 10;
                    2: text_digit = (text_score / 10) % 10;
                    default: text_digit = text_score % 10;
                endcase
                // sem zeros a esquerda
                if ((text_ch == 0 && text_score < 1000) ||
                    (text_ch == 1 && text_score < 100) ||
                    (text_ch == 2 && text_score < 10)) text_hit=1'b0;
                else text_hit=font_pixel(text_digit[4:0], text_dx, logical_y - 5);
            end
        end
        if (oam_tile[{bank_read, 5'd31}] == 8'd251 &&
            logical_y >= 43 && logical_y < 48 &&
            logical_x >= 151 && logical_x < 171) begin
            text_ch = (logical_x - 151) / 5;
            text_dx = (logical_x - 151) % 5;
            case (text_ch)
                0: text_code=5'd13; // R
                1: text_code=5'd15; // A
                2: text_code=5'd16; // N
                3: text_code=5'd17; // K
                default: text_code=0;
            endcase
            text_hit=font_pixel(text_code,text_dx,logical_y-43);
        end
    end

    // =========================================================================
    // 4. Pipeline: flags alinhadas com a leitura da ROM
    // =========================================================================
    reg hit1_d, hit2_d;
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            hit1_d <= 1'b0; hit2_d <= 1'b0; text_hit_d <= 1'b0;
            sprite_active <= 1'b0; sprite_color_idx <= 8'd0;
        end else begin
            text_hit_d <= text_hit;
            hit1_d <= c1_ok;
            hit2_d <= c2_ok;
            if (text_hit_d) begin
                sprite_active <= 1'b1; sprite_color_idx <= 8'd207;
            end else if (hit1_d && rom_data_in != 8'd0) begin
                sprite_active <= 1'b1; sprite_color_idx <= rom_data_in;
            end else if (hit2_d && rom_data_in2 != 8'd0) begin
                sprite_active <= 1'b1; sprite_color_idx <= rom_data_in2;
            end else begin
                sprite_active <= 1'b0; sprite_color_idx <= 8'd0;
            end
        end
    end
endmodule
