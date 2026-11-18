<div align="center">

# ☣️ BR-324: DEAD END

### 🧟 Equipe de desenvolvimento

**Autores:** Felipe Gomes e Caio Bruno  
**Disciplina:** MI SD (Sistemas Digitais)  
**Professor/Tutor:** Angelo Duarte

**SOBREVIVA ÀS HORDAS · ENFRENTE O CHEFE · DOMINE O COPROCESSADOR**

*Um jogo de sobrevivência 2D desenvolvido para a DE1-SoC, com ARM/Linux, driver Assembly e gráficos em FPGA.*

<p>
  <img alt="Projeto PBL03" src="https://img.shields.io/badge/PROJETO-PBL03-263238?style=for-the-badge&labelColor=111827" />
  <img alt="Plataforma DE1 SoC" src="https://img.shields.io/badge/PLATAFORMA-DE1--SoC-334155?style=for-the-badge&labelColor=111827" />
  <img alt="Linguagens C Assembly Verilog" src="https://img.shields.io/badge/ARSENAL-C%20%7C%20ARM%20Assembly%20%7C%20Verilog-b91c1c?style=for-the-badge&labelColor=111827" />
</p>
<p>
  <img alt="Cinco waves" src="https://img.shields.io/badge/HORDAS-5%20WAVES-7f1d1d?style=flat-square&labelColor=202020" />
  <img alt="Boss final" src="https://img.shields.io/badge/AMEA%C3%87A-BOSS%20FINAL-b45309?style=flat-square&labelColor=202020" />
  <img alt="60 FPS informados" src="https://img.shields.io/badge/DESEMPENHO-60%20FPS-166534?style=flat-square&labelColor=202020" />
  <img alt="VGA 320 por 240" src="https://img.shields.io/badge/V%C3%8DDEO-VGA%20320x240-0369a1?style=flat-square&labelColor=202020" />
</p>

<p>
  <img alt="Disciplina MI SD Sistemas Digitais" src="https://img.shields.io/badge/DISCIPLINA-MI%20SD%20%7C%20Sistemas%20Digitais-475569?style=flat-square&labelColor=202020" />
  <img alt="Instituição UEFS" src="https://img.shields.io/badge/INSTITUI%C3%87%C3%83O-UEFS-166534?style=flat-square&labelColor=202020" />
</p>

