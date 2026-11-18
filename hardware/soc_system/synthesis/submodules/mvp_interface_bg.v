// =============================================================================
// mvp_interface_bg.v  (R1 + R4 + R5)
// Decodificador da ISA. Mantem as saidas antigas (compatibilidade com gpu_top)
// e adiciona um canal de comandos com handshake para o dominio de 25 MHz:
//   cmd_valid   : pulso de 1 ciclo quando o comando tem efeito nos motores
//   cmd_payload : [71:68] tipo, [67:0] campos (ver tabela abaixo)
//   cmd_ready   : entrada; o decodificador espera antes de executar um
//                 comando que gera payload, para nao perder dado.
// Tipos: 0 paleta(addr[7:0], data[31:8]) | 1 bg scroll(x[8:0], y[16:9])
//        2 bg cor(c[7:0]) | 3 sprite pos(id[4:0], x[13:5], y[21:14])
//        4 sprite tile(id[4:0], tile[12:5]) | 5 sprite flags(id[4:0], en[5], h[6], v[7])
//        6 retangulo(id[1:0], x0[10:2], y0[18:11], x1[27:19], y1[35:28], cor[43:36], en[44])
//        7 triangulo(id[1:0], x0[11:2], y0[20:12], x1[30:21], y1[39:31], x2[49:40], y2[58:50], cor[66:59], en[67])
//        8 commit de quadro (sem campos)
//        9 escrita de tile(tile[7:0], addr[18:8])  -> grava no banco oculto do tilemap
// =============================================================================
module mvp_interface_bg (
    input  wire        clk,
    input  wire        reset,
    input  wire        fim_de_quadro,

    input  wire [31:0] fifo_q,
    input  wire        fifo_empty,
    output reg         fifo_rdreq,

    output reg  [8:0]  bg_scroll_x,
    output reg  [7:0]  bg_scroll_y,
    output reg  [7:0]  bg_color,

    output reg [4:0]  spr_id,
    output reg [8:0]  spr_x,
    output reg [7:0]  spr_y,
    output reg [7:0]  spr_tile,
    output reg        spr_enable,
    output reg        spr_hflip,
    output reg        spr_vflip,
    output reg        spr_wr_pos,
    output reg        spr_wr_tile,
    output reg        spr_wr_flags,

    output reg [1:0]        rect_id,
    output reg [8:0]        rect_x0,
    output reg [7:0]        rect_y0,
    output reg [8:0]        rect_x1,
    output reg [7:0]        rect_y1,
    output reg [7:0]        rect_color,
    output reg              rect_enable,
    output reg              rect_wr,

    output reg [1:0]        tri_id,
    output reg signed [9:0] tri_x0,
    output reg signed [8:0] tri_y0,
    output reg signed [9:0] tri_x1,
    output reg signed [8:0] tri_y1,
    output reg signed [9:0] tri_x2,
    output reg signed [8:0] tri_y2,
    output reg [7:0]        tri_color,
    output reg              tri_enable,
    output reg              tri_wr,

    output reg paleta_wren,
    output reg [7:0] paleta_wr_addr,
    output reg [23:0] paleta_wr_data,

    // canal de comandos com handshake (R1)
    output reg         cmd_valid,
    output reg [71:0]  cmd_payload,
    input  wire        cmd_ready
);

    localparam IDLE      = 3'd0;
    localparam WAIT_FIFO = 3'd1;
    localparam READ_FIFO = 3'd2;
    localparam EXECUTE   = 3'd3;
    localparam HOLD      = 3'd4;

    reg [3:0]  state;
    reg [31:0] command_reg;

    reg [8:0]        rect_x0_s, rect_x1_s;
    reg [7:0]        rect_y0_s, rect_y1_s;
    reg signed [9:0] tri_x0_s, tri_x1_s, tri_x2_s;
    reg signed [8:0] tri_y0_s, tri_y1_s, tri_y2_s;
    reg [7:0] paleta_addr_s;
    reg [7:0] paleta_red_s;

    wire [3:0]  cmd_engine = command_reg[30:27];
    wire [3:0]  cmd_reg    = command_reg[26:23];
    wire [22:0] cmd_value  = command_reg[22:0];

    wire [8:0] scroll_x_in = cmd_value[8:0];
    wire [7:0] scroll_y_in = cmd_value[16:9];
    wire [8:0] scroll_x_ok = (scroll_x_in >= 9'd320) ? (scroll_x_in - 9'd320) : scroll_x_in;
    wire [7:0] scroll_y_ok = (scroll_y_in >= 8'd240) ? (scroll_y_in - 8'd240) : scroll_y_in;

    // ---- payload do canal de comandos (combinacional a partir do comando atual) ----
    reg [71:0] payload_now;
    reg        push_now;
    always @(*) begin
        payload_now = 72'd0;
        push_now    = 1'b0;
        case (cmd_engine)
            4'h1: begin
                if (cmd_reg == 4'h0) begin
                    payload_now[71:68] = 4'd1; payload_now[8:0] = scroll_x_ok; payload_now[16:9] = scroll_y_ok; push_now = 1'b1;
                end else if (cmd_reg == 4'h1) begin
                    payload_now[71:68] = 4'd2; payload_now[7:0] = cmd_value[7:0]; push_now = 1'b1;
                end
            end
            4'h2: begin
                if (cmd_reg == 4'h1) begin
                    payload_now[71:68] = 4'd3; payload_now[4:0] = spr_id;
                    payload_now[13:5] = cmd_value[8:0]; payload_now[21:14] = cmd_value[16:9]; push_now = 1'b1;
                end else if (cmd_reg == 4'h2) begin
                    payload_now[71:68] = 4'd4; payload_now[4:0] = spr_id; payload_now[12:5] = cmd_value[7:0]; push_now = 1'b1;
                end else if (cmd_reg == 4'h3) begin
                    payload_now[71:68] = 4'd5; payload_now[4:0] = spr_id;
                    payload_now[5] = cmd_value[0]; payload_now[6] = cmd_value[1]; payload_now[7] = cmd_value[2]; push_now = 1'b1;
                end
            end
            4'h3: if (cmd_reg == 4'h3) begin
                payload_now[71:68] = 4'd6; payload_now[1:0] = rect_id;
                payload_now[10:2] = rect_x0_s; payload_now[18:11] = rect_y0_s;
                payload_now[27:19] = rect_x1_s; payload_now[35:28] = rect_y1_s;
                payload_now[43:36] = cmd_value[7:0]; payload_now[44] = cmd_value[8]; push_now = 1'b1;
            end
            4'h4: if (cmd_reg == 4'h4) begin
                payload_now[71:68] = 4'd7; payload_now[1:0] = tri_id;
                payload_now[11:2] = tri_x0_s; payload_now[20:12] = tri_y0_s;
                payload_now[30:21] = tri_x1_s; payload_now[39:31] = tri_y1_s;
                payload_now[49:40] = tri_x2_s; payload_now[58:50] = tri_y2_s;
                payload_now[66:59] = cmd_value[7:0]; payload_now[67] = cmd_value[8]; push_now = 1'b1;
            end
            4'h5: if (cmd_reg == 4'h1) begin
                payload_now[71:68] = 4'd0; payload_now[7:0] = paleta_addr_s;
                payload_now[31:8] = {paleta_red_s, cmd_value[15:8], cmd_value[7:0]}; push_now = 1'b1;
            end
            4'h6: begin
                if (cmd_reg == 4'h0) begin
                    payload_now[71:68] = 4'd9; payload_now[7:0] = cmd_value[7:0]; payload_now[18:8] = cmd_value[18:8]; push_now = 1'b1;
                end else if (cmd_reg == 4'h1) begin
                    payload_now[71:68] = 4'd8; push_now = 1'b1;
                end
            end
            4'h7: if (cmd_reg == 4'h0) begin
                payload_now[71:68] = 4'd10; payload_now[0] = cmd_value[0]; push_now = 1'b1;
            end
            4'h8: begin
                if (cmd_reg == 4'h0) begin
                    payload_now[71:68] = 4'd11; payload_now[16:0] = cmd_value[16:0]; push_now = 1'b1;
                end else if (cmd_reg == 4'h1) begin
                    payload_now[71:68] = 4'd12; payload_now[15:0] = cmd_value[15:0]; push_now = 1'b1;
                end
            end
            default: ;
        endcase
    end

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state <= IDLE;
            fifo_rdreq  <= 1'b0;
            rect_enable <= 1'b0; tri_enable <= 1'b0;
            rect_wr <= 1'b0;     tri_wr <= 1'b0;
            rect_id <= 2'd0;     tri_id <= 2'd0;
            spr_wr_pos <= 1'b0; spr_wr_tile <= 1'b0; spr_wr_flags <= 1'b0;
            paleta_wren <= 1'b0;
            cmd_valid <= 1'b0; cmd_payload <= 72'd0;
        end else begin
            fifo_rdreq   <= 1'b0;
            rect_wr      <= 1'b0;
            tri_wr       <= 1'b0;
            spr_wr_pos   <= 1'b0;
            spr_wr_tile  <= 1'b0;
            spr_wr_flags <= 1'b0;
            paleta_wren  <= 1'b0;
            cmd_valid    <= 1'b0;
            case (state)
               IDLE: begin
                    if (!fifo_empty) begin
                        fifo_rdreq <= 1'b1;
                        state <= WAIT_FIFO;
                    end
                end
                WAIT_FIFO: state <= READ_FIFO;
                READ_FIFO: begin
                    command_reg <= fifo_q;
                    state <= EXECUTE;
                end
                EXECUTE: begin
                    // handshake: so executa comandos que geram payload quando o canal aceita
                    if (push_now && !cmd_ready) begin
                        // espera (estado mantido)
                    end else begin
                        case (cmd_engine)
                            4'h1: begin
                                case (cmd_reg)
                                    4'h0: begin bg_scroll_x <= scroll_x_ok; bg_scroll_y <= scroll_y_ok; end
                                    4'h1: bg_color <= cmd_value[7:0];
                                endcase
                            end
                            4'h2: begin
                                case (cmd_reg)
                                    4'h0: spr_id <= cmd_value[4:0];
                                    4'h1: begin spr_x <= cmd_value[8:0]; spr_y <= cmd_value[16:9]; spr_wr_pos <= 1'b1; end
                                    4'h2: begin spr_tile <= cmd_value[7:0]; spr_wr_tile <= 1'b1; end
                                    4'h3: begin spr_enable <= cmd_value[0]; spr_hflip <= cmd_value[1]; spr_vflip <= cmd_value[2]; spr_wr_flags <= 1'b1; end
                                endcase
                            end
                            4'h3: begin
                                case (cmd_reg)
                                    4'h0: rect_id <= cmd_value[1:0];
                                    4'h1: begin rect_x0_s <= cmd_value[8:0]; rect_y0_s <= cmd_value[16:9]; end
                                    4'h2: begin rect_x1_s <= cmd_value[8:0]; rect_y1_s <= cmd_value[16:9]; end
                                    4'h3: begin
                                        rect_color <= cmd_value[7:0]; rect_enable <= cmd_value[8];
                                        rect_x0 <= rect_x0_s; rect_y0 <= rect_y0_s;
                                        rect_x1 <= rect_x1_s; rect_y1 <= rect_y1_s;
                                        rect_wr <= 1'b1;
                                    end
                                endcase
                            end
                            4'h4: begin
                                case (cmd_reg)
                                    4'h0: tri_id <= cmd_value[1:0];
                                    4'h1: begin tri_x0_s <= cmd_value[9:0]; tri_y0_s <= cmd_value[18:10]; end
                                    4'h2: begin tri_x1_s <= cmd_value[9:0]; tri_y1_s <= cmd_value[18:10]; end
                                    4'h3: begin tri_x2_s <= cmd_value[9:0]; tri_y2_s <= cmd_value[18:10]; end
                                    4'h4: begin
                                        tri_color <= cmd_value[7:0]; tri_enable <= cmd_value[8];
                                        tri_x0 <= tri_x0_s; tri_y0 <= tri_y0_s;
                                        tri_x1 <= tri_x1_s; tri_y1 <= tri_y1_s;
                                        tri_x2 <= tri_x2_s; tri_y2 <= tri_y2_s;
                                        tri_wr <= 1'b1;
                                    end
                                endcase
                            end
                            4'h5: begin
                                case (cmd_reg)
                                    4'h0: begin paleta_addr_s <= cmd_value[15:8]; paleta_red_s <= cmd_value[7:0]; end
                                    4'h1: begin
                                        paleta_wr_addr <= paleta_addr_s;
                                        paleta_wr_data <= {paleta_red_s, cmd_value[15:8], cmd_value[7:0]};
                                        paleta_wren <= 1'b1;
                                    end
                                endcase
                            end
                            default: ;   // engine 6 (tile/commit) so gera payload
                        endcase
                        cmd_valid   <= push_now;
                        cmd_payload <= payload_now;
                        state <= HOLD;
                    end
                end
                HOLD: state <= IDLE;
                default: state <= IDLE;
            endcase
        end
    end
endmodule
