// =============================================================================
// frame_bank.v  (R4) Troca de banco so quando o jogo confirma o quadro (commit)
// E a troca acontece no proximo VBlank, nunca no meio da varredura do VGA.
// =============================================================================
module frame_bank (
    input  wire clk,
    input  wire reset,
    input  wire vblank,        // nivel: 1 durante o VBlank
    input  wire commit_pulse,  // 1 ciclo, enviado pelo jogo
    output reg  bank_read
);
    reg pend, vblank_d;
    wire vrise = vblank & ~vblank_d;
    wire swap  = vrise & pend;
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            bank_read <= 1'b0; pend <= 1'b0; vblank_d <= 1'b0;
        end else begin
            vblank_d  <= vblank;
            pend      <= commit_pulse | (pend & ~swap);
            if (swap) bank_read <= ~bank_read;
        end
    end
endmodule
