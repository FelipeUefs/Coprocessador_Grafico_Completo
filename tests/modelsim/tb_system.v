`timescale 1ns/1ps
module ram_tilemap_2port (input clock, input [7:0] data, input [11:0] rdaddress, input [11:0] wraddress,
                          input wren, output reg [7:0] q);
    reg [7:0] mem [0:4095];
    initial $readmemh("tmap.hex", mem);
    always @(posedge clock) begin q <= mem[rdaddress]; if (wren) mem[wraddress] <= data; end
endmodule

module tb_system;
    reg c50 = 0; always #10 c50 = ~c50;
    reg c25 = 0; always @(posedge c50) c25 <= ~c25;
    reg rst = 1;
    reg [31:0] cmem [0:65535]; integer avail = 0, rdp = 0;
    reg [31:0] fq = 0; wire fempty = (rdp >= avail); wire frdreq;
    always @(posedge c50) if (frdreq && !fempty) begin fq <= cmem[rdp]; rdp <= rdp + 1; end
    wire cmd_valid; wire [71:0] cmd_payload; wire cmd_wfull; wire cmd_ready = ~cmd_wfull;
    mvp_interface_bg dec (.clk(c50), .reset(rst), .fim_de_quadro(1'b0),
        .fifo_q(fq), .fifo_empty(fempty), .fifo_rdreq(frdreq),
        .cmd_valid(cmd_valid), .cmd_payload(cmd_payload), .cmd_ready(cmd_ready));
    wire [71:0] rdata; wire rempty, rd_en;
    async_fifo #(.WIDTH(72), .AW(4)) qf (.wclk(c50), .wrst(rst), .wr_en(cmd_valid), .wdata(cmd_payload),
        .wfull(cmd_wfull), .rclk(c25), .rrst(rst), .rd_en(rd_en), .rdata(rdata), .rempty(rempty));
    wire bank; wire commit;
    wire [8:0] bgsx; wire [7:0] bgsy, bgc;
    wire [4:0] sid; wire [8:0] sx; wire [7:0] sy, st; wire se, sh, sv, swp, swt, swf;
    wire [1:0] rid, tid; wire [8:0] rx0, rx1; wire [7:0] ry0, ry1, rcol; wire ren, rwr;
    wire signed [9:0] tx0, tx1, tx2; wire signed [8:0] ty0, ty1, ty2; wire [7:0] tcol; wire ten, twr;
    wire pw; wire [7:0] pa; wire [23:0] pd; wire tmw; wire [11:0] tma; wire [7:0] tmd;
    cmd_bridge br (.clk(c25), .reset(rst), .rdata(rdata), .rempty(rempty), .rd_en(rd_en), .bank_read(bank),
        .bg_scroll_x(bgsx), .bg_scroll_y(bgsy), .bg_color(bgc),
        .spr_id(sid), .spr_x(sx), .spr_y(sy), .spr_tile(st), .spr_enable(se), .spr_hflip(sh), .spr_vflip(sv),
        .spr_wr_pos(swp), .spr_wr_tile(swt), .spr_wr_flags(swf),
        .rect_id(rid), .rect_x0(rx0), .rect_y0(ry0), .rect_x1(rx1), .rect_y1(ry1), .rect_color(rcol), .rect_enable(ren), .rect_wr(rwr),
        .tri_id(tid), .tri_x0(tx0), .tri_y0(ty0), .tri_x1(tx1), .tri_y1(ty1), .tri_x2(tx2), .tri_y2(ty2), .tri_color(tcol), .tri_enable(ten), .tri_wr(twr),
        .paleta_wren(pw), .paleta_wr_addr(pa), .paleta_wr_data(pd),
        .commit_pulse(commit), .tm_wr_en(tmw), .tm_wr_addr(tma), .tm_wr_data(tmd));
    reg vb = 0;
    frame_bank fb (.clk(c25), .reset(rst), .vblank(vb), .commit_pulse(commit), .bank_read(bank));
    reg [8:0] lx = 0; reg [7:0] ly = 0;
    wire [7:0] pc; wire pact;
    rasterizador_poligonos rp (.clk(c25), .reset(rst), .bank_read(bank), .logical_x(lx), .logical_y(ly),
        .rect_id(rid), .rect_x0(rx0), .rect_y0(ry0), .rect_x1(rx1), .rect_y1(ry1), .rect_color(rcol), .rect_enable(ren), .rect_wr(rwr),
        .tri_id(tid), .tri_x0(tx0), .tri_y0(ty0), .tri_x1(tx1), .tri_y1(ty1), .tri_x2(tx2), .tri_y2(ty2), .tri_color(tcol), .tri_enable(ten), .tri_wr(twr),
        .poly_color_index(pc), .poly_active(pact));
    wire [13:0] a1, a2, ra; reg [7:0] d1 = 0, d2 = 0, rd = 0; wire [7:0] sc; wire sa;
    motor_sprite ms (.clk(c25), .reset(rst), .logical_x(lx), .logical_y(ly), .spr_id(sid), .spr_x(sx), .spr_y(sy), .spr_tile(st),
        .spr_enable(se), .spr_hflip(sh), .spr_vflip(sv), .spr_wr_pos(swp), .spr_wr_tile(swt), .spr_wr_flags(swf), .bank_read(bank),
        .rom_addr(a1), .rom_data_in(d1), .rom_addr2(a2), .rom_data_in2(d2), .sprite_color_idx(sc), .sprite_active(sa));
    wire [7:0] bc;
    background_renderer bg (.clk(c25), .reset(rst), .logic_x(lx), .logic_y(ly), .scroll_x(bgsx), .scroll_y(bgsy),
        .bank_read(bank), .tm_wr_en(tmw), .tm_wr_addr(tma), .tm_wr_data(tmd), .rom_addr(ra), .rom_data_in(rd), .color_out(bc));
    reg [7:0] SROM [0:16383]; reg [7:0] TROM [0:16383];
    initial begin $readmemh("spr.hex", SROM); $readmemh("tile.hex", TROM); end
    always @(posedge c25) begin d1 <= SROM[a1]; d2 <= SROM[a2]; rd <= TROM[ra]; end
    reg [23:0] PAL [0:255]; reg [23:0] prgb = 0;
    initial $readmemh("pal.hex", PAL);
    wire [7:0] fidx;
    always @(posedge c25) begin
        if (pw) PAL[pa] <= pd;
        prgb <= PAL[fidx];
    end
    reg [7:0] poly_color_d1, poly_color_d2, spr_color_d1, vram_d1, vram_d2; reg poly_active_d1, poly_active_d2, spr_active_d1;
    always @(posedge c25) begin
        poly_color_d1 <= pc; poly_color_d2 <= poly_color_d1;
        poly_active_d1 <= pact; poly_active_d2 <= poly_active_d1;
        spr_color_d1 <= sc; spr_active_d1 <= sa;
        vram_d1 <= 8'd0; vram_d2 <= vram_d1;
    end
    wire poligonos_visiveis = poly_active_d2 && (poly_color_d2 != 8'd0);
    assign fidx = (spr_active_d1 && spr_color_d1 != 8'd0) ? spr_color_d1 :
                  poligonos_visiveis                    ? poly_color_d2 :
                  (bc != 8'd0)                          ? bc :
                  (vram_d2 != 8'd0)                     ? vram_d2 : bgc;
    integer f, x, y, fd, k, cnt [0:399];
    integer tot;
    initial begin
        $readmemh("cmds.hex", cmem);
        fd = $fopen("cnt.txt", "r");
        for (f = 0; f < 400; f = f + 1) begin k = $fscanf(fd, "%d\n", cnt[f]); end
        $fclose(fd);
        #200 rst = 0;
        tot = 0;
        for (f = 0; f < 400; f = f + 1) begin
            tot = tot + cnt[f];
            avail = tot;
            wait (rdp >= avail && dec.state == 0 && qf.rempty && rd_en == 0);
            repeat (6) @(posedge c25);
            @(negedge c25); vb = 1; @(negedge c25); @(negedge c25); vb = 0;
            repeat (4) @(posedge c25);
        end
        $display("quadros processados: 400; comandos: %0d", tot);
        fd = $fopen("frame_rtl.txt", "w");
        for (y = 0; y < 240; y = y + 1)
            for (x = 0; x < 320; x = x + 1) begin
                @(negedge c25); lx = x; ly = y;
                repeat (8) @(posedge c25);
                #1 $fwrite(fd, "%0d\n", fidx);
            end
        $fclose(fd);
        $display("frame salvo em frame_rtl.txt");
        $finish;
    end
endmodule
