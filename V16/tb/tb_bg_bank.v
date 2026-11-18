`timescale 1ns/1ps
module ram_tilemap_2port (input clock, input [7:0] data, input [11:0] rdaddress, input [11:0] wraddress, input wren, output reg [7:0] q);
    reg [7:0] mem [0:4095]; integer i;
    initial begin for (i=0;i<4096;i=i+1) mem[i]=0; end
    always @(posedge clock) begin q <= mem[rdaddress]; if (wren) mem[wraddress] <= data; end
endmodule
module tb;
    reg clk=0, reset=1, bank=0; always #20 clk=~clk;
    reg [8:0] lx=0; reg [7:0] ly=0; reg [8:0] sx=0; reg [7:0] sy=0;
    reg tw=0; reg [11:0] ta=0; reg [7:0] td=0;
    wire [13:0] raddr; reg [7:0] rdat = 0; wire [7:0] col;
    background_renderer dut(.clk(clk),.reset(reset),.logic_x(lx),.logic_y(ly),.scroll_x(sx),.scroll_y(sy),
        .bank_read(bank),.tm_wr_en(tw),.tm_wr_addr(ta),.tm_wr_data(td),.rom_addr(raddr),.rom_data_in(rdat),.color_out(col));
    // "ROM de tiles": cor = tile id (para checar qual tile foi lido)
    always @(posedge clk) rdat <= {raddr[13:6]};
    integer errs=0, x, y;
    task read_tile(input integer px, input integer py, output [7:0] id);
        integer k; begin
            lx=px; ly=py; repeat(4) @(posedge clk); #1; id = col;
        end
    endtask
    reg [7:0] v0, v1, v2;
    initial begin
        #50 reset=0;
        // tilemap inicial: MIF nao carregado no tb; escrevemos o tile (0,0) nos dois bancos
        @(negedge clk); tw=1; ta={1'b0,11'd0}; td=8'd7; @(negedge clk); tw=0;
        @(negedge clk); tw=1; ta={1'b1,11'd0}; td=8'd7; @(negedge clk); tw=0;
        // escreve tile 9 so no banco oculto (bank=0 visivel -> oculto e o 1). Endereco 1 (tile x=1,y=0)
        @(negedge clk); tw=1; ta={1'b1,11'd1}; td=8'd9; @(negedge clk); tw=0;
        bank=0; read_tile(0,0,v0);
        bank=1; read_tile(0,0,v1);
        read_tile(8,0,v2);
        $display("banco0 px(0,0)=tile %0d (esp 7)  banco1 px(0,0)=tile %0d (esp 7)", v0, v1);
        if (v0!==7 || v1!==7) begin errs=errs+1; $display("FALHA: tile 7 nao aparece nos dois bancos"); end
        // tile 9 foi escrito no banco 1 (oculto para bank=0). Visivel bank=0 nao pode mudar ate troca:
        bank=0; read_tile(8,0,v0);
        if (v0!==0) begin errs=errs+1; $display("FALHA: banco 0 viu escrita do banco 1 sem troca"); end
        else $display("ok: escrita no banco oculto nao muda o visivel");
        bank=1; read_tile(8,0,v1);
        if (v1!==9) begin errs=errs+1; $display("FALHA: apos troca tile 9 nao aparece, veio %0d", v1); end
        else $display("ok: apos troca o tile 9 aparece");
        $display("%s (%0d falhas)", errs==0?"TODOS OK":"COM FALHAS", errs);
        $finish;
    end
endmodule