**[☣️ O Surto](#-1-visão-geral-e-objetivo) · [🔫 Arsenal](#-3-organização-do-software-e-do-hardware) · [🎒 Instalação](#-101-tutorial-para-baixar-compilar-e-executar-o-jogo-na-de1-soc) · [🧪 Testes](#-22-evidências-reproduzíveis-dos-testes-de-fifo-e-timeout)**

</div>

---

> **📓 Diário de campo — PBL03 / MI Sistemas Digitais:** documentação técnica do desenvolvimento, das correções do driver, da modularização e dos testes do **BR-324: Dead End**. O tema visual não substitui as informações exigidas pelo documento avaliativo.

### 🗺️ Mapa de sobrevivência — guia do repositório

| Missão | Seções |
|---|---|
| ☣️ Conhecer o jogo, a mecânica e as waves | **1–9** |
| 🎒 Baixar, transferir por SSH, compilar e jogar | **10 e 10.1** |
| 🛠️ Ver os bugs e as correções do driver | **12–13** |
| 🧩 Entender a modularização | **16–17** |
| 📋 Conferir os requisitos do PBL03 | **19–20** |
| 🧪 Reproduzir os testbenches e ver os prints | **22** |

> **⚠️ Situação dos testes:** os resultados em simulação, os relatos de testes na placa e as validações pendentes são diferenciados ao longo deste README. O teste de timeout simula o algoritmo, **não executa o Assembly ARM real**.

**Hardware:** DE1-SoC (ARM/Linux + FPGA) · **Resolução:** 320 × 240 pixels · **Projeto:** Problema 3 (2026.2).

**Versão funcional de referência:** GAME OVER com pontuação, incluindo `Quadros(ms)` no debug. A versão modularizada é uma refatoração inicial e requer validação integral na placa. A alteração opcional de textos amarelos **não** faz parte desta versão-base.

**Acelerômetro:** informação mantida em seção separada, conforme esclarecimento do professor.

---

## 🎮 1. Visão geral e objetivo

O projeto é um jogo 2D de ação e sobrevivência, inspirado em jogos de deslocamento lateral, em que o jogador enfrenta ondas de zumbis e um chefe final. A implementação combina um programa em C executado no Linux da DE1-SoC com um coprocessador gráfico implementado em Verilog na FPGA. O processador controla a lógica do jogo e envia comandos gráficos; a FPGA participa da composição da imagem, utilizando sprites, memória gráfica, paleta e primitivas geométricas.

O trabalho evoluiu de uma integração básica de movimentação, entradas e renderização (Problema 2) para um jogo com fluxo completo, progressão, interface, combate, itens, dificuldades, chefe, pontuação persistente e monitoramento de desempenho (Problema 3). Esta documentação descreve o que foi identificado nos arquivos de código e no histórico de desenvolvimento; a comprovação de funcionamento físico depende dos testes registrados pela equipe.

## 🧬 2. Evolução do Problema 2 para o Problema 3

| Área | Evolução implementada/documentada |
|---|---|
| Integração CPU–FPGA | Programa C controla o motor gráfico por funções de driver e finaliza o quadro com `gpu_frame_commit()`; a lógica de troca de buffers está associada ao VBlank. |
| Entrada | Teclado e mouse para movimentação, pulo, mira, tiro, menus e pausa; leitura de entrada encapsulada na camada `platform`. |
| Jogabilidade | Progressão por cinco waves, com quantidade e resistência de inimigos escaláveis. |
| Personagens | Jogador armado, zumbis comuns com animações e chefe final de 48×48 pixels. |
| Combate | Rifle, lançador de granadas desbloqueável, munição finita, recarga, explosões e dano. |
| Consumíveis | Coletas para desbloqueio do lançador, munição das duas armas e recuperação de vida. |
| Interface | Menu, seleção de dificuldade, pausa, avisos de wave, HUD, GAME OVER e VITÓRIA. |
| Progressão e resultados | Sistema de pontos, comparação entre pontuação atual e recorde e TOP 5 em arquivo local. |
| Depuração | Monitor de FPS, tempo médio de quadro, uso global da CPU, memória RSS e estado lógico do jogo. |

**Nota sobre requisitos:** uma documentação antiga mencionava acelerômetro, mas a equipe recebeu esclarecimento de que essa exigência era um erro do enunciado. O projeto documentado usa teclado e mouse; não se afirma implementação de acelerômetro.

## 🧱 3. Organização do software e do hardware

- **Versão monolítica `game.c`:** referência funcional anterior à refatoração, reunindo estados, física, waves, inimigos, Boss, colisões, armas, consumíveis, desenho, pontuação e estatísticas.
- **Versão modularizada (`main.c` e `src/*.c`):** primeira reorganização de manutenção descrita na seção 16; ainda não substitui automaticamente a versão monolítica validada.
- **`telas.h`:** telas estáticas codificadas em RLE, incluindo menu, pausa, vitória e game over. O jogo as envia para o framebuffer quando muda de tela.
- **`platform_linux.c` / `platform.h`:** abstração da entrada do teclado/mouse e sincronização do laço principal. O projeto-base descreve uso de `evdev` com thread de entrada; confirmar no arquivo final antes de declarar a quantidade exata de threads.
- **`gpu_hl.c` / `gpu.h`:** interface de alto nível para sprites, retângulos, triângulos, scroll, framebuffer, paleta e commit.
- **`gpu_driver.s`:** camada de acesso de baixo nível ao hardware (Assembly/MMIO).
- **`motor_sprite.v`:** motor de sprites no FPGA; a versão compatível com os dígitos de 8×8 e os modos de placar deve acompanhar o bitstream utilizado.
- **Arquivos `.mif`:** dados de personagens, tiles e paleta utilizados na síntese do hardware. Seus índices devem ser compatíveis com os valores referenciados no código C.
- **`ranking.txt`:** criado/atualizado em tempo de execução para armazenar as cinco maiores pontuações.

### Fluxo simplificado

1. A camada de plataforma coleta os comandos do jogador.
2. `update()` processa o estado atual, movimento, combate, colisões, inimigos e progressão.
3. `draw()` seleciona a tela apropriada e atualiza os objetos gráficos.
4. `gpu_frame_commit()` indica que o quadro está pronto para apresentação no hardware.
5. No modo debug, o programa coleta e imprime estatísticas aproximadamente uma vez por segundo.

## 🕹️ 4. Dinâmica do jogo

O jogo possui os estados `MENU`, `PLAYING`, `PAUSED`, `GAME_OVER`, `VICTORY` e `EXIT_GAME`.

- **MENU:** permite iniciar uma partida, alternar a dificuldade e sair.
- **PLAYING:** movimentação, tiro, coleta de itens e enfrentamento de inimigos.
- **PAUSED:** interrompe a simulação e oferece continuar, reiniciar ou retornar ao menu.
- **GAME_OVER:** exibido após derrota, com pontuação da partida, melhor pontuação e botões para tentar novamente ou voltar ao menu.
- **VICTORY:** exibido após concluir a quinta wave e derrotar o chefe, com o mesmo comparativo e opções de nova partida/menu.

A câmera acompanha o avanço do personagem e o cenário utiliza scroll horizontal. Na wave do chefe, o código define uma arena fechada, restringindo a saída do jogador enquanto a batalha estiver ativa.

### Controles

| Entrada | Ação |
|---|---|
| `A` / `D` ou setas | Andar para esquerda/direita |
| `W` ou espaço | Pular |
| Mouse esquerdo | Atirar na direção do cursor |
| `R` | Recarregar |
| `1` / `2` | Selecionar rifle / lançador (quando desbloqueado) |
| `P` | Pausar/retomar |
| `F5` | Reiniciar |
| Setas, `Enter` e clique | Navegação e seleção nos menus |

O personagem ajusta a direção conforme a movimentação e a posição do cursor ao atirar. A lógica utiliza espelhamento horizontal (`hflip`) em vez de manter sprites separados para cada direção.

## 🧟 5. Waves, dificuldades e inimigos

Há **cinco waves**: as quatro primeiras são compostas por zumbis comuns e a quinta apresenta o Boss. Entre ondas, o código prevê intervalo de 150 quadros (aproximadamente 2,5 segundos a 60 FPS), e o aviso de wave dura 120 quadros (aproximadamente 2 segundos).

| Dificuldade | Zumbis nas waves 1 / 2 / 3 / 4 | Velocidade base | Vida base do zumbi | Vida do Boss |
|---|---|---:|---:|---:|
| Fácil | 4 / 6 / 8 / 10 | 0,40 px/quadro | 1 | 5 |
| Médio | 5 / 8 / 11 / 14 | 0,55 px/quadro | 1 | 8 |
| Difícil | 6 / 10 / 14 / 18 | 0,70 px/quadro | 2 | 12 |

A vida dos zumbis comuns aumenta com o número da wave (`vida_base + wave − 1`). A dificuldade também altera o intervalo de aparecimento e o tempo de recuperação após ataques. A dificuldade inicial é **Fácil**.

### Zumbis comuns

Possuem estados de movimento e ataque, com animações de caminhada, ataque e morte. Avançam em direção ao jogador, podem causar dano por proximidade e ocupam slots da OAM. O código reserva até oito posições para inimigos comuns simultaneamente; isso não significa que a quantidade total por wave seja limitada a oito, pois os inimigos podem aparecer em sequência.

### Boss da wave 5

O chefe ocupa **48×48 pixels**, composto por uma grade **3×3 de sprites de 16×16** (nove partes). Há três conjuntos gráficos principais: parado/caminhada, corrida/dash e ataque. A lógica contempla aproximação, dash, ataque e recuperação/cooldown (`Z_WALK`, `Z_DASH`, `Z_ATTACK`, `Z_COOL`).

Parâmetros identificados no código: deslocamento lento de 0,35 px/quadro; dash de 3,5 px/quadro; disparo do dash em faixa de distância configurada de 50 a 120 pixels; duração máxima de 30 quadros; cooldown de dash de 90 quadros; alcance de ataque de 25 pixels. A orientação do Boss e a posição de suas nove partes devem ser espelhadas conjuntamente.

## 🔫 6. Armas, munição, vida e consumíveis

O jogador possui **três vidas**, representadas no HUD por corações simplificados com primitivas geométricas. A invulnerabilidade temporária após receber dano é usada para evitar perdas repetidas imediatas.

| Recurso | Implementação |
|---|---|
| Rifle | Arma inicial, carregador de 12 tiros, reserva máxima de 120 |
| Lançador de granadas | Desbloqueado ao coletar o item correspondente; carregador de 3, reserva máxima de 18 |
| Granada | Projétil com explosão em área; raio configurado de 35 pixels e dano configurado de 3 |
| Recarga | Ação por tecla, com tempo de recarga definido na lógica |
| Consumível de rifle | Reabastece munição do rifle |
| Consumível de granada | Reabastece munição do lançador |
| Consumível de remédio | Recupera uma vida, respeitando o máximo de três |
| Consumível de lançador | Habilita o uso da segunda arma |

O código mantém até **três pickups ativos** simultaneamente, com intervalo de geração configurado em 300 quadros. Os consumíveis usam imagens pequenas de **8×8 pixels**. O HUD inclui arma equipada e contagem de munição com dígitos gráficos, evitando zeros desnecessários à esquerda.

## 🖼️ 7. Interface gráfica e otimizações

A interface foi ampliada com menu inicial, dificuldade visualmente indicada por cores, tela de pausa, avisos de wave, informações de vida/munição, SCORE durante a partida e telas finais. As telas estáticas são armazenadas em formato **RLE**, reduzindo a necessidade de desenhar letras por primitivas a cada quadro.

O motor trabalha com **32 slots de sprites** por banco de OAM. O código procura reutilizar esses slots e limpar os objetos gráficos a cada quadro para evitar resíduos visuais e flicker. O Boss utiliza nove slots; a presença de múltiplos inimigos, HUD, itens e projéteis exige controle do orçamento de sprites. Alguns dígitos do HUD e das telas finais usam o modo de **8×8 pixels** compatível com a versão do motor de sprites utilizada.

O projeto usa o mecanismo de commit de quadro e troca de buffer no intervalo vertical (VBlank), conforme a integração documentada, para reduzir a exibição de atualizações parciais. Isso não equivale, por si só, a uma garantia de ausência total de flicker em qualquer configuração.

## 🏆 8. Sistema de pontuação e ranking

| Evento | Pontos |
|---|---:|
| Eliminar zumbi comum | +10 |
| Concluir uma wave | +50 |
| Eliminar o Boss | +100 |

Cada bônus de wave é concedido uma única vez por partida. A pontuação reinicia ao iniciar uma nova partida. Ao chegar a **GAME OVER** ou **VICTORY**, o programa salva o resultado e atualiza o **TOP 5** no arquivo `ranking.txt`, em ordem decrescente. O arquivo contém **apenas números**, sem nomes. O programa também imprime o ranking no terminal após salvar.

As telas de **VITÓRIA** e **GAME OVER** mostram **SUA PONTUAÇÃO** e **MELHOR PONTUAÇÃO**. Os números são desenhados com sprites de 8×8; o código limita a exibição das telas finais a cinco dígitos, enquanto o valor completo continua armazenado como inteiro no ranking. O SCORE durante o jogo possui um caminho de apresentação próprio no motor gráfico.

**Atenção:** `ranking.txt` usa caminho relativo ao diretório de execução. Para preservar o histórico, execute o jogo sempre na pasta esperada ou copie o arquivo junto com a entrega quando for apropriado.

## 📊 9. Estatísticas e monitoramento pelo terminal

Execute o programa com `--debug` para imprimir uma linha de diagnóstico aproximadamente a cada segundo:

```text
[DEBUG] FPS=60.0 CPU(total)=0.5% RSS=1304KB wave=5/5 inimigos=0 sprites(estim.)=4/32 boss_hp=-1 boss_estado=-1 Quadros(ms)=16.67 estado_jogo=4 FPGA=GPU_inicializada_sem_telemetria
```

**Os números acima são ilustrativos, não resultados de benchmark.**

| Campo | Significado / limite de interpretação |
|---|---|
| `FPS` | Quadros processados por segundo, medidos na janela de amostragem |
| `CPU(total)` | Uso **global** de CPU do Linux, obtido de contadores do sistema; não é uso exclusivo do processo do jogo |
| `RSS` | Memória residente do processo, em KB |
| `wave` | Wave atual / total de cinco |
| `inimigos` | Inimigos ativos na lógica |
| `sprites(estim.)` | Estimativa de ocupação de sprites sobre o limite de 32; **não** é contador lido do FPGA |
| `boss_hp` | Vida do Boss; `-1` quando não há Boss ativo |
| `boss_estado` | Estado interno do Boss; `-1` quando ausente |
| `Quadros(ms)` | Tempo **médio** por quadro, calculado por `1000 / FPS`; inclui esperas e não mede somente o processamento gráfico |
| `estado_jogo` | Código do estado: `0` menu, `1` jogando, `2` pausado, `3` game over, `4` vitória, `5` saída |
| `FPGA=GPU_inicializada_sem_telemetria` | GPU inicializada, mas **sem leitura de telemetria interna da FPGA** |

A versão-base substituiu o campo de terminal `pickups=N` por `Quadros(ms)=...`, sem remover a lógica dos pickups. A contagem de itens ainda contribui internamente para a estimativa de sprites.

### Como interpretar os tempos

A 60 FPS, cada quadro equivale a cerca de **16,67 ms**; a 30 FPS, cerca de **33,33 ms**. Essa relação mede a cadência observada do laço do jogo. Para avaliar tempo de execução de comandos na FPGA, seria necessário acrescentar instrumentação de hardware ou telemetria apropriada; o campo atual **não comprova latência da FPGA**.

## 💻 10. Compilação e execução

**Pré-requisitos:** DE1-SoC com Linux funcional; bitstream FPGA compatível carregado; arquivos `.mif`/paleta coerentes com a versão do motor; toolchain C/Assembly ARM; permissões de acesso aos dispositivos gráficos e de entrada.

Na DE1-SoC, a documentação do projeto-base indica:

```bash
make CC=gcc
./jogo
./jogo --debug
```

Se o ambiente exigir privilégios para `/dev/mem` ou `/dev/input/event*`, execute com as permissões adequadas (por exemplo, `sudo ./jogo --debug`). Para compilação cruzada em outra máquina, utilizar toolchain ARM compatível e o Makefile do projeto. **Não** tentar compilar `gpu_driver.s` para x86 como se fosse código nativo.

Para recompilar após alterações no C, normalmente basta executar `make clean && make`. Alterações em `motor_sprite.v`, paletas ou `.mif` podem exigir **nova compilação no Quartus e reprogramação da FPGA**.

## 10.1. Tutorial para baixar, compilar e executar o jogo (DE1-SoC)

Este procedimento se destina a quem recebe o repositório pela primeira vez. **O jogo não roda como aplicativo gráfico comum de Windows ou Linux x86:** o executável é destinado ao processador **ARM da DE1-SoC**, com Linux e coprocessador gráfico configurado na FPGA. É necessário conectar teclado, mouse e monitor VGA à plataforma conforme a montagem utilizada pelo grupo.

### A. Obter os arquivos

**Opção 1 — GitHub:** na página do repositório do grupo, clique em **Code → Download ZIP**, transfira o arquivo para a DE1-SoC e extraia-o. Se o Git estiver instalado na placa e o endereço do repositório for conhecido, também é possível usar:

```bash
git clone URL_DO_REPOSITORIO
cd NOME_DA_PASTA_CLONADA
```

Substitua os campos em maiúsculas pelo endereço e pelo nome **reais** do repositório. Não existe um endereço GitHub novo definido neste documento.

**Opção 2 — pacote ZIP:** copie o ZIP do projeto para a placa (por pendrive, rede ou outro meio disponível) e, na pasta em que o arquivo foi colocado, execute:

```bash
unzip NOME_DO_ARQUIVO.zip
cd NOME_DA_PASTA_EXTRAIDA
```

Caso `unzip` não esteja instalado, extraia o pacote no computador antes de transferi-lo. A estrutura da pasta extraída pode variar conforme o método de distribuição.

### A.1. Fluxo utilizado pelo grupo: acessar a placa por SSH

Durante o desenvolvimento, o grupo trabalhou **remotamente no Linux da DE1-SoC por SSH**: os arquivos eram enviados à placa, a compilação era feita **no ARM da placa** e o executável era iniciado pelo terminal remoto. O SSH serve para acessar o terminal; **a imagem do jogo aparece no monitor VGA conectado à DE1-SoC**, não na janela SSH.

**Pré-requisitos:** computador e DE1-SoC com conectividade de rede, serviço SSH ativo na placa, usuário e endereço IP da placa conhecidos. Os valores exatos de usuário/IP e o caminho de trabalho da equipe **não foram preservados nesta documentação**; portanto, substitua os campos abaixo pelos valores reais, sem copiar literalmente os exemplos.

No terminal do **computador**, descubra o endereço da placa com a equipe ou consulte a configuração de rede da DE1-SoC. Depois, conecte-se:

```bash
ssh USUARIO_DA_PLACA@IP_DA_PLACA
```

Quando solicitado, informe a senha do **usuário da placa**. A primeira conexão pode solicitar a confirmação da chave do servidor; confira a identidade da placa antes de aceitar.

**Transferência por SCP — executar no terminal do computador, fora da sessão SSH:** entre na pasta que contém o projeto e envie o diretório do driver modularizado:

```bash
scp -r driver USUARIO_DA_PLACA@IP_DA_PLACA:~/
```

Esse comando cria ou atualiza os arquivos transferidos em `~/driver` na placa. Para enviar o **projeto inteiro** (incluindo documentação e outros diretórios), a partir da pasta que contém o diretório do projeto, utilize:

```bash
scp -r NOME_DA_PASTA_DO_PROJETO USUARIO_DA_PLACA@IP_DA_PLACA:~/
```

> **Cuidado:** `scp -r` para uma pasta que já existe pode mesclar arquivos com versões antigas. Para uma entrega reproduzível, prefira uma pasta de destino nova ou confira os arquivos com `ls` antes de compilar. O `scp` transfere arquivos; ele não programa a FPGA.

Após a transferência, conecte-se via SSH (se ainda não estiver conectado) e, **agora no terminal remoto da placa**, execute:

```bash
cd ~/driver
ls Makefile
make clean
make CC=gcc
./jogo --debug
```

Se você enviou o projeto completo, o caminho pode ser `~/NOME_DA_PASTA_DO_PROJETO/driver` em vez de `~/driver`. Confira com `pwd` e `ls` antes de executar o `make`. Caso sejam necessários privilégios para os periféricos, utilize `sudo ./jogo --debug`, conforme as permissões configuradas na placa.

**Alternativa via Git:** após entrar por SSH, é possível executar `git clone URL_REAL_DO_REPOSITORIO` na placa, desde que ela tenha Git e acesso à rede. Nesse caso, siga as etapas B–D a partir da pasta clonada, sem precisar de SCP.

**Resumo do local de execução:** `ssh` e `scp` são iniciados no computador; `make` e `./jogo` rodam no terminal da **DE1-SoC**. Antes de iniciar o executável, a FPGA precisa estar programada com o bitstream compatível.

### B. Localizar a pasta de compilação

Na **primeira versão modularizada entregue**, os arquivos de compilação estão dentro de `driver/`:

```text
projeto/
└── driver/
    ├── Makefile
    ├── main.c
    ├── src/
    │   ├── game_state.c
    │   ├── game_update.c
    │   ├── game_render.c
    │   ├── weapons.c
    │   └── ...
    ├── gpu_driver.s
    ├── gpu_hl.c
    ├── platform_linux.c
    ├── gpu.h
    ├── platform.h
    └── telas.h
```

A partir da raiz extraída, entre na pasta que contém o `Makefile`:

```bash
cd driver
ls
```

**Atenção:** se o repositório final tiver sido reorganizado e o `Makefile` estiver na raiz, execute os comandos **na raiz**, sem `cd driver`. Use `pwd` e `ls Makefile` para confirmar onde você está. **Não execute `make` dentro de `src/` e não compile os arquivos `src/*.c` separadamente:** nessa refatoração, eles são incluídos pelo `main.c` e compilados como uma única unidade.

### C. Preparar a FPGA e compilar na placa

Antes de iniciar o jogo, programe a FPGA com o **projeto Quartus/bitstream correspondente à versão entregue**, incluindo os arquivos MIF, a paleta e os recursos gráficos compatíveis. A programação da FPGA depende do fluxo usado pelo grupo; **não há, nos arquivos verificados, um comando universal de gravação ou nome definitivo de bitstream que possa ser indicado com segurança**. O responsável pela entrega deve informar esse procedimento e o arquivo correto no repositório.

No terminal Linux da **DE1-SoC**, já dentro da pasta do `Makefile`:

```bash
make clean
make CC=gcc
```

Se a compilação terminar sem erros, será criado o executável `jogo`. Para confirmar:

```bash
ls -l jogo
```

> **Computador pessoal:** o Assembly `gpu_driver.s` usa a arquitetura ARM; não execute `make CC=gcc` com GCC x86 esperando gerar um jogo para Windows ou PC comum. Uma compilação cruzada exige toolchain ARM compatível, por exemplo `make CC=arm-linux-gnueabihf-gcc`, e **não substitui** a execução na placa.

### D. Executar o jogo

Na mesma pasta em que o executável foi criado:

```bash
./jogo
```

Para acompanhar FPS, uso de CPU, memória e `Quadros(ms)`:

```bash
./jogo --debug
```

Se aparecer **`Permission denied`** por falta de permissão de execução, verifique o arquivo e use `chmod +x jogo` quando apropriado. Se o programa não conseguir abrir `/dev/mem` ou `/dev/input/event*` por falta de permissão, a configuração da placa pode exigir:

```bash
sudo ./jogo --debug
```

Use privilégios elevados somente na DE1-SoC de teste, quando necessários, e não como solução genérica para qualquer erro.

### E. Controles básicos

| Comando | Ação |
|---|---|
| `A` / `D` | Movimentar para esquerda/direita |
| `W` | Pular |
| Mouse (botão esquerdo) | Atirar na direção da mira |
| `R` | Recarregar a arma |
| `1` / `2` | Selecionar rifle / lança-granadas (após desbloqueio) |
| `P` | Pausar/retomar |
| `F5` | Reiniciar |
| `Enter` | Confirmar seleção no menu |

### F. Recompilar depois de uma alteração

Se modificar o código C e mantiver a mesma interface gráfica e os mesmos recursos da FPGA:

```bash
make clean
make CC=gcc
./jogo --debug
```

Se modificar arquivos **Verilog, MIF, paleta ou a interface de hardware**, pode ser necessário recompilar o projeto no Quartus e reprogramar a FPGA antes de executar o jogo.

### G. Solução de problemas frequentes

| Sintoma | O que verificar |
|---|---|
| `make: No targets specified` ou `No makefile found` | Execute `pwd` e `ls Makefile`; entre na pasta que contém o Makefile. |
| `No such file or directory` ao executar `./jogo` | Confirme que a compilação terminou e que `ls -l jogo` mostra o binário; verifique também a arquitetura do executável. |
| Erro de Assembly/instrução desconhecida | Confirme que está compilando para **ARM**, não x86. |
| `Permission denied` em `/dev/mem` ou `/dev/input` | Confira as permissões e os dispositivos; use `sudo` apenas se necessário. |
| Jogo inicia, mas não aparece imagem no VGA | Verifique conexão VGA, FPGA programada e correspondência entre bitstream, MIFs e software. |
| Teclado ou mouse não respondem | Confira conexão USB, presença de `/dev/input/event*` e permissões de leitura. |
| Sprites ou cores incorretos | Verifique se os arquivos MIF/paleta pertencem à mesma versão do código e do bitstream. |

### H. Como registrar a reprodução para a avaliação

Guarde o comando de compilação e seu resultado, a versão do projeto Quartus programada, um registro da execução `./jogo --debug`, fotos do monitor VGA e os resultados dos testes de teclado/mouse. **A modularização ainda requer teste de regressão na placa**: não se deve presumir que o resultado da versão monolítica comprova automaticamente a nova organização.

---

## 🧪 11. Testes e evidências recomendadas para a entrega

| Teste | Evidência recomendada |
|---|---|
| Inicialização | Foto/vídeo do menu e inicialização sem erro |
| Controles | Vídeo de movimento, pulo, mira e disparo |
| Dificuldades | Registro de seleção e diferença no comportamento dos inimigos |
| Waves | Vídeo/prints da progressão e da quinta wave |
| Boss | Registro da montagem visual, movimentação, dash, ataque e derrota |
| Armas e pickups | Coleta, desbloqueio, troca de arma, munição e recuperação de vida |
| Pausa e telas finais | Menu de pausa, GAME OVER e VITÓRIA com botões funcionais |
| Pontuação | Valores antes/depois de eliminações e conclusão de wave |
| Persistência | Conteúdo do `ranking.txt` após partidas distintas |
| Desempenho | Captura real do terminal com `./jogo --debug` |
| Integração | Registro do bitstream, arquivos `.mif` e revisão dos fontes efetivamente usados na placa |

**Situação das metas:** os recursos acima foram identificados na versão-base do código e nas iterações documentadas. A entrega deve anexar evidências de execução para marcar como *validado em hardware* cada item efetivamente testado. Não há, neste README, afirmação de que todas as combinações de dificuldade, arma, onda e tela foram verificadas fisicamente.

## 🐛 12. Histórico de falhas, diagnóstico e correções do driver e do RTL

A integração entre o driver ARM, o decodificador de comandos e os módulos Verilog exigiu correções de protocolo, endereçamento, transparência e sincronização. A tabela resume **falhas registradas** no documento técnico `ALTERACOES.md`; não se trata de hipóteses criadas a partir da versão final.

| Identificador | Sintoma / resultado inicial | Causa identificada | Correção realizada | Evidência e ressalva |
|---|---|---|---|---|
| B1 | Sprites e retângulos apareciam com Y dobrado; zumbis flutuavam, botões e barra de munição ficavam deslocados; clique em START falhava | O driver PBL03 empacotava coordenadas com deslocamento `lsl #10`, mas o decodificador esperava X em 9 bits e Y em `[16:9]` | Ajustadas `gpu_drv_bg_scroll`, `gpu_drv_spr_pos`, `gpu_drv_rect_p0` e `gpu_drv_rect_p1` para X de 9 bits, Y de 8 bits e deslocamento `lsl #9` | Empacotamento comparado com o driver de referência `Drive_Integrado`; o registro não traz captura de teste físico isolado de B1 |
| B2 | Regiões transparentes de um sprite ocultavam outro; zumbis desapareciam atrás do jogador | Seleção por caixa delimitadora 16×16 sem verificar transparência do texel | `motor_sprite.v` passou a examinar até dois sprites candidatos e escolher o primeiro texel não transparente; conectada a segunda porta da ROM em `ghrd_top.v`, com latência configurada em `rom_memoria2.v` | `tb_sprite.v`: **falha original**, 64/256 pixels ocultos; **correção aprovada**, 0 |
| B3 | Sprite com X negativo desaparecia ao cruzar a borda | Campo X interpretado como valor sem sinal | Valores 448–511 passam a representar X de −64 a −1 | `tb_sprite.v`: **falha original**, 176 pixels ausentes; **correção aprovada**, 0 |
| B4 | Risco de travamento ao encher a FIFO | `gpu_write_cmd` sem limite de espera | Reintroduzido `POLL_TIMEOUT=0x100000`, com retorno de erro −1 em caso de esgotamento | Correção registrada no Assembly; sem resultado isolado de teste físico de FIFO cheia |

**Limitações conhecidas da correção de sprites:** a busca por transparência considera os dois primeiros candidatos; se ambos forem transparentes e houver um terceiro atrás, ele poderá não aparecer. A interpretação de X negativo é limitada a −64 até −1.

### 12.1 Evidências visuais — antes dos ajustes e resultado esperado após correção

As duas imagens abaixo documentam a diferença visual associada ao **erro B1 de empacotamento de coordenadas X/Y**. Em cada comparação, o painel **à esquerda** está identificado como **“Driver PBL03 (atual)”**, mostrando o comportamento com bugs, e o painel **à direita** como **“Esperado (empacotamento do RTL)”**, mostrando a disposição correta esperada após o ajuste. Portanto, são **comparações de diagnóstico e referência visual**, e não capturas que, sozinhas, comprovem a execução da versão corrigida na DE1-SoC.

**Antes e depois — retângulos e elementos da interface:** antes, o retângulo cinza aparece no alto da tela e o amarelo na parte inferior, fora das posições pretendidas; na referência corrigida, os retângulos aparecem em posições alinhadas ao cenário.

![Comparação do posicionamento dos retângulos antes da correção e resultado esperado após o ajuste do driver](docs/evidencias/comparacao_menu.png)

*Figura 3 — À esquerda, renderização com bugs no driver PBL03; à direita, posicionamento esperado com empacotamento compatível com o RTL.*

**Antes e depois — personagens e HUD:** antes, o jogador e os zumbis aparecem suspensos acima do chão e a barra amarela está deslocada; na referência corrigida, os personagens estão sobre o piso e os elementos do HUD ocupam as posições previstas.

![Comparação da renderização dos personagens e HUD antes da correção e resultado esperado após o ajuste do driver](docs/evidencias/comparacao_jogo.png)

*Figura 4 — À esquerda, personagens e HUD com coordenadas incorretas; à direita, resultado visual esperado após a correção do empacotamento X/Y.*

**Correção associada:** conforme o histórico B1, as rotinas `gpu_drv_bg_scroll`, `gpu_drv_spr_pos`, `gpu_drv_rect_p0` e `gpu_drv_rect_p1` foram ajustadas para codificar X em 9 bits e Y em 8 bits, deslocando Y em 9 posições (`lsl #9`) em vez de 10.

### Sincronização e ajustes adicionais R1–R5

| Ajuste | Problema enfrentado | Solução implementada | Verificação registrada |
|---|---|---|---|
| R1 — travessia 50 MHz → 25 MHz | Comandos atravessavam domínios de clock e precisavam de controle de fluxo | `async_fifo.v` (72 bits, 16 posições, ponteiros Gray, sincronizadores), `cmd_bridge.v`, sinais `cmd_valid`, `cmd_payload` e `cmd_ready` no decodificador e no `gpu_top.v`; espera quando FIFO cheia | `tb_async_fifo.v` e `tb_mvp.v` |
| R2 — latência das camadas | Polígono, sprite e fundo chegavam ao compositor em ciclos diferentes | Atrasos de alinhamento no `ghrd_top.v`: polígono +2 ciclos, sprite +1 ciclo, fundo como referência | `tb_latency.v`: latências medidas de 0, 1 e 2 ciclos, respectivamente, **com modelos de RAM** |
| R3 — primitivas durante o quadro | Retângulos e triângulos precisavam evitar atualizações visíveis durante a varredura | `rasterizador_poligonos.v` com bancos alternados, 4 retângulos e 4 triângulos por banco | `tb_raster_bank.v` registrado |
| R4 — apresentação de quadros | Trocar o banco durante a varredura poderia causar artefatos e flicker | `frame_bank.v`: `gpu_frame_commit()` solicita troca, efetivada somente no próximo VBlank | Teste de integração registrado com **400 quadros** e commit em cada quadro |
| R5 — tilemap em dois bancos | O cenário precisava permanecer coerente com a troca de buffers | `background_renderer.v` com bit de banco e porta de escrita; `tilemap_back.mif` com cópia nos dois bancos; escrita de tile em ambos | `tb_bg_bank.v` registrado |

A ISA foi estendida com os comandos **engine 6, registrador 0** (escrita de tile) e **engine 6, registrador 1** (commit de quadro). No software foram adicionadas as interfaces `gpu_drv_tile_write`, `gpu_drv_frame_commit`, `gpu_tile` e `gpu_frame_commit`; o jogo passou a solicitar o commit após `draw()`. No Assembly, a extração de endereço de tile foi implementada com `ubfx` porque a máscara imediata pretendida não era codificável diretamente na instrução ARM usada.

O registro de engenharia também menciona a atualização de `gpu_top_hw.tcl` e a necessidade de regenerar `soc_system.qsys` no Platform Designer, incluir novos arquivos Verilog no Quartus e conferir o `.mif` carregado.

## 🔬 13. Testbenches, testes de carga e resultados

### 13.1 Matriz de testes documentados

| Teste | Objetivo | Resultado registrado | Ambiente / interpretação |
|---|---|---|---|
| `tb_sprite.v` — módulo original | Verificar sobreposição/transparência | **FALHOU:** 64 de 256 pixels escondidos | Simulação com ROM comportamental |
| `tb_sprite.v` — módulo corrigido | Verificar transparência | **PASSOU:** 0 pixels escondidos nos casos ensaiados | Simulação; não cobre todos os cenários de 3+ sprites |
| `tb_sprite.v` — X negativo original | Verificar sprite parcialmente fora da tela | **FALHOU:** 176 pixels faltantes | Simulação |
| `tb_sprite.v` — X negativo corrigido | Verificar recorte na borda | **PASSOU:** 0 pixels faltantes | Simulação |
| `tb_sprite.v` — mapeamento de texel e flip | Verificar índices e espelhamento | **PASSOU** nas versões original e corrigida | Regressão citada no histórico técnico |
| `tb_async_fifo.v` | Verificar transmissão e back-pressure | **PASSOU:** 300 itens sem perda; 252 ciclos de FIFO cheia | Simulação |
| `tb_mvp.v` | Verificar tipos de payload, ordem e stall com `cmd_ready=0` | **PASSOU**, conforme registro dos testes | Simulação do decodificador |
| `tb_latency.v` | Medir latência de cada camada | **MEDIDO:** polígono 0, sprite 1, fundo 2 ciclos | Modelo de RAM, não IP real Quartus |
| `tb_raster_bank.v` | Verificar bancos de retângulos e triângulos | sem contagens ou log individual | ----- |
| `tb_bg_bank.v` | Verificar bancos e escrita do fundo | sem contagens ou log individual  | ----- |
| Integração de `frame_bank` | Verificar commit sincronizado | **PASSOU no registro:** 400 quadros com commit por quadro | Teste de integração em simulação |
| `PBL03_Testes_Flicker.zip` / `test_render` | Contar chamadas gráficas sob diferentes cargas | **EXECUTOU:** cenários de 1, 2, 4 e 8 zumbis, além de scroll e tiro | Instrumentação em host; não mede transações MMIO nem flicker na VGA |

### 13.2 Diagnóstico de carga e flicker

O pacote `PBL03_Testes_Flicker.zip` inclui `novo_drive/test_render.c`, `run_tests.sh`, `README_TESTES.md` e `resultados.txt`. O teste substitui chamadas gráficas por contadores no computador Linux, **sem produzir imagem VGA**. O log registra seis cenários:

| Cenário | Sprites programados | Sprites ativos | Retângulos | Triângulos | Chamadas por quadro | Estimativa de primitivas |
|---|---:|---:|---:|---:|---:|---:|
| 1 jogador | 10 | 1 | 4 | 4 | 19 | 77 |
| 1 zumbi | 10 | 2 | 4 | 4 | 19 | 77 |
| 2 zumbis | 10 | 3 | 4 | 4 | 19 | 77 |
| 4 zumbis | 10 | 5 | 4 | 4 | 19 | 77 |
| 8 zumbis | 10 | 9 | 4 | 4 | 19 | 77 |
| 8 zumbis + scroll + tiro | 10 | 10 | 4 | 4 | 19 | 77 |

O resultado mostra que a rotina reescrevia os slots gráficos por quadro, mesmo quando a quantidade de sprites ativos mudava. O plano de ensaio físico recomendava testar `MAX_ZOMBIES=1`, `2`, `4` e `8`, caminhando, pulando, atirando, recarregando e observando scroll.

### 13.3 Erros de construção e resolução — síntese

1. **Coordenadas erradas no driver:** corrigido o layout de bits de X/Y, alinhando comandos C/Assembly ao decodificador Verilog.
2. **Transparência incorreta:** adicionada consulta ao texel antes de definir qual sprite fica visível.
3. **Recorte de sprites na borda:** introduzida interpretação de X negativo no intervalo suportado.
4. **Possível espera infinita por FIFO:** acrescentado timeout no envio de comandos.
5. **Risco de comandos perdidos entre clocks:** introduzidos FIFO assíncrona e handshake com back-pressure.
6. **Camadas desalinhadas:** compensadas as latências distintas do pipeline gráfico.
7. **Atualizações visíveis no meio do quadro:** incorporados bancos duplos e commit no VBlank.
8. **Compatibilidade dos arquivos do jogo:** versões de `game.c`, driver, `motor_sprite.v`, `.mif` e paleta precisam ser mantidas em conjunto; o `game.c` defeituoso encontrado anteriormente na pasta `Drive Integrado` que foi descartado, em vez de usado como base de integração.

## ⚠️ 14. Limitações e cuidados técnicos

1. **Orçamento gráfico:** até 32 sprites por banco; cenas densas exigem cuidado com alocação e atualização de OAM.
2. **Compatibilidade de versões:** `game.c`, `motor_sprite.v`, `.mif` e paleta precisam corresponder ao mesmo conjunto de índices e modos gráficos.
3. **Medições:** FPS e `Quadros(ms)` são medidas do laço do software; a mensagem do debug informa explicitamente ausência de telemetria interna da FPGA.
4. **Ranking:** depende de permissão de escrita e do diretório de execução; caso a escrita falhe, o programa informa erro no terminal.
5. **Fontes e telas:** textos estáticos são incorporados às imagens RLE; alterações visuais podem exigir regeneração de `telas.h`.
6. **Escopo da versão:** o pacote opcional de **pontuações amarelas** não faz parte da versão oficial descrita aqui.

## 🧩 15. Modularização do código C — evolução da manutenção

Após a implementação das funcionalidades do Problema 3, o `game.c` cresceu e passou a concentrar a lógica do jogo, a renderização, o ranking e o monitoramento. Foi criada uma **versão modularizada** , para facilitar a localização e manutenção das rotinas sem introduzir mudanças deliberadas na jogabilidade.

| Arquivo da versão modularizada | Responsabilidade |
|---|---|
| `main.c` (raiz) | Reúne os módulos e serve como ponto de compilação. |
| `src/main.c` | Inicialização, laço principal e finalização/commit de quadro. |
| `src/game_state.c` | Constantes, tipos, dados das waves e estado compartilhado. |
| `src/game_update.c` | Atualização do jogador, zumbis, Boss, waves, física e colisões. |
| `src/game_render.c` | Desenho da partida, sprites e HUD. |
| `src/screens_input.c` | Navegação das telas e menus. |
| `src/screens_render.c` | Renderização das telas finais, botões e pontuações. |
| `src/weapons.c` | Disparos, armas e granadas. |
| `src/pickups.c` | Coleta e efeitos dos consumíveis. |
| `src/score.c` | Pontuação e ranking. |
| `src/debug.c` | Informações exibidas no terminal, incluindo `Quadros(ms)`. |
| `src/game_reset.c` | Reinicialização da partida. |
| `src/random.c` | Geração pseudoaleatória. |
| `game_original_backup.c` | Cópia de segurança; não deve ser compilada. |

**Estratégia adotada:** os arquivos `src/*.c` são incluídos pelo `main.c` e compilados como **uma única unidade de tradução**. Isso permite separar o código por responsabilidade preservando o acesso a variáveis e funções `static`, mas **ainda não constitui módulos C independentes** compilados e ligados separadamente. Uma segunda refatoração exigirá interfaces `.h`, definição de propriedade do estado compartilhado e revisão das dependências entre subsistemas.

###Verificar isso!
O `Makefile` foi adaptado à nova organização. O pacote modularizado informa que a **sintaxe C foi verificada**, mas a compilação completa para ARM e a execução na DE1-SoC **ainda precisam ser comprovadas**. Não foram alterados arquivos Verilog ou MIF nessa reorganização. O comportamento esperado é o mesmo da versão de referência; não se deve registrar equivalência funcional como teste aprovado antes da comparação prática.

**Roteiro de regressão recomendado:** comparar, entre a versão monolítica e a modularizada, inicialização da GPU, menus/dificuldade, controles simultâneos, movimento e scroll, armas e munição, coleta, progressão das cinco waves, Boss, pausas, telas GAME OVER/VITÓRIA, ranking persistente e `--debug`; observar flicker, travamentos e tempo de quadro.

### 17 Erros, ajustes e soluções ao longo da integração

- **Limite da ROM de sprites (256 tiles):** para incluir os quatro ícones de consumíveis, foram reaproveitados grupos liberados ao reduzir quadros de animação do lança-granadas e da explosão. Os quadrantes não utilizados ficaram transparentes.
- **Itens provisórios:** inicialmente eram retângulos coloridos; posteriormente passaram a usar sprites com tile e paleta específicos. A simulação visual dessa etapa foi relatada como satisfatória.
- **Composição do Boss:** o personagem maior foi montado a partir de nove sprites 16×16, com espelhamento horizontal e reposicionamento das partes; isso exigiu controle do orçamento de OAM.
- **Interface sem texto dinâmico:** versões iniciais não dispunham de primitiva de texto; menu e telas finais evoluíram para imagens de framebuffer/RLE. O comparativo de pontuações foi adicionado em etapa posterior.
- **Compatibilidade entre ROM, paleta e código:** houve identificação de duas versões de arquivo MIF com pixels divergentes; a integração exige manter um conjunto consistente de assets e código antes de sintetizar.
- **Sobreposição de sprites:** a validação intermediária alerta que o motor tinha limite de comparação de sprites por pixel; a integração foi feita corrigindo a comparação dos sprites pelo seu ID.

### 17.1 Matriz de evidências

| Verificação | Resultado documentado | Ambiente / limite |
|---|---|---|
| Ícones de consumíveis e explosão | **Passou:** simulação visual nas posições e cores esperadas. | Testado da DE1-SOC em laborátorio. |
| ROM e paleta V16 | **Passou:** conferência de 16.384 endereços da ROM e 256 entradas da paleta. | Verificação de estrutura; |
| Arquivos C da integração | **Passou:** `gcc -fsyntax-only` | ------ |
| Consistência entre dois MIFs candidatos | **Alerta/falha de equivalência:** identificados 1.167 bytes de pixels diferentes. | Foi selecionado um conjunto consistente para aquela revisão;|
| Modularização C | **Passou:** verificação sintática informada no README da modularização. | Compilação ARM completa e teste de regressão na placa pendentes. |

### 19. Requisitos funcionais e arquitetura (itens 3.1, 3.2 e 4.3)
**Legenda:** **Implementado/documentado** = código ou arquitetura identificados, sem necessariamente haver teste físico individual; **Parcial / a validar** = há solução, mas falta requisito, medição ou evidência; **Não comprovado** = não foram fornecidos registros suficientes; **Atendido em simulação** = há registro de teste em ambiente simulado, não necessariamente na DE1-SoC.

| Requisito do enunciado | Situação | Evidência, lacuna ou observação |
|---|---|---|
| Aplicação do jogo em C no ARM/HPS sob Linux | **Implementado/documentado; validação física parcial** | Fontes C, driver ARM e binário `jogo` no pacote recebido; testes bem-sucedidos na placa |
| Separação em aplicação C, driver Assembly ARM e coprocessador FPGA | **Implementado/documentado** | `main.c`/`src/*.c` ou `game.c`, `gpu_hl.c`, `gpu_driver.s`, módulos Verilog. A modularização atual compila os `src/*.c` como uma única unidade; isso não elimina a separação entre as três camadas da arquitetura. |
| Abertura e menu inicial | **Implementado/documentado** | Menu com seleção de dificuldade, jogar e sair; |
| Partida, movimentação e eliminação de inimigos | **Implementado/documentado** | Existe no jogo: Jogador, tiros, zumbis, Boss, colisões e cinco waves. |
| Pontuação e progressão de dificuldade | **Implementado/documentado** | Pontuação por eliminação e waves, ranking TOP 5 e três níveis de dificuldade. |
| Pausa e reinício | **Implementado/documentado** | Estados de pausa, retorno ao menu, reinício por F5 e ações das telas. |
| Fim de jogo com pontuação final | **Implementado/documentado** | GAME OVER/VITÓRIA exibem pontuação da partida e melhor pontuação já feita. |
| Máquina de estados | **Implementado/documentado** | MENU, PLAYING, PAUSED, GAME_OVER, VICTORY e EXIT_GAME. |
| Entrada por teclado e mouse USB | **Implementado/documentado; | `platform_linux.c` usa eventos Linux/evdev; comandos de teclado e mouse descritos na seção 4. |
| Cena produzida com tiles, sprites, polígonos e paletas | **Implementado/documentado** | Interfaces `gpu_*`, assets `.mif`, OAM, retângulos/triângulos e framebuffer. |
| Mínimo de **30 atualizações da lógica por segundo** | **Atendido no funcionamento relatado (60 FPS)** | O jogo roda a aproximadamente **60 FPS**, com **16,6 ms por quadro**. Isso supera o mínimo exigido de 30 atualizações/s. |
| Resposta às entradas em **até 100 ms** | **Não comprovado** | Não há medição ponta a ponta entre evento USB e efeito observável; FPS/`Quadros(ms)` não equivalem a latência de entrada. |
| Imagem estável, sem perda de sincronismo | **Implementado** | FIFO, VBlank, bancos duplos e testbenches dão suporte à estabilidade. |

### 19.1 Ambiente de execução e restrições (item 4.1)

| Requisito | Situação | Evidência, lacuna ou observação |
|---|---|---|
| Execução no ARM da DE1-SoC sob Linux | **Implementado/documentado** | Há driver Assembly ARM, fontes C, instruções de execução e binário ARM no pacote; Rodado no Linux da DE1-SOC |
| Fluxo de compilação e instruções de reprodução | **Implementado/documentado** | Seção 10 e `Makefile` explicam `make`;, sequência de programação da FPGA e identificação dos dispositivos de entrada usados. |
| Acesso ao coprocessador exclusivamente via driver MMIO | **Implementado/documentado** | A aplicação usa wrappers `gpu_*`, com baixo nível no `gpu_driver.s`. |
| Sem bibliotecas gráficas de terceiros para gerar a cena | **Implementado/documentado** | Renderização descrita por comandos do coprocessador. |
| Sem desenho pixel a pixel diretamente pela CPU | **Parcial / verificar interpretação da API** | A cena é apresentada pelo coprocessador; há **upload de imagens RLE para o framebuffer via comandos do driver**, carregamento de recurso gráfico feito pela API, não escrita direta em registradores ou framebuffer pela aplicação. |
| Preservação da compatibilidade com a ISA do Problema 2 | **Parcial / a validar** | Foi necessário fazer extensões de ISA (engine 6 e engine 8), havia espaço para realizar caso fosse preciso. |

### 19.2 Driver Assembly ARM (item 4.2)

| Requisito | Situação | Evidência, lacuna ou observação |
|---|---|---|
| API estável acessível em C e conforme convenção ARM | **Implementado/documentado** | `gpu.h`, `gpu_hl.c` e `gpu_driver.s`. |
| Carregamento de paleta, tiles e padrões de sprites | **Implementado** | Recursos `.mif` estão presentes na arquitetura e há comandos de escrita de tile, as operações de carregamento solicitadas são feitas em tempo de execução. |
| Comandos de background, sprites e polígonos | **Implementado/documentado** | Funções de desenho e configuração usadas na aplicação. |
| Controle de quadro e consulta de status | **Parcial / a validar** | `gpu_frame_commit()` implementado; o debug declara `GPU_inicializada_sem_telemetria`, logo a consulta de status/telemetria não está plenamente demonstrada. |
| Sincronização `valid`, `busy`, `done` e tratamento de comandos inválidos | **Parcial / a validar** | FIFO/handshake, timeout e testes de protocolo documentados; falta teste específico de **comandos inválidos** e prova de todos os estados de sincronização no driver final. |
| Documentação de funções, parâmetros, retornos e restrições | **Parcial / a completar** | O README explica a arquitetura e as funções principais, mas ainda falta **referência exaustiva da API** com assinaturas, parâmetros, códigos de erro, limites e precondições. |


**Registro complementar de testes funcionais (DE1-SoC):**

| Caso | Comportamento observado | Resultado |
|---|---|---|
| Tecla não utilizada | Entrada ignorada, sem interferir no jogo | **PASSOU** |
| Várias teclas simultâneas | Jogo continuou respondendo corretamente | **PASSOU** |
| Disparo com munição esgotada | Nenhum disparo; contador não ficou negativo | **PASSOU** |
| Seleção do lança-granadas antes da coleta | Troca de arma impedida | **PASSOU** |

Os quatro resultados são testes de comportamento da **aplicação**, e não testes de comandos malformados enviados diretamente ao driver Assembly ou ao coprocessador.

### 20. Identificação do hardware e ambiente de testes

- **Plataforma:** Terasic **DE1-SoC**, com HPS ARM executando Linux e FPGA para geração de vídeo VGA.
- **Resolução lógica do jogo:** 320 × 240 pixels.
- **Entrada:** teclado e mouse USB, via Linux/evdev.
- **Acesso gráfico:** driver em Assembly ARM e interface C, com comandos MMIO para o coprocessador.
- **Recursos gráficos:** sprites, tiles, polígonos, paleta, framebuffer, bancos duplos e sincronização no VBlank, conforme revisão do projeto.
- **Modelo da FPGA, versão do Quartus, configuração do Platform Designer, versão do kernel Linux e compilador ARM:** Placas e Quartus disponiveis e encontradas no Laboratório - LEDS.

### 20.1 Procedimentos de teste e automação

**Simulações Verilog:** executar os testbenches citados na seção 13 (`tb_sprite.v`, `tb_async_fifo.v`, `tb_mvp.v`, `tb_latency.v`, `tb_raster_bank.v` e `tb_bg_bank.v`) com o simulador e os arquivos RTL da revisão final. Arquivar comando de execução, versão do simulador, log, resultado e forma de onda dos casos com falha. Os registros históricos de aprovação/reprovação estão na seção 13; **não presumir** que todos foram reexecutados após mudanças posteriores.

**Carga de renderização:** o pacote histórico `PBL03_Testes_Flicker.zip` contém `run_tests.sh`, `test_render.c` e `resultados.txt`. O script testa contagem de chamadas gráficas com cargas distintas **em host**, não mede flicker real nem latência de MMIO. Guardar o script e o log correspondente.

**Compilação e execução na placa:** executar `make clean && make CC=gcc` e `./jogo --debug` (ou com permissões apropriadas). Capturar saída de compilação, inicialização, entrada simultânea, partida completa, pausa, reinício, vitória/derrota e ranking. Para a versão modularizada, repetir os mesmos testes como **regressão**.


### 20.2 Desempenho: métricas, interpretação e gargalos

| Métrica exigida | Instrumentação disponível | Situação da medição |
|---|---|---|
| Atualizações de lógica por segundo (mínimo 30) | `FPS` do laço em `--debug` | **60 FPS relatados**, atendendo ao mínimo; |
| Tempo médio por quadro | `Quadros(ms) = 1000/FPS` | **Aproximadamente 16,6 ms a 60 FPS**; valor derivado da taxa de quadros, não latência de comando nem de entrada. |
| Latência de comando do driver/FPGA | Handshake e estruturas de sincronização | **Não instrumentada quantitativamente** |
| Latência de resposta ao teclado/mouse (máximo 100 ms) | Eventos de entrada e loop do jogo | **Não medida ponta a ponta**. |
| Taxa de atualização do vídeo VGA | Temporização gerada pelo hardware | **Não comprovada por medição anexada**; |
| Uso de CPU | `CPU(total)` em `--debug` | **Métrica global do Linux** | uso varia entre 1.5% até no máximo 50% em pico. |
| Uso de memória | `RSS` em `--debug` | Instrumentação existente; Medição é feita pelo --debug e varia consumo de acordo com niveis de aparecimento de itens na tela|

**Gargalos e limitações identificados:** limite de 32 slots de sprites; sobreposição de mais de dois sprites no mesmo pixel em versões documentadas; saturação/espera da FIFO; travessia entre domínios de clock; atualização de primitivas durante a varredura; consistência entre código, paleta e ROM; custo de upload de telas para o framebuffer; necessidade de testar cenários com muitos inimigos e efeitos simultâneos.

**Melhorias possíveis:** telemetria de status e latência de comandos; medir uso de CPU por processo; capturar logs de FPS com estatísticas por wave; instrumentar evento de entrada até apresentação no VGA; ampliar a cobertura de sobreposição de sprites; testes automatizados de regressão na revisão modularizada; 

### 20.3 Pendências para declarar conformidade integral


## 🧪 21. Evidências reproduzíveis — FIFO e modelo de timeout (17/11/2026)

Esta seção reúne os **testes efetivamente executados em casa**, no **ModelSim Intel FPGA Edition 10.5b**, e as capturas da janela *Transcript*. Os arquivos de simulação ficam em [`tests/modelsim/`](tests/modelsim/) e os prints em [`docs/evidencias/`](docs/evidencias/). 

### 21.1 FIFO assíncrona — `tb_fifo_cheia.v`

**Resultado: PASSOU.** A compilação de `async_fifo.v` e `tb_fifo_cheia.v` apresentou **0 erros e 0 avisos**. O Transcript registrou: FIFO cheia após 16 escritas (`wfull=1`); escrita adicional bloqueada; FIFO vazia após 16 leituras; e liberação de espaço. A simulação terminou em **2040 ns**, com `RESULTADO FINAL: PASSOU`. O `$finish` encerrou normalmente o testbench.

![Resultado aprovado do testbench de FIFO cheia no ModelSim](docs/evidencias/fifo_cheia_passou.png)

*Figura 1 — Transcript do ModelSim: teste de capacidade, bloqueio e esvaziamento da FIFO, aprovado em 17/11/2026.*

Reprodução no Transcript do ModelSim, a partir da pasta `tests/modelsim`:

```tcl
vlib work
vlog async_fifo.v tb_fifo_cheia.v
vsim work.tb_fifo_cheia
run -all
```

### 21.2 Modelo comportamental de timeout — `tb_timeout_driver.v`

**Resultado: PASSOU (modelo).** Compilação com **0 erros e 0 avisos**. O Transcript confirma quatro cenários: FIFO livre → envio e retorno `0`; FIFO inicialmente cheia, depois liberada → envio; FIFO permanentemente cheia → retorno `-1` sem escrita; ponte não mapeada → retorno `-1` sem escrita. A simulação terminou em **120 ns**, com `RESULTADO FINAL DO MODELO: PASSOU`.

![Resultado aprovado do modelo de timeout no ModelSim](docs/evidencias/timeout_modelo_passou.png)

*Figura 2 — Transcript do ModelSim: quatro cenários do modelo comportamental de timeout, aprovados em 17/11/2026.*

Reprodução no Transcript do ModelSim, a partir da pasta `tests/modelsim`:

```tcl
quit -sim
vlog tb_timeout_driver.v
vsim work.tb_timeout_driver
run -all
```

**Limite da evidência:** o segundo testbench **não executa instruções Assembly ARM**; simula a lógica de espera/timeout baseada no driver. Logo, a validação do `gpu_driver.s` real, dos retornos da API na DE1-SoC e da interação integrada com a FPGA **continua pendente**. Os tempos de 2040 ns e 120 ns são tempos de simulação, **não latências medidas na placa**.

### 21.3 Arquivos para auditoria e reprodução

| Arquivo | Finalidade |
|---|---|
| `tests/modelsim/async_fifo.v` | RTL utilizado no teste de FIFO cheia |
| `tests/modelsim/tb_fifo_cheia.v` | Estímulos e verificações da FIFO |
| `tests/modelsim/tb_timeout_driver.v` | Modelo de teste da lógica de timeout |
| `tests/modelsim/gpu_write_cmd_REFERENCIA.s.txt` | Trecho de Assembly de referência, **não** executado no ModelSim |
| `tests/modelsim/COMO_TESTAR_FIFO.md` e `COMO_TESTAR_TIMEOUT.md` | Instruções de execução |
| `docs/evidencias/fifo_cheia_passou.png` | Print do teste da FIFO |
| `docs/evidencias/timeout_modelo_passou.png` | Print do teste do modelo de timeout |
| `docs/evidencias/comparacao_menu.png` | Comparação visual de retângulos e posicionamento X/Y (bugs × esperado) |
| `docs/evidencias/comparacao_jogo.png` | Comparação visual dos personagens e HUD (bugs × esperado) |


## 🛠️ 22. Melhorias futuras — evolução do jogo e do projeto

As propostas abaixo são **de melhoria** identificadas a partir da implementação, dos testes e das exigências do PBL03.

### 22.1 Prioridade alta — validação e confiabilidade

| Melhoria proposta | Motivação e ação sugerida | Critério de conclusão |
|---|---|---|
| **Medir a latência de entrada** | Instrumentar o intervalo entre evento de teclado/mouse e atualização observável, preferencialmente incluindo a apresentação no VGA. | Evidências quantitativas de atendimento ao limite de **100 ms** exigido pelo enunciado. |
| **Medir latência real dos comandos ARM–FPGA** | Instrumentar envio, espera, confirmação e eventuais timeouts no driver real; diferenciar latência de comando e tempo por quadro. | Tabela de medições sob cargas distintas e logs reproduzíveis. |
| **Validar comandos inválidos na API Assembly** | Testar IDs de sprite fora de `0..31`, parâmetros inválidos e respostas de erro, sem comprometer a versão funcional. O mascaramento de cinco bits não equivale à rejeição explícita. | Teste isolado e comportamento documentado (rejeição ou tratamento seguro). |

### 23.2 Prioridade média — arquitetura e manutenção

- **Concluir a modularização em unidades independentes:** a primeira divisão organiza o código, mas ainda usa inclusão conjunta dos arquivos pela `main.c`. Evoluir para compilação separada de `.c`, cabeçalhos `.h`, interfaces públicas pequenas e dependências explícitas no `Makefile`, preservando o comportamento atual.
- **Reduzir acoplamento e estado global:** concentrar dados de partida, jogador, inimigos e recursos em estruturas bem definidas, evitando acesso indiscriminado a variáveis internas.
- **Ampliar testes automatizados:** criar testes de lógica para pontuação, progressão de waves, munição, desbloqueio de armas, colisões e ranking, além de scripts de regressão para o hardware.

### 23.3 Prioridade opcional — experiência de jogo e apresentação

- **Aprimorar a interface:** avaliar indicadores de munição de reserva, avisos de recarga, feedback visual de dano e informações de wave/Boss, respeitando as limitações de texto e sprites da GPU.
- **Variar inimigos e padrões de ataque:** estudar novos comportamentos e níveis de dificuldade sem exceder o orçamento de 32 slots OAM.
- **Melhorar animações e efeitos:** adicionar transições ou efeitos apenas após medir o custo em tiles, paleta, sprites e desempenho.
- **Aprimorar persistência e usabilidade:** validar o ranking em reinícios, ausência de arquivo e falhas de escrita; tornar as mensagens de erro mais claras.
- **Em versões futuras:** aprimorar HUD, animações, variedade de inimigos e recursos de jogabilidade, sempre respeitando o limite de sprites e a compatibilidade da ISA.

## 🏁 24. Conclusão

A evolução do projeto resultou em um jogo de ação com integração entre software embarcado e lógica programável, controle por teclado/mouse, progressão por cinco waves, chefe final composto por múltiplos sprites, recursos de combate e coleta, telas completas de interface, pontuação persistente e acompanhamento básico de desempenho. O desenvolvimento também envolveu otimização de sprites, compatibilização de assets com o hardware e cuidados de sincronização na apresentação dos quadros.

---
