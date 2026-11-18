`timescale 1ns/1ps
module tb;
    reg clk=0, reset=1, bank=0; always #20 clk=~clk;
    reg [8:0] lx; reg [7:0] ly;
    reg rwr=0, twr=0; reg [1:0] rid=0, tid=0;
    reg [8:0] rx0, rx1; reg [7:0] ry0, ry1, rc; reg ren;
    reg signed [9:0] tx0,tx1,tx2; reg signed [8:0] ty0,ty1,ty2; reg [7:0] tc; reg ten;
    wire [7:0] pc; wire pa;
    rasterizador_poligonos dut(.clk(clk),.reset(reset),.bank_read(bank),.logical_x(lx),.logical_y(ly),
        .rect_id(rid),.rect_x0(rx0),.rect_y0(ry0),.rect_x1(rx1),.rect_y1(ry1),.rect_color(rc),.rect_enable(ren),.rect_wr(rwr),
        .tri_id(tid),.tri_x0(tx0),.tri_y0(ty0),.tri_x1(tx1),.tri_y1(ty1),.tri_x2(tx2),.tri_y2(ty2),.tri_color(tc),.tri_enable(ten),.tri_wr(twr),
        .poly_color_index(pc),.poly_active(pa));
    integer errs=0;
    task sample(input integer x, input integer y, output [7:0] c);
        begin lx=x; ly=y; repeat(2) @(posedge clk); #1 c=pc; end
    endtask
    reg [7:0] c;
    initial begin
        #100 reset=0; #100;
        // escreve retangulo id 1 cor 5 em (10..20, 10..20) no banco oculto (bank_read=0 -> escreve no 1)
        @(negedge clk); rid=1; rx0=10; ry0=10; rx1=20; ry1=20; rc=5; ren=1; rwr=1;
        @(negedge clk); rwr=0;
        sample(15,15,c); if (c!==0) begin errs=errs+1; $display("FALHA: escrita apareceu antes da troca (%0d)",c); end
        else $display("ok: antes da troca o banco visivel nao muda");
        // troca o banco visivel
        bank=1; sample(15,15,c);
        if (c!==5) begin errs=errs+1; $display("FALHA: apos troca esperado 5, veio %0d",c); end
        else $display("ok: apos troca aparece cor 5");
        // escreve no outro banco (agora oculto = banco 0) e confirma que o visivel (1) nao muda
        @(negedge clk); rid=2; rx0=100; ry0=100; rx1=110; ry1=110; rc=9; rwr=1;
        @(negedge clk); rwr=0;
        sample(105,105,c); if (c!==0) begin errs=errs+1; $display("FALHA: escrita vazou pro banco visivel"); end
        else $display("ok: escrita no banco oculto nao afeta o visivel");
        // triangulo (id 0) por cima do retangulo: triangulo deve vencer
        @(negedge clk); tid=0; tx0=12; ty0=12; tx1=18; ty1=12; tx2=12; ty2=18; tc=7; ten=1; twr=1;
        @(negedge clk); twr=0; bank=0; sample(13,13,c);   // visivel agora = banco 0 (com tri e rect 2)
        // no banco 0 escrevemos apenas rect 2 (100..110) e tri 0; ponto (13,13) deve pegar o triangulo cor 7
        if (c!==7) begin errs=errs+1; $display("FALHA: triangulo esperado 7 veio %0d",c); end
        else $display("ok: triangulo vence o retangulo");
        $display("%s (%0d falhas)", errs==0?"TODOS OK":"COM FALHAS", errs);
        $finish;
    end
endmodule
