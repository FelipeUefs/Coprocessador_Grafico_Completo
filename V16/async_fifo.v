// =============================================================================
// async_fifo.v  (R1) FIFO assincrona com ponteiros Gray e sincronizadores de 2 FF.
// Escrita em wclk (50 MHz, decodificador), leitura em rclk (25 MHz, motores).
// wready = !wfull: o decodificador so emite comando quando ha espaco.
// =============================================================================
module async_fifo #(
    parameter WIDTH = 72,
    parameter AW    = 4              // profundidade = 2^AW
) (
    input  wire             wclk,
    input  wire             wrst,
    input  wire             wr_en,
    input  wire [WIDTH-1:0] wdata,
    output wire             wfull,
    input  wire             rclk,
    input  wire             rrst,
    input  wire             rd_en,
    output wire [WIDTH-1:0] rdata,
    output wire             rempty
);
    reg [WIDTH-1:0] mem [0:(1<<AW)-1];
    reg [AW:0] wbin, rbin;
    reg [AW:0] wgray, rgray;
    reg [AW:0] rgray_w1, rgray_w2;    // rptr sincronizado no dominio de escrita
    reg [AW:0] wgray_r1, wgray_r2;    // wptr sincronizado no dominio de leitura

    function [AW:0] b2g; input [AW:0] b; b2g = (b >> 1) ^ b; endfunction

    wire [AW:0] wbin_next = wbin + ((wr_en && !wfull) ? 1'b1 : 1'b0);
    wire [AW:0] rbin_next = rbin + ((rd_en && !rempty) ? 1'b1 : 1'b0);

    always @(posedge wclk or posedge wrst) begin
        if (wrst) begin
            wbin <= 0; wgray <= 0; rgray_w1 <= 0; rgray_w2 <= 0;
        end else begin
            wbin  <= wbin_next;
            wgray <= b2g(wbin_next);
            rgray_w1 <= rgray; rgray_w2 <= rgray_w1;
            if (wr_en && !wfull) mem[wbin[AW-1:0]] <= wdata;
        end
    end

    always @(posedge rclk or posedge rrst) begin
        if (rrst) begin
            rbin <= 0; rgray <= 0; wgray_r1 <= 0; wgray_r2 <= 0;
        end else begin
            rbin  <= rbin_next;
            rgray <= b2g(rbin_next);
            wgray_r1 <= wgray; wgray_r2 <= wgray_r1;
        end
    end

    // cheio: ponteiro Gray de escrita igual ao de leitura com os 2 MSBs invertidos
    assign wfull  = (wgray == {~rgray_w2[AW:AW-1], rgray_w2[AW-2:0]});
    assign rempty = (rgray == wgray_r2);
    assign rdata  = mem[rbin[AW-1:0]];
endmodule
