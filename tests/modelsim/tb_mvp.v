`timescale 1ns/1ps
module tb;
    reg clk = 0, reset = 1; always #10 clk = ~clk;
    reg [31:0] mem [0:63]; integer nmem = 0, rd = 0;
    wire empty = (rd >= nmem);
    reg [31:0] qr = 0;
    wire [31:0] q = qr;
    wire rdreq;
    always @(posedge clk) if (rdreq && !empty) begin qr <= mem[rd]; rd <= rd + 1; end
    wire [8:0] bsx; wire [7:0] bsy, bc;
    wire [4:0] sid; wire [8:0] sx; wire [7:0] sy, st; wire se, sh, sv, swp, swt, swf;
    wire [1:0] rid; wire [8:0] rx0, rx1; wire [7:0] ry0, ry1, rcol; wire ren, rwr;
    wire [1:0] tid; wire signed [9:0] tx0, tx1, tx2; wire signed [8:0] ty0, ty1, ty2; wire [7:0] tcol; wire ten, twr;
    wire pw; wire [7:0] pa; wire [23:0] pd;
    wire cv; wire [71:0] cp; reg cready = 1;
    mvp_interface_bg dut (
        .clk(clk), .reset(reset), .fim_de_quadro(1'b0),
        .fifo_q(q), .fifo_empty(empty), .fifo_rdreq(rdreq),
        .bg_scroll_x(bsx), .bg_scroll_y(bsy), .bg_color(bc),
        .spr_id(sid), .spr_x(sx), .spr_y(sy), .spr_tile(st), .spr_enable(se), .spr_hflip(sh), .spr_vflip(sv),
        .spr_wr_pos(swp), .spr_wr_tile(swt), .spr_wr_flags(swf),
        .rect_id(rid), .rect_x0(rx0), .rect_y0(ry0), .rect_x1(rx1), .rect_y1(ry1), .rect_color(rcol), .rect_enable(ren), .rect_wr(rwr),
        .tri_id(tid), .tri_x0(tx0), .tri_y0(ty0), .tri_x1(tx1), .tri_y1(ty1), .tri_x2(tx2), .tri_y2(ty2), .tri_color(tcol), .tri_enable(ten), .tri_wr(twr),
        .paleta_wren(pw), .paleta_wr_addr(pa), .paleta_wr_data(pd),
        .cmd_valid(cv), .cmd_payload(cp), .cmd_ready(cready));
    // comandos: bg scroll, bg cor, sprite (id 5 pos 100,184 tile 32 flags on), rect, tri, commit, tile write, nao-push (sprite id)
    function [31:0] W; input [3:0] e, r; input [22:0] v; begin W = {1'b0, e, r, v}; end endfunction
    integer i, np = 0, errs = 0, stall_seen = 0;
    reg [71:0] got [0:15];
    always @(posedge clk) if (cv && !reset) begin got[np] <= cp; np <= np + 1; end
    initial begin
        mem[0] = W(4'h1,4'h0, 23'd330 | (23'd200 << 9));      // scroll x 330->10, y 200
        mem[1] = W(4'h1,4'h1, 23'd0 | 23'h55);                 // bg cor 0x55
        mem[2] = W(4'h2,4'h0, 23'd5);                          // sprite id 5 (sem payload)
        mem[3] = W(4'h2,4'h1, 23'd100 | (23'd184 << 9));       // pos
        mem[4] = W(4'h2,4'h2, 23'd32);                         // tile
        mem[5] = W(4'h2,4'h3, 23'd1);                          // flags en=1
        mem[6] = W(4'h3,4'h0, 23'd2);                          // rect id 2
        mem[7] = W(4'h3,4'h1, 23'd10 | (23'd20 << 9));         // p0
        mem[8] = W(4'h3,4'h2, 23'd50 | (23'd60 << 9));         // p1
        mem[9] = W(4'h3,4'h3, 23'd7 | (23'd1 << 8));           // cor 7 en 1 (commit)
        mem[10] = W(4'h4,4'h0, 23'd1);                         // tri id 1
        mem[11] = W(4'h4,4'h1, 23'd3 | (23'd4 << 10));         // v0
        mem[12] = W(4'h4,4'h2, 23'd9 | (23'd8 << 10));         // v1
        mem[13] = W(4'h4,4'h3, 23'd1 | (23'd2 << 10));         // v2
        mem[14] = W(4'h4,4'h4, 23'd9 | (23'd1 << 8));          // cor 9 en 1
        mem[15] = W(4'h6,4'h1, 23'd0);                         // commit de quadro
        mem[16] = W(4'h6,4'h0, 23'd33 | (23'd700 << 8));       // escrita de tile: tile 33 no addr 700
        nmem = 17;
        #50 reset = 0;
        // fase 1: canal pronto
        #2000;
        cready = 0; mem[17] = W(4'h1,4'h1, 23'd11); nmem = 18;   // um comando com push
        #500;
        if (np != 9) begin errs = errs + 1; $display("FALHA: esperava 9 payloads ate aqui, veio %0d", np); end
        // com cready=0 o decodificador deve ter parado: nao houve payload para o comando 17
        if (np != 9) stall_seen = 0; else stall_seen = 1;
        cready = 1; #500;
        $display("payloads=%0d (9 antes de liberar cmd_ready, 10 depois)", np);
        if (np != 10) errs = errs + 1;
        check(9, 2);
        // checa tipos: ordem esperada 1,2,3,4,5,6,7,8,9,... (sprite id nao gera)
        check(0, 1); check(1, 2); check(2, 3); check(3, 4); check(4, 5); check(5, 6); check(6, 7);
        check(7, 8); check(8, 9);
        if (got[0][8:0] !== 9'd10 || got[0][16:9] !== 8'd200) begin errs = errs+1; $display("FALHA scroll campos"); end
        if (got[2][4:0] !== 5'd5 || got[2][13:5] !== 9'd100 || got[2][21:14] !== 8'd184) begin errs = errs+1; $display("FALHA sprite pos/id"); end
        if (got[5][1:0] !== 2'd2 || got[5][10:2] !== 9'd10 || got[5][18:11] !== 8'd20 || got[5][27:19] !== 9'd50 || got[5][35:28] !== 8'd60) begin errs = errs+1; $display("FALHA rect campos"); end
        if (got[8][7:0] !== 8'd33 || got[8][18:8] !== 11'd700) begin errs = errs+1; $display("FALHA tile write campos: %h", got[8]); end
        $display("%s (%0d falhas)", errs==0 ? "TODOS OK" : "COM FALHAS", errs);
        $finish;
    end
    task check(input integer k, input [3:0] t);
        begin if (got[k][71:68] !== t) begin errs = errs + 1; $display("FALHA payload %0d tipo=%0d esperado=%0d", k, got[k][71:68], t); end end
    endtask
endmodule
