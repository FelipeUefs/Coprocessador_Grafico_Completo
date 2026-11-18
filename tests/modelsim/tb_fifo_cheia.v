`timescale 1ns/1ps
module tb_fifo_cheia;
  reg wclk=0, rclk=0, wrst=1, rrst=1;
  always #10 wclk=~wclk;
  always #20 rclk=~rclk;
  reg wr_en=0, rd_en=0;
  reg [71:0] wdata=0;
  wire [71:0] rdata;
  wire wfull, rempty;
  async_fifo #(.WIDTH(72),.AW(4)) dut(
    .wclk(wclk),.wrst(wrst),.wr_en(wr_en),.wdata(wdata),.wfull(wfull),
    .rclk(rclk),.rrst(rrst),.rd_en(rd_en),.rdata(rdata),.rempty(rempty));
  integer i, errors=0;
  reg [71:0] expected;
  initial begin
    $display("TESTE FIFO CHEIA - 16 posicoes");
    #100; @(negedge wclk); wrst=0; rrst=0;
    // Consumidor parado: preencher exatamente as 16 posicoes.
    for (i=0;i<16;i=i+1) begin
      @(negedge wclk);
      if (wfull) begin $display("FALHA: cheia antes de 16 escritas, i=%0d",i); errors=errors+1; end
      wr_en=1; wdata=i+1;
    end
    @(negedge wclk); wr_en=0;
    #1;
    if (wfull !== 1'b1) begin $display("FALHA: wfull nao ativou"); errors=errors+1; end
    else $display("OK: wfull=1 apos 16 escritas");
    // Tentar escrever com FIFO cheia: a FIFO deve ignorar a escrita.
    @(negedge wclk); wr_en=1; wdata=72'hDEADBEEF;
    repeat(3) @(negedge wclk);
    wr_en=0;
    if (wfull !== 1'b1) begin $display("FALHA: wfull caiu sem leitura"); errors=errors+1; end
    else $display("OK: escrita extra bloqueada enquanto cheia");
    // Drenar e conferir sequencia, sem consumir item extra.
    for (i=0;i<16;i=i+1) begin
      // aguardar propagacao de ponteiros entre dominios
      wait(rempty === 1'b0);
      @(negedge rclk);
      expected=i+1;
      if (rdata !== expected) begin
        $display("FALHA: item %0d recebido=%h esperado=%h",i,rdata,expected);
        errors=errors+1;
      end
      rd_en=1;
      @(negedge rclk); rd_en=0;
    end
    repeat(6) @(negedge rclk);
    if (rempty !== 1'b1) begin $display("FALHA: rempty nao ativou"); errors=errors+1; end
    else $display("OK: FIFO vazia depois das 16 leituras");
    if (wfull !== 1'b0) begin $display("FALHA: wfull nao liberou"); errors=errors+1; end
    else $display("OK: FIFO liberou espaco");
    if (errors==0) $display("RESULTADO FINAL: PASSOU");
    else $display("RESULTADO FINAL: FALHOU (%0d erros)",errors);
    $finish;
  end
  initial begin #100000; $display("RESULTADO FINAL: FALHOU (timeout)"); $finish; end
endmodule
