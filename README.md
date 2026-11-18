# BR-324 — Coprocessador Gráfico

Projeto de um coprocessador gráfico implementado em FPGA DE1-SoC (Cyclone V), desenvolvido no Intel Quartus Prime.

## Estrutura

- `src/` — código-fonte HDL e recursos de memória do jogo
- `include/` — arquivos de cabeçalho compartilhados
- `driver/` — configuração e suporte HPS/ARM
- `hardware/` — projeto Quartus, Platform Designer e arquivos gerados
- `tests/modelsim/` — testbenches e script de execução
- `docs/evidencias/` — imagens e evidências do projeto

## Execução dos testes

```sh
bash tests/modelsim/run_tests.sh
```
