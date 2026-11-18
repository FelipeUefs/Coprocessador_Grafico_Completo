#!/bin/bash
# Testes de unidade e integracao (Icarus Verilog). Rodar na pasta do projeto.
cd "$(dirname "$0")"
run() { echo "== $1"; iverilog -g2005 -o /tmp/t.out $2 && vvp -n /tmp/t.out | grep -E "TODOS|FALHA|COM FALHAS|latencia|alinhamento|ok:|OK\]|recebidos" ; }
run "FIFO assincrona 50->25 MHz (R1)"              "tb/tb_async_fifo.v async_fifo.v"
run "Decodificador: payloads e stall (R1)"         "tb/tb_mvp.v mvp_interface_bg.v"
run "Sprites: prioridade e X negativo (B2,B3)"     "tb/tb_sprite.v motor_sprite.v"
run "Rasterizador com 2 bancos (R3)"               "tb/tb_raster_bank.v rasterizador_poligonos.v"
run "Background com banco e escrita de tile (R5)"  "tb/tb_bg_bank.v background_renderer.v"
run "Latencia por camada (R2)"                     "tb/tb_latency.v motor_sprite.v rasterizador_poligonos.v background_renderer.v"
echo "== Integracao completa: tb/tb_system.v (~2 min, precisa dos .hex na pasta tb)"
