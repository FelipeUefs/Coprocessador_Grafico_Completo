`timescale 1ns/1ps
module tb;
    reg wclk = 0, rclk = 0, wrst = 1, rrst = 1;
    always #10 wclk = ~wclk;          // 50 MHz
    always #20 rclk = ~rclk;          // 25 MHz (fase arbitraria)
    reg wr_en = 0; reg [71:0] wdata = 0; reg cons_en = 1; integer cc = 0; always @(posedge rclk) begin cc <= cc + 1; if (cc % 9 < 6) cons_en <= 0; else cons_en <= 1; end
    wire rd_en = !rempty && cons_en;
    wire wfull, rempty; wire [71:0] rdata;
    async_fifo #(.WIDTH(72), .AW(4)) dut (
        .wclk(wclk), .wrst(wrst), .wr_en(wr_en), .wdata(wdata), .wfull(wfull),
        .rclk(rclk), .rrst(rrst), .rd_en(rd_en), .rdata(rdata), .rempty(rempty));
    integer sent = 0, got = 0, errs = 0, seed = 1, max_occ = 0, k;
    reg [71:0] expect_q [0:4095];
    // produtor: 1 comando a cada 5..7 ciclos de 50 MHz, respeitando wfull (como o decodificador)
    integer gap = 0, full_hits = 0;
    always @(posedge wclk) if (wfull) full_hits = full_hits + 1;
    always @(posedge wclk) begin
        if (wrst) ; else begin
            wr_en <= 0;
            if (gap > 0) gap <= gap - 1;
            else if (!wfull && sent < 300) begin
                wr_en <= 1; wdata <= {sent[7:0], 64'hA5A5_0000_0000_0000 ^ sent};
                expect_q[sent] = {sent[7:0], 64'hA5A5_0000_0000_0000 ^ sent};
                sent <= sent + 1;
                gap <= 4 + ($random(seed) & 1);
            end
        end
    end
    // consumidor: le a cada ciclo de 25 MHz quando nao vazio (sem back-pressure)
    always @(posedge rclk) begin
        if (rrst) ; else begin
            if (rd_en) begin
                if (rdata !== expect_q[got]) begin
                    errs = errs + 1;
                    if (errs < 5) $display("ERRO item %0d: lido %h esperado %h", got, rdata, expect_q[got]);
                end
                got <= got + 1;
            end
        end
    end
    initial begin
        #100 wrst = 0; rrst = 0;
        #100000; while (sent < 2000 && 0) ; #20000;
        $display("ciclos_com_wfull=%0d", full_hits);
        $display("enviados=%0d recebidos=%0d erros=%0d %s", sent, got, errs,
                 (errs==0 && got==sent) ? "[OK]" : "[FALHA]");
        $finish;
    end
endmodule
// monitor de cheio: quantas vezes wfull subiu (prova que o back-pressure foi exercido)
module mon; endmodule
