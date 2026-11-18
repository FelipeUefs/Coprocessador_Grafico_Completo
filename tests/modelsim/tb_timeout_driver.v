`timescale 1ns/1ps
// MODELO comportamental da rotina gpu_write_cmd, NAO executa Assembly ARM.
// Referencia: driver/gpu_driver.s: bit 0 STATUS = FULL, escreve CMD se livre,
// devolve 0 no sucesso e -1 quando o limite de polling acaba.
module tb_timeout_driver;
  reg clk = 0;
  always #5 clk = ~clk;
  reg full = 0;
  reg mapped = 1;
  reg [31:0] cmd = 32'h12345678;
  reg [31:0] last_cmd = 0;
  integer writes = 0;
  integer errors = 0;
  integer result;
  localparam integer TEST_TIMEOUT = 8; // menor que 0x100000 para simular rapidamente

  // Representacao do fluxo do Assembly, com uma leitura de STATUS por ciclo.
  task send_command;
    output integer rc;
    integer remaining;
    begin : polling
      rc = -1;
      if (!mapped) disable polling;
      remaining = TEST_TIMEOUT;
      while (remaining > 0) begin
        @(negedge clk);
        if (!full) begin
          last_cmd = cmd;
          writes = writes + 1;
          rc = 0;
          disable polling;
        end
        remaining = remaining - 1;
      end
    end
  endtask

  initial begin
    $display("TESTE DO MODELO DE TIMEOUT DO DRIVER (nao executa Assembly)");
    // A: status livre
    full = 0;
    send_command(result);
    if (result == 0 && writes == 1 && last_cmd == cmd)
      $display("OK: FIFO livre -> comando enviado e retorno 0");
    else begin $display("FALHOU: FIFO livre"); errors = errors + 1; end

    // B: cheia e depois libera
    full = 1;
    fork
      begin
        repeat (3) @(posedge clk);
        full = 0;
      end
      send_command(result);
    join
    if (result == 0 && writes == 2)
      $display("OK: FIFO liberada antes do timeout -> comando enviado");
    else begin $display("FALHOU: FIFO liberada"); errors = errors + 1; end

    // C: cheia para sempre
    full = 1;
    send_command(result);
    if (result == -1 && writes == 2)
      $display("OK: FIFO permanentemente cheia -> retorno -1 sem escrita");
    else begin $display("FALHOU: FIFO permanentemente cheia"); errors = errors + 1; end

    // D: ponte nao mapeada
    mapped = 0;
    full = 0;
    send_command(result);
    if (result == -1 && writes == 2)
      $display("OK: ponte nao mapeada -> retorno -1 sem escrita");
    else begin $display("FALHOU: ponte nao mapeada"); errors = errors + 1; end

    if (errors == 0) $display("RESULTADO FINAL DO MODELO: PASSOU");
    else $display("RESULTADO FINAL DO MODELO: FALHOU (%0d erros)", errors);
    $finish;
  end
endmodule
