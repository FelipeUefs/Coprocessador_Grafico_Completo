`timescale 1ns/1ps
module ram_tilemap_2port (input clock, input [7:0] data, input [11:0] rdaddress, input [11:0] wraddress, input wren, output reg [7:0] q);
    reg [7:0] mem [0:4095]; integer i;
    initial begin for (i=0;i<4096;i=i+1) mem[i]=0; end
    always @(posedge clock) begin q <= mem[rdaddress]; if (wren) mem[wraddress] <= data; end
endmodule
module tb;
    reg clk=0, reset=1; always #20 clk=~clk;
    reg bank=0;
    reg [8:0] lx=0; reg [7:0] ly=5;
    // ---- sprite ----
    reg [4:0] sid; reg [8:0] sx; reg [7:0] sy, st; reg se=0, sh=0, sv=0, wp=0, wt=0, wf=0;
    wire [13:0] a1, a2; reg [7:0] d1=0, d2=0;
    reg [7:0] srom [0:16383]; integer i;
    always @(posedge clk) begin d1 <= srom[a1]; d2 <= srom[a2]; end
    wire [7:0] scol; wire sact;
    motor_sprite msp(.clk(clk),.reset(reset),.logical_x(lx),.logical_y(ly),.spr_id(sid),.spr_x(sx),.spr_y(sy),.spr_tile(st),
        .spr_enable(se),.spr_hflip(sh),.spr_vflip(sv),.spr_wr_pos(wp),.spr_wr_tile(wt),.spr_wr_flags(wf),.bank_read(bank),
        .rom_addr(a1),.rom_data_in(d1),.rom_addr2(a2),.rom_data_in2(d2),.sprite_color_idx(scol),.sprite_active(sact));
    // ---- poligono ----
    wire [7:0] pcol; wire pact;
    reg rwr=0; reg [1:0] rid=0; reg [8:0] rx0,rx1; reg [7:0] ry0,ry1,rc; reg ren=0;
    rasterizador_poligonos rp(.clk(clk),.reset(reset),.bank_read(bank),.logical_x(lx),.logical_y(ly),
        .rect_id(rid),.rect_x0(rx0),.rect_y0(ry0),.rect_x1(rx1),.rect_y1(ry1),.rect_color(rc),.rect_enable(ren),.rect_wr(rwr),
        .tri_id(2'd0),.tri_x0(10'sd0),.tri_y0(9'sd0),.tri_x1(10'sd0),.tri_y1(9'sd0),.tri_x2(10'sd0),.tri_y2(9'sd0),
        .tri_color(8'd0),.tri_enable(1'b0),.tri_wr(1'b0),.poly_color_index(pcol),.poly_active(pact));
    // ---- background ----
    reg tw=0; reg [11:0] ta=0; reg [7:0] td=0; wire [13:0] braddr; reg [7:0] brdat=0; wire [7:0] bcol;
    always @(posedge clk) brdat <= braddr[13:6];       // ROM de tiles: dado = id do tile, 1 ciclo
    background_renderer bg(.clk(clk),.reset(reset),.logic_x(lx),.logic_y(ly),.scroll_x(9'd0),.scroll_y(8'd0),
        .bank_read(bank),.tm_wr_en(tw),.tm_wr_addr(ta),.tm_wr_data(td),.rom_addr(braddr),.rom_data_in(brdat),.color_out(bcol));
    // registra saidas por ciclo
    localparam N = 400;
    reg [8:0] xs [0:N-1]; reg [7:0] ps [0:N-1], ss [0:N-1], bs [0:N-1];
    integer t = 0;
    always @(posedge clk) if (!reset && t < N) begin
        #1; xs[t] = lx; ps[t] = pcol; ss[t] = sact ? scol : 8'd0; bs[t] = bcol; t = t + 1;
    end
    task setup;
        begin
            for (i=0;i<16384;i=i+1) srom[i] = 8'd4;     // sprite: todo texel = cor 4
            repeat (4) @(negedge clk);
            reset = 0; bank = 0;                        // escreve no banco oculto (1) com reset desligado
            @(negedge clk);
            // poligono: retangulo id0 cor 3, x 50..60 -> escreve no banco oculto (~0 = 1)
            rid=0; rx0=50; rx1=60; ry0=0; ry1=239; rc=3; ren=1; rwr=1; @(negedge clk); rwr=0;
            // sprite id 0 em x=80, y=0, tile 40, ligado -> banco oculto (1)
            sid=0; sx=80; sy=0; st=40; se=1; wp=1; wt=1; wf=1; @(negedge clk); wp=0; wt=0; wf=0;
            // tilemap: linha 0, colunas >= 6 com tile 6 -> banco 1
            for (i=6;i<40;i=i+1) begin tw=1; ta={1'b1, 11'd0} + i; td=8'd6; @(negedge clk); end
            tw=0;
            bank=1;
        end
    endtask
    function integer esp_poly; input [8:0] x; esp_poly = (x>=50 && x<=60) ? 3 : 0; endfunction
    function integer esp_spr;  input [8:0] x; esp_spr = (x>=80 && x<96) ? 4 : 0; endfunction
    function integer esp_bg;   input [8:0] x; esp_bg = (x>=48) ? 6 : 0; endfunction
    integer d, ok, best_p, best_s, best_b, tt, tstart;
    initial begin
        setup;
        // varredura: lx = t (um por ciclo)
        tstart = t + 1;
        for (i=0;i<300;i=i+1) begin @(negedge clk); lx = i; end
        #100;
        // achar latencia d de cada camada: saida(t) == esperado(x(t-d))
        best_p=-1; best_s=-1; best_b=-1;
        for (d=0; d<6; d=d+1) begin
            ok=1; for (tt=tstart+30; tt<tstart+290; tt=tt+1) if (ps[tt] !== esp_poly(xs[tt-d])) ok=0; if (ok && best_p<0) best_p=d;
            ok=1; for (tt=tstart+30; tt<tstart+290; tt=tt+1) if (ss[tt] !== esp_spr(xs[tt-d])) ok=0; if (ok && best_s<0) best_s=d;
            ok=1; for (tt=tstart+30; tt<tstart+290; tt=tt+1) if (bs[tt] !== esp_bg(xs[tt-d])) ok=0; if (ok && best_b<0) best_b=d;
        end
        $display("latencia medida: poligono=%0d  sprite=%0d  background=%0d (ciclos)", best_p, best_s, best_b);
        $display("alinhamento com o fundo como referencia: poligono precisa de +%0d, sprite de +%0d",
                 best_b-best_p, best_b-best_s);
        $finish;
    end
endmodule
