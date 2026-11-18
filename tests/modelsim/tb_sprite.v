`timescale 1ns/1ps
module tb;
    reg clk = 0, reset = 1, bank = 0;
    always #20 clk = ~clk;
    reg [8:0] lx; reg [7:0] ly;
    reg [4:0] sid; reg [8:0] sx; reg [7:0] sy, st; reg se, sh, sv, wp, wt, wf;
    wire [13:0] a1, a2; reg [7:0] d1, d2;
    wire [7:0] col; wire act;
    reg [7:0] rom [0:16383];
    integer i, errors, n_ok;
    // ROM comportamental: porta com endereco registrado, dado valido no ciclo seguinte
    always @(posedge clk) begin d1 <= rom[a1]; d2 <= rom[a2]; end

    motor_sprite dut (
        .clk(clk), .reset(reset), .logical_x(lx), .logical_y(ly),
        .spr_id(sid), .spr_x(sx), .spr_y(sy), .spr_tile(st), .spr_enable(se),
        .spr_hflip(sh), .spr_vflip(sv), .spr_wr_pos(wp), .spr_wr_tile(wt), .spr_wr_flags(wf),
        .bank_read(bank),
        .rom_addr(a1), .rom_data_in(d1), .rom_addr2(a2), .rom_data_in2(d2),
        .sprite_color_idx(col), .sprite_active(act));

    task wr_sprite(input [4:0] id, input [8:0] x, input [7:0] y, input [7:0] t, input en, input h, input v);
        begin
            @(negedge clk); sid = id; sx = x; sy = y; st = t; se = en; sh = h; sv = v;
            wp = 1; wt = 1; wf = 1;
            @(negedge clk); wp = 0; wt = 0; wf = 0;
        end
    endtask

    task setup_frame;   // escreve no banco oculto (bank=0 -> escreve em 32..63) e troca para exibir
        begin
            reset = 1; repeat (3) @(posedge clk); reset = 0;
            bank = 0;
        end
    endtask

    // pixel: aplica coordenadas, espera 3 ciclos, le saida
    task sample(input integer x, input integer y, output reg a, output reg [7:0] c);
        begin
            lx = x; ly = y;
            repeat (3) @(posedge clk);
            #1 a = act; c = col;
        end
    endtask

    reg got_a; reg [7:0] got_c;
    integer x, y, dx, dy, exp_c, bad;
    initial begin
        for (i = 0; i < 16384; i = i + 1) rom[i] = 8'd5;      // tudo opaco
        errors = 0; n_ok = 0;

        // ---------- Cenario B2: sprite 0 transparente sobre sprite 2 opaco ----------
        for (i = 0; i < 64; i = i + 1) rom[32*64 + i] = 8'd0; // tile 32 (jogador) todo transparente
        setup_frame;
        // limpa 0..9 do banco oculto (escrito com bank=0 -> indices 32..)
        wr_sprite(0, 100, 184, 32, 1, 0, 0);     // jogador (transparente)
        wr_sprite(2, 100, 184, 88, 1, 0, 0);     // zumbi (opaco)
        bank = 1;                                 // exibe o banco escrito
        bad = 0;
        for (y = 184; y < 200; y = y + 1) for (x = 100; x < 116; x = x + 1) begin
            sample(x, y, got_a, got_c);
            if (!(got_a && got_c == 8'd5)) bad = bad + 1;
        end
        $display("B2 (transparencia do sprite de cima): pixels sem o zumbi = %0d de 256 %s", bad, bad==0 ? "[OK]" : "[FALHA]");
        if (bad) errors = errors + 1;

        // ---------- Cenario B3: sprite com X = -5 (9'b111111011 = 507) ----------
        setup_frame;
        for (i = 0; i < 4*64; i = i + 1) rom[96*64 + i] = 8'd7;  // tiles 96..99 (TL,TR,BL,BR) opacos, cor 7
        wr_sprite(3, 9'd507, 50, 96, 1, 0, 0);
        bank = 1;
        bad = 0;
        for (y = 50; y < 66; y = y + 1) for (x = 0; x < 11; x = x + 1) begin
            sample(x, y, got_a, got_c);
            if (!(got_a && got_c == 8'd7)) bad = bad + 1;
        end
        $display("B3 (X=-5, borda esquerda): pixels visiveis faltando em x=0..10 = %0d %s", bad, bad==0 ? "[OK]" : "[FALHA]");
        if (bad) errors = errors + 1;
        // x=11 nao deve ter o sprite (ele termina em x=10)
        sample(11, 60, got_a, got_c);
        if (got_a) begin $display("B3: pixel em x=11 nao deveria ter sprite [FALHA]"); errors = errors + 1; end

        // ---------- Cenario C: regressao, mapeamento de texel sem sobreposicao ----------
        for (i = 0; i < 16384; i = i + 1) rom[i] = (i % 250) + 1;   // todos nao-zero, padrao variado
        setup_frame;
        wr_sprite(4, 200, 50, 128, 1, 0, 0);
        bank = 1;
        bad = 0;
        for (y = 50; y < 66; y = y + 1) for (x = 200; x < 216; x = x + 1) begin
            dx = x - 200; dy = y - 50;
            exp_c = rom[(128 + (dy>=8?2:0) + (dx>=8?1:0))*64 + (dy&7)*8 + (dx&7)];
            sample(x, y, got_a, got_c);
            if (!(got_a && got_c == exp_c)) bad = bad + 1;
        end
        $display("C (regressao, sem espelho): pixels errados = %0d %s", bad, bad==0 ? "[OK]" : "[FALHA]");
        if (bad) errors = errors + 1;

        // espelho horizontal + vertical
        setup_frame;
        wr_sprite(4, 200, 50, 128, 1, 1, 1);
        bank = 1; bad = 0;
        for (y = 50; y < 66; y = y + 1) for (x = 200; x < 216; x = x + 1) begin
            dx = 15 - (x - 200); dy = 15 - (y - 50);
            exp_c = rom[(128 + (dy>=8?2:0) + (dx>=8?1:0))*64 + (dy&7)*8 + (dx&7)];
            sample(x, y, got_a, got_c);
            if (!(got_a && got_c == exp_c)) bad = bad + 1;
        end
        $display("C (espelho H+V): pixels errados = %0d %s", bad, bad==0 ? "[OK]" : "[FALHA]");
        if (bad) errors = errors + 1;

        $display("RESULTADO: %s (%0d falhas)", errors==0 ? "TODOS OK" : "COM FALHAS", errors);
        $finish;
    end
endmodule
