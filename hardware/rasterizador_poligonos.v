// =============================================================================
// rasterizador_poligonos.v (R3) OAM de retangulos e triangulos com 2 bancos.
// Escrita vai para o banco oculto (~bank_read); leitura do banco visivel.
// Prioridade: triangulo > retangulo; menor id primeiro. Latencia: 1 ciclo.
// =============================================================================
module rasterizador_poligonos #(
    parameter NUM_RECT = 4,
    parameter NUM_TRI  = 4
) (
    input  wire        clk,
    input  wire        reset,
    input  wire        bank_read,
    input  wire [8:0]  logical_x,
    input  wire [7:0]  logical_y,
    input  wire [1:0]  rect_id,
    input  wire [8:0]  rect_x0,
    input  wire [7:0]  rect_y0,
    input  wire [8:0]  rect_x1,
    input  wire [7:0]  rect_y1,
    input  wire [7:0]  rect_color,
    input  wire        rect_enable,
    input  wire        rect_wr,
    input  wire [1:0]  tri_id,
    input  wire signed [9:0] tri_x0,
    input  wire signed [8:0] tri_y0,
    input  wire signed [9:0] tri_x1,
    input  wire signed [8:0] tri_y1,
    input  wire signed [9:0] tri_x2,
    input  wire signed [8:0] tri_y2,
    input  wire [7:0]  tri_color,
    input  wire        tri_enable,
    input  wire        tri_wr,
    output reg  [7:0]  poly_color_index,
    output reg         poly_active
);
    reg [8:0] r_x0 [0:7]; reg [7:0] r_y0 [0:7]; reg [8:0] r_x1 [0:7]; reg [7:0] r_y1 [0:7];
    reg [7:0] r_color [0:7]; reg r_enable [0:7];
    reg signed [9:0] t_x0 [0:7]; reg signed [8:0] t_y0 [0:7];
    reg signed [9:0] t_x1 [0:7]; reg signed [8:0] t_y1 [0:7];
    reg signed [9:0] t_x2 [0:7]; reg signed [8:0] t_y2 [0:7];
    reg [7:0] t_color [0:7]; reg t_enable [0:7];
    wire wbank = ~bank_read;
    integer i;
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            for (i = 0; i < 8; i = i + 1) begin
                r_x0[i] <= 0; r_y0[i] <= 0; r_x1[i] <= 0; r_y1[i] <= 0; r_color[i] <= 0; r_enable[i] <= 0;
                t_x0[i] <= 0; t_y0[i] <= 0; t_x1[i] <= 0; t_y1[i] <= 0; t_x2[i] <= 0; t_y2[i] <= 0;
                t_color[i] <= 0; t_enable[i] <= 0;
            end
        end else begin
            if (rect_wr) begin
                r_x0[{wbank,rect_id}] <= rect_x0; r_y0[{wbank,rect_id}] <= rect_y0;
                r_x1[{wbank,rect_id}] <= rect_x1; r_y1[{wbank,rect_id}] <= rect_y1;
                r_color[{wbank,rect_id}] <= rect_color; r_enable[{wbank,rect_id}] <= rect_enable;
            end
            if (tri_wr) begin
                t_x0[{wbank,tri_id}] <= tri_x0; t_y0[{wbank,tri_id}] <= tri_y0;
                t_x1[{wbank,tri_id}] <= tri_x1; t_y1[{wbank,tri_id}] <= tri_y1;
                t_x2[{wbank,tri_id}] <= tri_x2; t_y2[{wbank,tri_id}] <= tri_y2;
                t_color[{wbank,tri_id}] <= tri_color; t_enable[{wbank,tri_id}] <= tri_enable;
            end
        end
    end
    wire signed [10:0] px = {2'b0, logical_x};
    wire signed [9:0]  py = {2'b0, logical_y};
    // 4 triangulos e 4 retangulos do banco visivel
    reg        hit_tri, hit_rect;
    reg [7:0]  hit_tri_color, hit_rect_color;
    integer k;
    reg signed [20:0] e01, e12, e20;
    reg signed [10:0] dx01, dx12, dx20; reg signed [9:0] dy01, dy12, dy20;
    reg inside;
    always @(*) begin
        hit_tri = 0; hit_tri_color = 0; hit_rect = 0; hit_rect_color = 0;
        // triangulos: menor id primeiro (laco de cima para baixo, o ultimo a escrever vence)
        for (k = NUM_TRI-1; k >= 0; k = k - 1) begin
            dx01 = t_x1[{bank_read,k[1:0]}] - t_x0[{bank_read,k[1:0]}];
            dy01 = t_y1[{bank_read,k[1:0]}] - t_y0[{bank_read,k[1:0]}];
            dx12 = t_x2[{bank_read,k[1:0]}] - t_x1[{bank_read,k[1:0]}];
            dy12 = t_y2[{bank_read,k[1:0]}] - t_y1[{bank_read,k[1:0]}];
            dx20 = t_x0[{bank_read,k[1:0]}] - t_x2[{bank_read,k[1:0]}];
            dy20 = t_y0[{bank_read,k[1:0]}] - t_y2[{bank_read,k[1:0]}];
            e01 = (px - t_x0[{bank_read,k[1:0]}]) * dy01 - (py - t_y0[{bank_read,k[1:0]}]) * dx01;
            e12 = (px - t_x1[{bank_read,k[1:0]}]) * dy12 - (py - t_y1[{bank_read,k[1:0]}]) * dx12;
            e20 = (px - t_x2[{bank_read,k[1:0]}]) * dy20 - (py - t_y2[{bank_read,k[1:0]}]) * dx20;
            inside = t_enable[{bank_read,k[1:0]}] && (
                ((e01 >= 0) && (e12 >= 0) && (e20 >= 0)) || ((e01 <= 0) && (e12 <= 0) && (e20 <= 0)));
            if (inside && t_color[{bank_read,k[1:0]}] != 0) begin
                hit_tri = 1; hit_tri_color = t_color[{bank_read,k[1:0]}];
            end
        end
        for (k = NUM_RECT-1; k >= 0; k = k - 1) begin
            if (r_enable[{bank_read,k[1:0]}] && r_color[{bank_read,k[1:0]}] != 0 &&
                logical_x >= r_x0[{bank_read,k[1:0]}] && logical_x <= r_x1[{bank_read,k[1:0]}] &&
                logical_y >= r_y0[{bank_read,k[1:0]}] && logical_y <= r_y1[{bank_read,k[1:0]}]) begin
                hit_rect = 1; hit_rect_color = r_color[{bank_read,k[1:0]}];
            end
        end
    end
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            poly_color_index <= 0; poly_active <= 0;
        end else if (hit_tri) begin
            poly_color_index <= hit_tri_color; poly_active <= 1;
        end else if (hit_rect) begin
            poly_color_index <= hit_rect_color; poly_active <= 1;
        end else begin
            poly_color_index <= 0; poly_active <= 0;
        end
    end
endmodule
