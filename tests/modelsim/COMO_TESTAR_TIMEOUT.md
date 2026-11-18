# Teste em casa — modelo do timeout de `gpu_write_cmd`

## Importante: escopo do teste
Este testbench **modela** o algoritmo de espera de `gpu_write_cmd` de `driver/gpu_driver.s`; ele **não executa o Assembly ARM real** e não valida MMIO físico, temporização real, nem o tratamento da FIFO na placa. O modelo usa um limite reduzido de 8 leituras para acelerar a simulação; o Assembly usa `POLL_TIMEOUT = 0x100000`. O teste anterior `tb_fifo_cheia.v` valida o módulo FIFO Verilog, enquanto este verifica cenários do **algoritmo de polling modelado**.

## Executar no ModelSim/Questa (Windows)
1. Extraia o ZIP, abra a pasta com `tb_timeout_driver.v`.
2. Na janela **Transcript** (ajuste o caminho):

```tcl
cd "C:/Users/felip/Downloads/teste_timeout_driver_casa"
vlib work
vlog tb_timeout_driver.v
vsim work.tb_timeout_driver
run -all
```

Se o ZIP extrair uma pasta dentro da outra, inclua o segundo nome no `cd`. Use `/` em caminhos Tcl.

## Resultado esperado (ainda não executado no ModelSim)

```
TESTE DO MODELO DE TIMEOUT DO DRIVER (nao executa Assembly)
OK: FIFO livre -> comando enviado e retorno 0
OK: FIFO liberada antes do timeout -> comando enviado
OK: FIFO permanentemente cheia -> retorno -1 sem escrita
OK: ponte nao mapeada -> retorno -1 sem escrita
RESULTADO FINAL DO MODELO: PASSOU
```

## Como documentar no README
Se passar, registre: "Simulação comportamental do algoritmo de polling e timeout do driver: quatro cenários aprovados; **não equivale a teste do Assembly ARM real**." O teste do Assembly real em ARM/DE1-SoC ou em emulador com MMIO simulado continua pendente.

## Referência do código real
O arquivo `gpu_write_cmd_REFERENCIA.s.txt` contém o trecho copiado do driver enviado, apenas para inspeção; não precisa compilá-lo no ModelSim.
