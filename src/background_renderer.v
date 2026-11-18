// =============================================================================
// background_renderer.v (R5) Tilemap 40x30 com dois bancos (bit 11 do endereco)
// Leitura do banco visivel (bank_read). Escrita de tile (tm_wr_*) no banco que
// o chamador escolher. Latencia do pixel: 3 ciclos (referencia do compositor).
// =============================================================================
module background_renderer (
    input  wire        clk,
    input  wire        reset,
    input  wire [8:0]  logic_x,
    input  wire [7:0]  logic_y,
    input  wire [8:0]  scroll_x,
    input  wire [7:0]  scroll_y,
    input  wire        bank_read,
    input  wire        tm_wr_en,
    input  wire [11:0] tm_wr_addr,
    input  wire [7:0]  tm_wr_data,
    output wire [13:0] rom_addr,
    input  wire [7:0]  rom_data_in,
    output reg  [7:0]  color_out
);
    wire [9:0] soma_x = logic_x + scroll_x;
    wire [8:0] scrolled_x = (soma_x >= 320) ? (soma_x - 320) : soma_x[8:0];
    wire [8:0] soma_y = logic_y + scroll_y;
    wire [7:0] scrolled_y = (soma_y >= 240) ? (soma_y - 240) : soma_y[7:0];

    wire [5:0] tile_x      = scrolled_x[8:3];
    wire [4:0] tile_y      = scrolled_y[7:3];
    wire [2:0] row_in_tile = scrolled_y[2:0];
    wire [2:0] col_in_tile = scrolled_x[2:0];
    wire [10:0] tilemap_addr = {1'b0, tile_y, 5'b0} + {3'b0, tile_y, 3'b0} + {5'b0, tile_x};

    wire [7:0] tile_id_bruto;
    reg  [2:0] row_d1, col_d1;
    assign rom_addr = {tile_id_bruto, row_d1, col_d1};

    // banco visivel (bit 11) + endereco de 11 bits; escrita no banco indicado por tm_wr_addr
    ram_tilemap_2port tilemap_inst (
        .clock     (clk),
        .data      (tm_wr_data),
        .wraddress (tm_wr_addr),
        .wren      (tm_wr_en),
        .rdaddress ({bank_read, tilemap_addr}),
        .q         (tile_id_bruto)
    );

    always @(posedge clk) begin
        row_d1 <= row_in_tile;
        col_d1 <= col_in_tile;
    end

    always @(posedge clk) begin
        if (reset) color_out <= 8'd0;
        else       color_out <= rom_data_in;
    end
endmodule
