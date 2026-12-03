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

**[☣️ O Surto](#-1-visão-geral-e-objetivo) · [🔫 Arsenal](#mapa-topico-14) · [🎒 Instalação](#instalacao) · [🧪 Testes](#testes)**

</div>

---

> **📓 Diário de campo — PBL03 / MI Sistemas Digitais:** documentação técnica do desenvolvimento, das correções do driver, da modularização e dos testes do **BR-324: Dead End**. O tema visual do relatório foi feito com base em um modelo da internet que foi customizado ao estilo do jogo.

### 🗺️ Mapa de sobrevivência — guia do repositório

Clique no número ou no título para acessar diretamente o tópico desejado.

- [🎮 1. Visão geral e objetivo](#mapa-topico-1)
- [📚 2. Fundamentação teórica](#mapa-topico-2)
- [🧬 3. Evolução do Problema 2 para o Problema 3](#mapa-topico-13)
- [🧱 4. Organização do software e do hardware](#mapa-topico-14)
- [🕹️ 5. Dinâmica do jogo](#mapa-topico-16)
- [🧟 6. Waves, dificuldades e inimigos](#mapa-topico-18)
- [🔫 7. Armas, munição, vida e consumíveis](#mapa-topico-21)
- [🖼️ 8. Interface gráfica e otimizações](#mapa-topico-22)
- [🏆 9. Sistema de pontuação e ranking](#mapa-topico-23)
- [📊 10. Estatísticas e monitoramento pelo terminal](#mapa-topico-24)
- [💻 11. Compilação e execução](#mapa-topico-25)
- [🧪 12. Testes e Evidências de Funcionamento (Validação em Hardware)](#mapa-topico-34)
- [🐛 13. Histórico de falhas, diagnóstico e correções do driver e do RTL](#mapa-topico-38)
- [🔬 14. Testbenches, testes de carga e resultados](#mapa-topico-41)
- [⚠️ 15. Limitações e cuidados técnicos](#mapa-topico-45)
- [🧩 16. Modularização do código C](#mapa-topico-46)
- [💻 17. Erros, ajustes e soluções ao longo da integração do Código C](#mapa-topico-47)
- [🔧 18. Gargalos e limitações](#mapa-topico-51)
- [🧪 19. Evidências reproduzíveis — FIFO e modelo de timeout](#mapa-topico-55)
- [🛠️ 20. Melhorias futuras — evolução do jogo e do projeto](#mapa-topico-59)
- [🏁 21. Conclusão](#mapa-topico-62)
- [📚 Referências](#mapa-topico-63)

> **⚠️ Situação dos testes:** os resultados em simulação, os relatos de testes na placa e as validações pendentes são diferenciados ao longo deste README. O teste de timeout simula o algoritmo, **não executa o Assembly ARM real**.

**Hardware:** DE1-SoC (ARM/Linux + FPGA) · **Resolução:** 320 × 240 pixels · **Projeto:** Problema 3 (2026.2).

---

<a id="mapa-topico-1"></a>
## 🎮 1. Visão geral e objetivo

O projeto é um jogo 2D de ação e sobrevivência, inspirado em jogos de deslocamento lateral, em que o jogador enfrenta ondas de zumbis e um chefe final. A implementação combina um programa em C executado no Linux da DE1-SoC com um coprocessador gráfico implementado em Verilog na FPGA. O processador controla a lógica do jogo e envia comandos gráficos; a FPGA participa da composição da imagem, utilizando sprites, memória gráfica, paleta e primitivas geométricas.

O trabalho evoluiu de uma integração básica de movimentação, entradas e renderização (Problema 2) para um jogo com fluxo completo, progressão, interface, combate, itens, dificuldades, chefe, pontuação persistente e monitoramento de desempenho (Problema 3). Esta documentação descreve o que foi identificado nos arquivos de código e no histórico de desenvolvimento.

<a id="mapa-topico-2"></a>
## 📚 2. Fundamentação teórica

Esta seção apresenta os conceitos que sustentam o coprocessador gráfico e os relaciona à implementação do **BR-324: Dead End**.

### 2.1 Integração CPU–FPGA

Sistemas que combinam processador e FPGA distribuem responsabilidades entre software e hardware especializado. A CPU oferece flexibilidade para executar regras, gerenciar entradas e controlar o fluxo do programa; a FPGA permite implementar circuitos dedicados para operações gráficas e geração de vídeo. Na **DE1-SoC**, o ARM executa o jogo em Linux, enquanto a lógica programável recebe comandos gráficos e produz a saída VGA. Essa separação organiza a implementação e permite alterar a jogabilidade sem redesenhar todo o circuito.


### 2.2 Comunicação por MMIO

Em *Memory-Mapped Input/Output* (MMIO), registradores de periféricos são acessados por endereços mapeados no espaço de memória do processador. Em vez de usar uma instrução específica para cada periférico, o software realiza leituras e escritas em endereços conhecidos. No projeto, o driver Assembly ARM mapeia a ponte HPS–FPGA, escreve comandos e consulta um registrador de estado. O mapeamento e os offsets precisam coincidir com o hardware sintetizado.


### 2.3 Datapath e unidade de controle

O *datapath* reúne circuitos que armazenam, transformam e encaminham dados, como registradores, contadores, comparadores e seletores. A unidade de controle determina a sequência das operações e os sinais de habilitação necessários. Em um motor gráfico, essa divisão ajuda a compreender como os comandos são decodificados e como posições, cores e pixels são processados. No projeto, a separação funcional facilita testar blocos do RTL sem atribuir todas as operações a uma única ULA central.


### 2.4 ISA de comandos gráficos

Uma *Instruction Set Architecture* (ISA) define a representação das operações reconhecidas pelo sistema. No coprocessador, os comandos são codificados em palavras de **32 bits**, com campos para selecionar o motor gráfico, o registrador e o valor transmitido. O driver deve montar os campos de forma compatível com a decodificação Verilog. A largura dos campos determina o intervalo representável, de modo que valores fora dos limites exigem validação ou uma política explícita de truncamento.


### 2.5 Handshake e controle de fluxo

O *handshake* coordena a comunicação entre emissor e receptor, indicando quando uma informação está disponível e quando pode ser aceita. Esse mecanismo evita perda de comandos quando o processamento gráfico não acompanha imediatamente o ritmo da CPU. No projeto, o driver consulta o estado de ocupação antes de escrever; a lógica interna utiliza sinais de validade e prontidão para transferir comandos. O timeout impede que uma espera por espaço livre se prolongue indefinidamente.


### 2.6 FIFO assíncrona e travessia entre clocks

Uma FIFO (*First In, First Out*) é uma fila que preserva a ordem dos dados. Uma FIFO **assíncrona** permite escrita e leitura sob clocks distintos, mas precisa sincronizar corretamente os indicadores de ocupação e os ponteiros de leitura/escrita. Isso reduz riscos associados à metastabilidade na travessia entre domínios de clock (*Clock Domain Crossing*, CDC). A FIFO desacopla a recepção de comandos do domínio de vídeo; o testbench de FIFO cheia verifica o bloqueio de escritas adicionais ao atingir sua capacidade.


### 2.7 Geração de vídeo VGA

A saída VGA utiliza sinais de sincronização horizontal e vertical e um clock de pixels para organizar cada linha e cada quadro. Além da região visível, existem intervalos de sincronização e apagamento (*blanking*). O circuito de vídeo emprega contadores para identificar a posição corrente e selecionar as cores que devem ser exibidas. No projeto, a FPGA realiza essa geração de sinais e dados de imagem, mas ela precisa separar a resolução lógica da cena — a quantidade de pixels que o projeto pretende representar — da temporização exigida fisicamente pelo monitor.



### 2.8 Sprites, composição e framebuffer

**Sprites** são imagens posicionadas sobre a cena, utilizadas para personagens, inimigos, projéteis e elementos da interface. A composição define quais elementos aparecem quando regiões se sobrepõem. Um **framebuffer** é uma memória que armazena dados de pixels de um quadro, mas nem todo motor gráfico depende de um framebuffer completo para produzir cada imagem: também é possível combinar tilemap, sprites e primitivas diretamente durante a varredura. O projeto utiliza sprites e composição de camadas, além de comandos associados a telas estáticas; 


### 2.9 Compressão de imagens por RLE

O *Run-Length Encoding* (RLE) é uma técnica de compressão de dados sem perdas que representa sequências de valores repetidos por meio da quantidade de ocorrências e do valor armazenado. Essa abordagem é especialmente eficiente em imagens com grandes regiões de cores uniformes, permitindo reduzir o espaço necessário para seu armazenamento. Entretanto, sua eficiência depende da quantidade de repetições presentes nos dados.

No projeto **BR-324: Dead End**, o RLE é utilizado para armazenar as imagens das telas estáticas no arquivo `telas.h`, que são posteriormente reconstruídas para exibição pelo coprocessador gráfico.


<a id="mapa-topico-13"></a>

## 🧬 3. Evolução do Problema 2 para o Problema 3

| Área | Situação no PBL2 | Evolução implementada no PBL3 |
|---|---|---|
| **Integração CPU–FPGA** | Comunicação com o coprocessador por meio de comandos gráficos e driver Assembly, apenas simulação e exibição de imagens básicas e funcionamento dos motores. | Programa C controla o motor gráfico por funções de driver e finaliza o quadro com `gpu_frame_commit()`; a lógica de troca de buffers está associada ao VBlank. |
| **Entrada** | Via terminal, digitando números para comandos de coordenadas e seleção de função do motor selecionado, via menu feito na linguagem C. | Teclado e mouse para movimentação, pulo, mira, tiro, menus e pausa; leitura de entrada encapsulada na camada `platform`. |
| **Jogabilidade** | O objetivo era implementar e demonstrar o funcionamento das operações gráficas do coprocessador. | Progressão por cinco waves, com quantidade e resistência de inimigos escaláveis, utilizando os recursos do Coprocessador. |
| **Personagens** | Sprites utilizados para demonstrar recursos do motor de sprites, sem personagens controlados por uma lógica completa de jogo. | Jogador armado, zumbis comuns com animações e chefe final de 48×48 pixels. |
| **Combate** | Não havia mecânicas. | Rifle, Lança-Granada desbloqueável, munição finita, recarga, explosões e dano. |
| **Consumíveis** | Não havia sistema de coletáveis. | Coletas para desbloqueio do Lança-Granada, munição das duas armas e recuperação de vida. |
| **Interface** | Não havia fluxo de telas de jogo, apenas background estático. | Menu, seleção de dificuldade, pausa, avisos de wave, HUD, GAME OVER e VITÓRIA. |
| **Progressão e resultados** | Não havia progressão nem sistema de pontos. | Sistema de pontos, comparação entre pontuação atual e recorde e TOP 5 em arquivo local, exibido no terminal Linux. |
| **Depuração** | Verificação por testes de hardware, simulação e observação dos resultados gráficos. | Monitor de FPS, tempo médio de quadro, uso global da CPU, memória RSS. |

<a id="Organização do software e do hardware"></a>

<a id="mapa-topico-14"></a>

## 🧱 4. Organização do software e do hardware

- **Versão modularizada (`main.c` e `src/*.c`):** versão principal do jogo, resultado da reorganização de manutenção descrita na seção 16. Distribui em módulos (`src/*.c`) o conteúdo antes reunido em um único arquivo: estados, física, waves, inimigos, Boss, colisões, armas, consumíveis, desenho, pontuação e estatísticas. Novas alterações e correções são feitas nesta versão. Arquivo de backup `game.c`.
- **`telas.h`:** telas estáticas codificadas em RLE, incluindo menu, pausa, vitória e game over. O jogo as envia para o framebuffer quando muda de tela.
- **`platform_linux.c` / `platform.h`:** abstração da entrada do teclado/mouse e sincronização do laço principal.
- **`gpu.h / gpu_hl.c`:** interface de programação em C, responsável por disponibilizar operações gráficas de alto nível e encaminhar seus parâmetros ao driver, não realiza nenhum empacotamento da ou para a ISA.
- **`gpu_driver.s`:** driver em Assembly responsável pelo empacotamento dos comandos conforme a ISA gráfica, pelo acesso aos registradores MMIO e pela comunicação com o coprocessador FPGA.
- **`motor_sprite.v`:** motor de sprites no FPGA; a versão compatível com os dígitos de 8×8 e os modos de placar deve acompanhar o projeto Quartus utilizado.
- **Arquivos `.mif`:** dados de personagens, tiles e paleta utilizados na síntese do hardware. Seus índices devem ser compatíveis com os valores referenciados no código C.
- **`ranking.txt`:** criado/atualizado em tempo de execução para armazenar as cinco maiores pontuações.

<a id="mapa-topico-15"></a>

### Fluxo simplificado

1. A camada de plataforma coleta os comandos do jogador.
2. `update()` processa o estado atual, movimento, combate, colisões, inimigos e progressão.
3. `draw()` seleciona a tela apropriada e atualiza os objetos gráficos.
4. `gpu_frame_commit()` indica que o quadro está pronto para apresentação no hardware.
5. No modo debug, o programa coleta e imprime estatísticas aproximadamente uma vez por segundo.

<a id="mapa-topico-16"></a>

## 🕹️ 5. Dinâmica do jogo

O jogo possui os estados `MENU`, `PLAYING`, `PAUSED`, `GAME_OVER`, `VITORIA` e `EXIT_GAME`.

- **MENU:** permite iniciar uma partida, alternar a dificuldade e sair.
- **PLAYING:** movimentação, tiro, coleta de itens e enfrentamento de inimigos.
- **PAUSED:** interrompe a simulação e oferece continuar, reiniciar ou retornar ao menu.
- **GAME_OVER:** exibido após derrota, com pontuação da partida, melhor pontuação e botões para tentar novamente ou voltar ao menu.
- **VITÓRIA:** exibido após concluir a quinta wave e derrotar o chefe, com o mesmo comparativo e opções de nova partida/menu.
- **EXIT_GAME:** entra no estado quando o usuário encerra ou escolhe a opção de sair do jogo.
A câmera acompanha o avanço do personagem e o cenário utiliza scroll horizontal. Na wave do chefe, o cenário não dá scroll, para dar sensação de restrição a saída do jogador enquanto a batalha estiver ativa.

<a id="mapa-topico-17"></a>

### Controles

| Entrada | Ação |
|---|---|
| `A` / `D` ou setas | Andar para esquerda/direita |
| `W` ou espaço | Pular |
| Mouse | Atirar na direção do cursor |
| `R` | Recarregar |
| `1` / `2` | Selecionar rifle / Lança-Granadas(quando desbloqueado) |
| `P` | Pausar/retomar |
| `F5` | Reiniciar |
| Setas, `Enter` e clique | Navegação e seleção nos menus |

O personagem ajusta a direção conforme a movimentação e a posição do cursor ao atirar. A lógica utiliza espelhamento horizontal (`hflip`) em vez de manter sprites separados para cada direção.

<a id="mapa-topico-18"></a>

## 🧟 6. Waves, dificuldades e inimigos

Há **cinco waves**: as quatro primeiras são compostas por zumbis comuns e a quinta apresenta o Boss. Entre ondas, o código prevê intervalo de 150 quadros (aproximadamente 2,5 segundos a 60 FPS), e o aviso de wave dura 120 quadros (aproximadamente 2 segundos).

| Dificuldade | Zumbis nas waves 1 / 2 / 3 / 4 | Velocidade base | Vida base do zumbi | Vida do Boss |
|---|---|---:|---:|---:|
| Fácil | 4 / 6 / 8 / 10 | 0,40 px/quadro | 1 | 5 |
| Médio | 5 / 8 / 11 / 14 | 0,55 px/quadro | 1 | 8 |
| Difícil | 6 / 10 / 14 / 18 | 0,70 px/quadro | 2 | 12 |

A vida dos zumbis comuns aumenta com o número da wave (`vida_base + wave − 1`). A dificuldade também altera o intervalo de aparecimento e o tempo de recuperação após ataques. A dificuldade inicial é **Fácil**.

<a id="mapa-topico-19"></a>

### Zumbis comuns

Possuem estados de movimento e ataque, com animações de caminhada, ataque e morte. Avançam em direção ao jogador, podem causar dano por proximidade e ocupam slots da OAM. O código reserva até oito posições para inimigos comuns simultaneamente; isso não significa que a quantidade total por wave seja limitada a oito, pois os inimigos podem aparecer em sequência.

<a id="mapa-topico-20"></a>

### Boss da wave 5

O chefe ocupa **48×48 pixels**, composto por uma grade **3×3 de sprites de 16×16** (nove partes). Há três conjuntos gráficos principais: parado/caminhada, corrida/dash e ataque. A lógica contempla aproximação, dash, ataque e recuperação/cooldown (`Z_WALK`, `Z_DASH`, `Z_ATTACK`, `Z_COOL`).

Parâmetros do boss no código: deslocamento lento de 0,35 px/quadro; dash de 3,5 px/quadro; disparo do dash em faixa de distância configurada de 50 a 120 pixels; duração máxima de 30 quadros; cooldown de dash de 90 quadros; alcance de ataque de 25 pixels. A orientação do Boss e a posição de suas nove partes devem ser espelhadas conjuntamente, além de que ele pode "spawnar"/aparecer de qualquer lado da tela (Esquerda ou direita).

<a id="mapa-topico-21"></a>

## 🔫 7. Armas, munição, vida e consumíveis

O jogador possui **três vidas**, representadas no HUD por corações simplificados com no formato de Triângulos. A invulnerabilidade temporária após receber dano é usada para evitar perdas repetidas imediatas.

| Recurso | Implementação |
|---|---|
| Rifle | Arma inicial, carregador de 12 tiros, reserva máxima de 120 |
| Lança-Granada | Desbloqueado ao coletar o item correspondente; carregador de 3 tiros, reserva máxima de 18 |
| Granada | Projétil do Lança-Granada com explosão em área; raio configurado de 35 pixels e dano configurado de 3 |
| Recarga | Ação por tecla, com tempo de recarga definido na lógica |
| Consumível de rifle | Reabastece munição do rifle |
| Consumível de granada | Reabastece munição do lançador |
| Consumível de remédio | Recupera uma vida, respeitando o máximo de três |
| Consumível de Lança-Granadas | Habilita o uso da segunda arma |

O código mantém até **três pickups/coletaveis ativos** simultaneamente, com intervalo de geração configurado em 300 quadros. Os consumíveis usam imagens pequenas de **8×8 pixels**. O HUD inclui arma equipada e contagem de munição com dígitos gráficos.

<a id="mapa-topico-22"></a>

## 🖼️ 8. Interface gráfica e otimizações

A interface foi ampliada com menu inicial, dificuldade visualmente indicada por cores, tela de pausa, avisos de wave, informações de vida/munição, SCORE durante a partida e telas finais. As telas estáticas são armazenadas em formato RLE, reduzindo a necessidade de desenhar letras por primitivas a cada quadro.

A escolha do RLE para as telas estáticas evita ocupar os limitados slots de sprites com letras, botões e imagens de menu. A técnica e suas limitações são explicadas na Seção 2.9; a decisão de arquitetura está detalhada na Seção 18.1.

O motor trabalha com 32 slots de sprites por banco de OAM. O código procura reutilizar esses slots e limpar os objetos gráficos a cada quadro para evitar resíduos visuais e flicker. O Boss utiliza nove slots; a presença de múltiplos inimigos, HUD, itens e projéteis exige controle do orçamento de sprites. Alguns dígitos do HUD e das telas finais usam o modo de 8×8 pixels compatível com a versão do motor de sprites utilizada.

O projeto usa o mecanismo de commit de quadro e troca de buffer no intervalo vertical (VBlank), para reduzir a exibição de atualizações parciais.

<a id="mapa-topico-23"></a>

## 🏆 9. Sistema de pontuação e ranking

| Evento | Pontos |
|---|---:|
| Eliminar zumbi comum | +10 |
| Concluir uma wave | +50 |
| Eliminar o Boss | +100 |

Cada bônus de wave é concedido uma única vez por partida. A pontuação reinicia ao iniciar uma nova partida. Ao chegar a **GAME OVER** ou **VITORIA**, o programa salva o resultado e atualiza o **TOP 5** no arquivo `ranking.txt`, em ordem decrescente. O arquivo contém **apenas números**, sem nomes. O programa também imprime o ranking no terminal após salvar.

As telas de **VITORIA** e **GAME OVER** mostram **SUA PONTUAÇÃO** e **MELHOR PONTUAÇÃO**. Os números são desenhados com sprites de 8×8; o código limita a exibição das telas finais a cinco dígitos, enquanto o valor completo continua armazenado como inteiro no ranking. O SCORE durante o jogo possui um caminho de apresentação próprio no motor gráfico.

**Atenção:** `ranking.txt` usa caminho relativo ao diretório de execução. Para preservar o histórico, execute o jogo sempre na pasta esperada, e com o arquivo dentro dela.

<a id="mapa-topico-24"></a>

## 📊 10. Estatísticas e monitoramento pelo terminal

Execute o programa com `--debug` para imprimir uma linha de diagnóstico aproximadamente a cada segundo:

```text
[DEBUG] FPS=60.0 | Quadro=16.67 ms
[DEBUG] CPU=12.5% | RSS=4520 KB
[DEBUG] Estado=EXECUTANDO
[DEBUG] FIFO=DISPONIVEL
[DEBUG] Comandos enviados=12540
[DEBUG] Entrada(ms): media=12.4 | max=28.6 | limite=100
```

**Os números acima são ilustrativos, não resultados de benchmark.**
| Campo | Significado / limite de interpretação |
|---|---|
| `FPS` | Quadros processados por segundo, medidos na janela de amostragem. Indica a taxa de atualização do jogo, não necessariamente a frequência real de exibição do monitor. |
| `Quadro(ms)` | Tempo médio por quadro, calculado por `1000 / FPS`. Inclui esperas e não representa exclusivamente o tempo de processamento gráfico da FPGA. |
| `CPU` | Uso **global** da CPU no Linux, obtido dos contadores do sistema. Não representa exclusivamente o consumo do processo do jogo. |
| `RSS` | Memória RAM residente utilizada pelo processo do jogo, apresentada em KB. Não corresponde ao consumo total de memória do sistema. |
| `Estado` | Estado atual da execução do jogo, como menu, jogando, pausado, game over ou vitória. Representa o estado lógico do software, não o estado interno da FPGA. |
| `FIFO` | Indica se a fila de comandos do coprocessador estava **cheia ou disponível** no instante da consulta. Não informa a quantidade exata de posições ocupadas na FIFO. |
| `Comandos enviados` | Contador de comandos gráficos aceitos para escrita no registrador MMIO da FPGA. Não representa necessariamente a quantidade de operações já executadas ou exibidas pelo hardware. |
| `Entrada(ms)` | Tempo entre o recebimento de uma entrada de teclado ou mouse pelo software e a conclusão de `gpu_frame_commit()`, em milissegundos. Apresenta a **média** e o **máximo** das amostras para comparação com o requisito de resposta em até **100 ms**. Não inclui necessariamente o tempo até a alteração aparecer fisicamente na saída VGA. |

O modo `--debug` apresenta indicadores de desempenho do software e informações da comunicação CPU–FPGA. Os campos `FIFO` e `Comandos enviados` permitem acompanhar aspectos da interface com o coprocessador. 

<a id="instalacao"></a>

<a id="mapa-topico-25"></a>

## 💻 11. Compilação e execução

**Pré-requisitos:** DE1-SoC com Linux funcional; arquivo de configuração compatível com a FPGA carregado; arquivos `.mif` coerentes com a versão do motor; toolchain (compiladores ou montadores) para C/Assembly ARM; acesso aos dispositivos gráficos e de entrada.

Na DE1-SoC, a documentação do projeto-base indica:

```bash
make clean
make
./jogo
# Opcional: ./jogo --debug
```

Se o ambiente exigir privilégios para `/dev/mem` ou `/dev/input/event*`, execute com as permissões adequadas (por exemplo, `sudo ./jogo --debug`). **Não** tentar compilar `gpu_driver.s` para x86 como se fosse código nativo.

Para recompilar após alterações no C, normalmente basta executar `make clean && make`. Alterações em `.v`, paletas ou `.mif` podem exigir **nova compilação no Quartus e reprogramação da FPGA**.


### 11.1. Tutorial para baixar, compilar e executar o jogo (DE1-SoC)

Este procedimento se destina a quem recebe o repositório pela primeira vez. **O jogo não roda como aplicativo gráfico comum de Windows ou Linux x86:** o executável é destinado ao processador **ARM da DE1-SoC**, com Linux e coprocessador gráfico configurado na FPGA. É necessário conectar teclado, mouse e monitor VGA à placa.


### A. Obter os arquivos

Na página do repositório, clique em **Code → Download ZIP**, transfira o arquivo para a DE1-SoC e extraia-o. Acesse a placa, assim como os autores, **remotamente no Linux da DE1-SoC por SSH**: os arquivos são enviados à placa, a compilação é feita **no ARM da placa** e o executável é iniciado pelo terminal remoto. O SSH serve para acessar o terminal; **a imagem do jogo aparece no monitor VGA conectado à DE1-SoC**, não na janela SSH.

**Pré-requisitos:** computador e DE1-SoC com conectividade de rede, serviço SSH ativo na placa, usuário e endereço IP da placa conhecidos. Os valores exatos de usuário/IP e o caminho de trabalho da equipe **não foram preservados nesta documentação**; portanto, substitua os campos abaixo pelos valores reais, sem copiar literalmente os exemplos.

No terminal do **computador**, descubra o endereço da placa ou consulte a configuração de rede da DE1-SoC. Depois, conecte-se:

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

> **Cuidado:** `scp -r` para uma pasta que já existe pode mesclar arquivos com versões antigas. Prefira criar uma pasta de destino nova ou confira os arquivos com `ls` antes de compilar. O `scp` transfere arquivos; ele não programa a FPGA.

Após a transferência, conecte-se via SSH (se ainda não estiver conectado) e, **agora no terminal remoto da placa**, execute:

```bash
cd ~/driver
ls Makefile main.c src/game_state.c
make clean
make
./jogo
# Opcional: ./jogo --debug
```

Se você enviou o projeto completo, o caminho pode ser `~/NOME_DA_PASTA_DO_PROJETO/driver` em vez de `~/driver`. Confira com `pwd` e `ls` antes de executar o `make`. Caso sejam necessários privilégios para os periféricos, utilize `sudo ./jogo --debug`, conforme as permissões configuradas na placa.

**Resumo do local de execução:** `ssh` e `scp` são iniciados no computador; `make` e `./jogo` rodam no terminal da **DE1-SoC**. Antes de iniciar o executável, a FPGA precisa estar programada com o código compatível.


### B. Localizar a pasta de compilação

Na **versão atual**, os arquivos de compilação estão dentro de `driver/`:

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

A partir da raiz extraída, entre na pasta `driver/`, que contém o `Makefile`:

```bash
cd driver
ls
```

**Atenção:** o `main.c` principal inclui diretamente os arquivos `src/*.c`, formando uma única unidade de tradução. Assim, a pasta `src/` deve ficar ao lado do `main.c` principal, dentro de `driver/`, para usar o Makefile informado sem mudar caminhos. A pasta `include/` também deve acompanhar o código caso contenha cabeçalhos referenciados; se os cabeçalhos forem incluídos apenas pelo nome, pode ser necessário `-Iinclude` em `CFLAGS`. Use `pwd` e `ls Makefile` para conferir o diretório. **Não execute `make` dentro de `src/` e não compile os arquivos `src/*.c` separadamente:** nessa refatoração, eles são incluídos pelo `main.c` e compilados como uma única unidade.


### C. Preparar a FPGA e compilar na placa

Antes de iniciar o jogo, programe a FPGA com o **projeto Quartus**, incluindo os arquivos MIF, a paleta e os recursos gráficos compatíveis.

No terminal Linux da **DE1-SoC**, já dentro da pasta do `Makefile`:

```bash
make clean
make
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

Use privilégios elevados somente na DE1-SoC, quando necessários, e não como solução genérica para qualquer erro.


### E. Controles básicos

| Comando | Ação |
|---|---|
| `A` / `D` | Movimentar para esquerda/direita |
| `W` | Pular |
| Mouse (botão esquerdo) | Atirar na direção da mira |
| `R` | Recarregar a arma |
| `1` / `2` | Selecionar rifle / Lança-Granada (após desbloqueio) |
| `P` | Pausar/retomar |
| `F5` | Reiniciar |
| `Enter` | Confirmar seleção no menu |


### F. Recompilar depois de uma alteração

Se modificar o código C e mantiver a mesma interface gráfica e os mesmos recursos da FPGA:

```bash
make clean
make 
./jogo --debug
```

Se modificar arquivos **Verilog, MIF, paleta ou a interface de hardware**, pode ser necessário recompilar o projeto no Quartus e reprogramar a FPGA antes de executar o jogo.


### G. Solução de problemas frequentes
Abaixo estão problemas enfrentados durante a criação do projeto com soluções encontradas caso aconteça novamente.

| Sintoma | O que verificar |
|---|---|
| `make: No targets specified` ou `No makefile found` | Execute `pwd` e `ls Makefile`; entre na pasta que contém o Makefile. |
| `No such file or directory` ao executar `./jogo` | Confirme que a compilação terminou e que `ls -l jogo` mostra o binário; verifique também a arquitetura do executável. |
| Erro de Assembly/instrução desconhecida | Confirme que está compilando para **ARM**, não x86. |
| `Permission denied` em `/dev/mem` ou `/dev/input` | Confira as permissões e os dispositivos; use `sudo` apenas se necessário. |
| Jogo inicia, mas não aparece imagem no VGA | Verifique conexão VGA, FPGA programada e correspondência entre projeto Quartus, MIFs e software. |
| Teclado ou mouse não respondem | Confira conexão USB, presença de `/dev/input/event*` e permissões de leitura. |
| Sprites ou cores incorretos | Verifique se os arquivos MIF/paleta pertencem à mesma versão do código do projeto Quartus. |
---

<a id="testes"></a>

<a id="mapa-topico-34"></a>

## 🧪 12. Testes e Evidências de Funcionamento (Validação em Hardware)

Esta seção reúne os registros visuais que comprovam o funcionamento de cada módulo do sistema após a integração final na placa DE1-SoC.

<a id="mapa-topico-35"></a>

### ⚙️ Inicialização e Telas do Sistema
<p>  
  <img width="50%" alt="Captura de tela 2026-12-01 155228" src="https://github.com/user-attachments/assets/9a6d766c-2295-4043-91ff-2c420e4f6359" />

  *Figura 1. Menu e Inicialização.*
</p>


<p>
    <img width="50%" alt="Captura de tela 2026-12-01 160134" src="https://github.com/user-attachments/assets/8f081646-ba54-4d9f-a2a3-1abcbec934fd" />

  *Figura 2.Menu de pausa*
</p>


<p>
  <img width="50%" alt="Captura de tela 2026-12-01 160213" src="https://github.com/user-attachments/assets/d13c46a0-76aa-4ca3-9d7b-2bb8cf9ee88b" />

  *Figura 3. Tela de Vitória.
</p>


<p>
  <img width="50%" alt="Captura de tela 2026-12-01 160446" src="https://github.com/user-attachments/assets/ad121938-eb5c-4be8-bf81-657e861bd446" />

  *Figura 4.Tela de GAME OVER*
</p>
<a id="mapa-topico-36"></a>

### 🎮 Controles e Gameplay 
  <p>
    <img width="37%" alt="image" src="https://github.com/user-attachments/assets/75efedc8-9cf6-4c83-9091-65bddb004e7b" />
    
  *Figura 5. Movimento lateral do jogador*
  </p>
  

  <p> 
    <img width="37%" alt="image" src="https://github.com/user-attachments/assets/41df1cb2-62cb-41a4-a6eb-fbbd44b4d528" />

  *Figura 6.Pulo do jogador.*
  </p>
  
  
  <p>
    <img width="37%" alt="image" src="https://github.com/user-attachments/assets/64912711-29df-4da9-b620-2f144820505d" />

  *Figura 7. Disparo de arma do jogador*
  </p>

  <p>
    <img width="37%" alt="itens_no_jogo" src="https://github.com/user-attachments/assets/6b5c7785-dc4c-4e10-b5be-76de115b6da6" />

  *Figura 8. Pickups/coletáveis: Sistema de coleta, desbloqueio de novas armas, troca de arma, recarga de munição e recuperação de vida*
  </p>

<a id="mapa-topico-37"></a>


### 🧟 Progressão 
<p>
  <img width="50%" alt="image" src="https://github.com/user-attachments/assets/202e9643-34e3-4b4d-90ad-1b13a49be1d4" />

*Figura 9.Sistema de Waves: Progresso das ondas de ataque*
</p>

<p>
  <img width="%" alt="image" src="https://github.com/user-attachments/assets/82113bd5-8da2-40de-aed7-134338be3b99" />

*Figura 10. Boss Battle: Apresentação visual do chefe, movimentação/dash e ataque padrão*
</p>

<a id="mapa-topico-38"></a>

## 🐛 13. Histórico de falhas, diagnóstico e correções do driver e do RTL

A integração entre o driver ARM, o decodificador de comandos e os módulos Verilog exigiu correções de protocolo, endereçamento, transparência e sincronização.
| Identificador | Sintoma / resultado inicial | Causa identificada | Correção realizada | Evidência e ressalva |
|---|---|---|---|---|
| B1 | Sprites e retângulos apareciam com Y dobrado; zumbis flutuavam, botões e barra de munição ficavam deslocados; clique em START falhava | O driver PBL02 empacotava coordenadas com deslocamento `lsl #10`, mas o decodificador esperava X em 9 bits e Y em `[16:9]` | Ajustadas `gpu_drv_bg_scroll`, `gpu_drv_spr_pos`, `gpu_drv_rect_p0` e `gpu_drv_rect_p1` para X de 9 bits, Y de 8 bits e deslocamento `lsl #9` | Correção de empacotamento feita. |
| B2 | Regiões transparentes de um sprite ocultavam outro; zumbis desapareciam atrás do jogador | Seleção por caixa delimitadora 16×16 sem verificar transparência do texel | `motor_sprite.v` passou a examinar até dois sprites candidatos e escolher o primeiro texel não transparente; conectada a segunda porta da ROM em `ghrd_top.v`, com latência configurada em `rom_memoria2.v` | `tb_sprite.v`: **falha original**, 64/256 pixels ocultos; **correção aprovada**, 0 |
| B3 | Sprite com X negativo desaparecia ao cruzar a borda | Campo X interpretado como valor sem sinal | Valores 448–511 passam a representar X de −64 a −1 | `tb_sprite.v`: **falha original**, 176 pixels ausentes; **correção aprovada**, 0 |
| B4 | Risco de travamento ao encher a FIFO | `gpu_write_cmd` sem limite de espera | Reintroduzido `POLL_TIMEOUT=0x100000`, com retorno de erro −1 em caso de esgotamento | Correção registrada no Assembly; |

**Limitações conhecidas da correção de sprites:** a busca por transparência considera os dois primeiros candidatos; se ambos forem transparentes e houver um terceiro atrás, ele poderá não aparecer. A interpretação de X negativo é limitada a −64 até −1.

<a id="mapa-topico-39"></a>

### 13.1 Evidências visuais — antes dos ajustes e resultado esperado após correção

As duas imagens abaixo documentam a diferença visual associada ao **erro B1 de empacotamento de coordenadas X/Y**. Em cada comparação, o painel **à esquerda** está identificado como **“Driver PBL03 (atual)”**, mostrando o comportamento com bugs, e o painel **à direita** como **“Esperado (empacotamento do RTL)”**, mostrando a disposição correta após o ajuste.

**Antes e depois — retângulos e elementos da interface:** antes, o retângulo cinza aparece no alto da tela e o amarelo(indicava selecionado) na parte inferior, fora das posições pretendidas; na referência corrigida, os retângulos aparecem em posições alinhadas ao cenário.

![Comparação do posicionamento dos retângulos antes da correção e resultado esperado após o ajuste do driver](docs/evidencias/comparacao_menu.png)

*Figura 11 — À esquerda, renderização com bugs no driver PBL03; à direita, posicionamento esperado com empacotamento compatível com o RTL.*

**Antes e depois — personagens:** antes, o jogador e os zumbis aparecem suspensos acima do chão e a barra amarela(barra de munição) está deslocada do HUD; na referência corrigida, os personagens estão sobre o piso e barra alinhada corretamente.

![Comparação da renderização dos personagens antes da correção e resultado esperado após o ajuste do driver](docs/evidencias/comparacao_jogo.png)

*Figura 12 — À esquerda, personagens com coordenadas incorretas; à direita, resultado visual esperado após a correção do empacotamento X/Y.*

**Correção associada:** conforme o histórico B1, as rotinas `gpu_drv_bg_scroll`, `gpu_drv_spr_pos`, `gpu_drv_rect_p0` e `gpu_drv_rect_p1` foram ajustadas para codificar X em 9 bits e Y em 8 bits, deslocando Y em 9 posições (`lsl #9`) em vez de 10.

<a id="mapa-topico-40"></a>

### Sincronização e ajustes adicionais R1–R5

| Ajuste | Problema enfrentado | Solução implementada | Verificação registrada |
|---|---|---|---|
| R1 — travessia 50 MHz → 25 MHz | Comandos atravessavam domínios de clock e precisavam de controle de fluxo. | `async_fifo.v` (72 bits, 16 posições, ponteiros Gray, sincronizadores), `cmd_bridge.v`, sinais `cmd_valid`, `cmd_payload` e `cmd_ready` no decodificador e no `gpu_top.v`; espera quando FIFO cheia. | `tb_async_fifo.v` e `tb_mvp.v` |
| R2 — latência das camadas | Polígono, sprite e fundo chegavam ao compositor em ciclos diferentes. | Atrasos de alinhamento no `ghrd_top.v`: polígono +2 ciclos, sprite +1 ciclo, fundo como referência. | `tb_latency.v`: latências medidas de 0, 1 e 2 ciclos, respectivamente, **com modelos de RAM**. |
| R3 — primitivas durante o quadro | Retângulos e triângulos precisavam evitar atualizações visíveis durante a varredura. | `rasterizador_poligonos.v` com bancos alternados, 4 retângulos e 4 triângulos por banco | `tb_raster_bank.v` registrado. |
| R4 — apresentação de quadros | Trocar o banco durante a varredura poderia causar artefatos e flicker. | `frame_bank.v`: `gpu_frame_commit()` solicita troca, efetivada somente no próximo VBlank. | Teste de integração registrado com **400 quadros** e commit em cada quadro. |
| R5 — tilemap em dois bancos | O cenário precisava permanecer coerente com a troca de buffers. | `background_renderer.v` com bit de banco e porta de escrita; `tilemap_back.mif` com cópia nos dois bancos; escrita de tile em ambos. | `tb_bg_bank.v` registrado. |

A ISA foi estendida com os comandos **engine 6, registrador 0** (escrita de tile) e **engine 6, registrador 1** (commit de quadro), havia espaço para estender a ISA caso fosse necessário. No software foram adicionadas as interfaces `gpu_drv_tile_write`, `gpu_drv_frame_commit`, `gpu_tile` e `gpu_frame_commit`; o jogo passou a solicitar o commit após `draw()`. No Assembly, a extração de endereço de tile foi implementada com `ubfx` porque a máscara imediata pretendida não era codificável diretamente na instrução ARM usada.

<a id="mapa-topico-41"></a>

## 🔬 14. Testbenches, testes de carga e resultados


### 14.1 Testes documentados

| Teste | Objetivo | Resultado registrado | Ambiente / interpretação |
|---|---|---|---|
| `tb_sprite.v` — módulo original | Verificar sobreposição/transparência | **FALHOU:** 64 de 256 pixels escondidos | Simulação com ROM comportamental |
| `tb_sprite.v` — módulo corrigido | Verificar transparência | **PASSOU:** 0 pixels escondidos nos casos ensaiados | Simulação; não cobre todos os cenários de 3+ sprites |
| `tb_sprite.v` — X negativo original | Verificar sprite parcialmente fora da tela | **FALHOU:** 176 pixels faltantes | Simulação no LEDS |
| `tb_sprite.v` — X negativo corrigido | Verificar recorte na borda | **PASSOU:** 0 pixels faltantes | Simulação no LEDS |
| `tb_sprite.v` — mapeamento de texel e flip | Verificar índices e espelhamento | **PASSOU** | Simulação no LEDS, espelhamento dos sprites funcionam corretamente e também suas prioridades por indice. |
| `tb_async_fifo.v` | Verificar transmissão e back-pressure. | **PASSOU:** 300 itens sem perda; 252 ciclos de FIFO cheia. | Simulação via Software|
| `tb_mvp.v` | Verificar tipos de payload, ordem e stall com `cmd_ready=0`. | **PASSOU** | Simulação do decodificador |
| `tb_latency.v` | Medir latência de cada camada. | **MEDIDO:** polígono 0, sprite 1, fundo 2 ciclos | Modelo de RAM, não IP real Quartus |
| `tb_raster_bank.v` | Verificar bancos de retângulos e triângulos | **PASSOU** | Foi provado durante compilação de Verilog. |
| `tb_bg_bank.v` | Verificar bancos e escrita do fundo | **PASSOU**;  | Foi provado durante compilação de Verilog |
| Integração de `frame_bank` | Verificar commit sincronizado | **PASSOU**: 400 quadros com commit por quadro | Teste de integração em simulação |
| `PBL03_Testes_Flicker.zip` / `test_render` | Contar chamadas gráficas sob diferentes cargas | **PASSOU:** cenários de 1, 2, 4 e 8 zumbis, além de scroll e tiro. | Compilação Verilog e via comandos para rodar Jogo no terminal. |

### 14.2 Diagnóstico de carga e flicker

O pacote `PBL03_Testes_Flicker.zip` inclui `test_render.c`, `run_tests.sh` e `resultados.txt`. O teste substitui chamadas gráficas por contadores no computador Linux, **sem produzir imagem VGA**. O log registra seis cenários:

| Cenário | Sprites programados | Sprites ativos | Retângulos | Triângulos | Chamadas por quadro |
|---|---:|---:|---:|---:|---:|
| 1 jogador | 10 | 1 | 4 | 4 | 19 | 
| 1 zumbi | 10 | 2 | 4 | 4 | 19 | 
| 2 zumbis | 10 | 3 | 4 | 4 | 19 | 
| 4 zumbis | 10 | 5 | 4 | 4 | 19 | 
| 8 zumbis | 10 | 9 | 4 | 4 | 19 |
| 8 zumbis + scroll + tiro | 10 | 10 | 4 | 4 | 19 |

O resultado mostra que a rotina reescrevia os slots gráficos por quadro, mesmo quando a quantidade de sprites ativos mudava. O plano de ensaio físico foi feito testando `MAX_ZOMBIES=1`, `2`, `4` e `8`, caminhando, pulando, atirando, recarregando e observando scroll. 

<a id="mapa-topico-44"></a>

### 14.3 Resumo dos Erros de construção e resolução.

1. **Coordenadas erradas no driver:** corrigido o layout de bits de X/Y, alinhando comandos C/Assembly ao decodificador Verilog.
2. **Transparência incorreta:** adicionada consulta ao texel antes de definir qual sprite fica visível.
3. **Recorte de sprites na borda:** introduzida interpretação de X negativo no intervalo suportado.
4. **Possível espera infinita por FIFO:** acrescentado timeout no envio de comandos.
5. **Risco de comandos perdidos entre clocks:** introduzidos FIFO assíncrona e handshake com back-pressure.
6. **Camadas desalinhadas:** compensadas as latências distintas do pipeline gráfico.
7. **Atualizações visíveis no meio do quadro:** incorporados bancos duplos e commit no VBlank.
8. **Compatibilidade dos arquivos do jogo:** versões de `game.c`, driver, `motor_sprite.v`, `.mif` e paleta precisam ser mantidas em conjunto.


<a id="mapa-topico-45"></a>

## ⚠️ 15. Limitações e cuidados técnicos

1. **Orçamento gráfico:** até 32 sprites por banco; cenas densas exigem cuidado com alocação e atualização de OAM.
2. **Compatibilidade de versões:** `game.c`, `motor_sprite.v`, `.mif` e paleta precisam corresponder ao mesmo conjunto de índices e modos gráficos.
3. **Medições:** FPS e `Quadros(ms)` são medidas do laço do software;
4. **Ranking:** depende de permissão de escrita e do diretório de execução; caso a escrita falhe, o programa informa erro no terminal.
5. **Fontes e telas:** textos estáticos são incorporados às imagens RLE; alterações visuais podem exigir regeneração de `telas.h`.

<a id="mapa-topico-46"></a>

## 🧩 16. Modularização do código C

Após a implementação das funcionalidades do Problema 3, o `game.c` cresceu e passou a concentrar a lógica do jogo, a renderização, o ranking e o monitoramento. Foi criada uma **versão modularizada** a partir do `driver.zip`(pasta onde fica toda a aplicação), para facilitar a localização e manutenção das funções sem introduzir mudanças deliberadas na jogabilidade. Antes todas as funções ficavam em um arquivo só, o que no futuro causou dificuldade para manutenção do codigo C.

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
| `src/debug.c` | Informações exibidas no terminal. |
| `src/game_reset.c` | Reinicialização da partida. |
| `src/random.c` | Geração pseudoaleatória. |
| `game_original_backup.c` | Cópia de segurança do Codigo C, sem modularização; não deve ser compilada. |

**Estratégia adotada:** os arquivos `src/*.c` são incluídos pelo `main.c` e compilados como **uma única unidade de tradução**. Isso permite separar o código por responsabilidade preservando o acesso a variáveis e funções `static`, mas **ainda não constitui módulos C independentes** compilados e ligados separadamente.


<a id="mapa-topico-47"></a>

## 💻 17. Erros, ajustes e soluções ao longo da integração do Código C

- **Limite da ROM de sprites (256 tiles):** para incluir os quatro ícones de consumíveis, foram reaproveitados grupos liberados ao reduzir quadros de animação do lança-granadas e da explosão. Os quadrantes não utilizados ficaram transparentes.
- **Itens Coletáveis provisórios:** inicialmente eram retângulos coloridos; posteriormente passaram a usar sprites com tile e paleta específicos.
- **Composição do Boss:** o personagem foi montado a partir de nove sprites 16×16, com espelhamento horizontal e reposicionamento das partes; isso exigiu controle do orçamento de OAM.
- **Interface sem texto dinâmico:** versões iniciais não dispunham de texto exibido na tela; menu e telas finais evoluíram para imagens de framebuffer/RLE. O comparativo de pontuações foi adicionado em etapa posterior.
- **Compatibilidade entre ROM, paleta e código:** houve identificação de duas versões de arquivo MIF com pixels divergentes; a integração exige manter um conjunto consistente de assets e código antes de sintetizar.


### 17.1 Requisitos funcionais e arquitetura (itens 3.1, 3.2 e 4.3)

**Legenda:** 
**Implementado**: código ou arquitetura identificados, sem necessariamente haver teste físico individual; 
**Parcial**: há solução, mas falta requisito, medição ou evidência; 
**Atendido em simulação**: há registro de teste em ambiente simulado.


| Requisito do enunciado | Situação | Evidência, lacuna ou observação |
|---|---|---|
| Aplicação do jogo em C no ARM/HPS sob Linux | **Implementado** | Fontes C, driver ARM e binário `jogo` implementados no Projeto e funcionando. |
| Separação em aplicação C, driver Assembly ARM e coprocessador FPGA | **Implementado** | `main.c`/`src/*.c` ou `game.c`, `gpu_hl.c`, `gpu_driver.s`, módulos Verilog. A modularização atual compila os `src/*.c` como uma única unidade; isso não elimina a separação entre as três camadas da arquitetura. |
| Abertura e menu inicial | **Implementado** | Menu inicial com seleção de dificuldade, jogar e sair.  |
| Partida, movimentação e eliminação de inimigos | **Implementado** | Jogador, tiros, zumbis, Boss, colisões e cinco waves(ondas de Zumbis). |
| Pontuação e progressão de dificuldade | **Implementado** | Pontuação por eliminação e waves(ondas de Zumbis), ranking TOP 5 e três níveis de dificuldade. |
| Pausa e reinício | **Implementado** | Feito um Menu no Estado de pausa com retorno ao menu, reinicio e "despausar" |
| Fim de jogo com pontuação final | **Implementado** | GAME OVER/VITORIA exibem pontuação da partida e melhor pontuação. |
| Máquina de estados | **Implementado** | MENU, PLAYING, PAUSED, GAME_OVER, VICTORY e EXIT_GAME. |
| Entrada por teclado e mouse USB | **Implementado** | `platform_linux.c` usa eventos Linux/evdev; comandos de teclado e mouse descritos na seção 4. |
| Cena produzida com tiles, sprites, polígonos e paletas | **Implementado** | Interfaces `gpu_*`, assets `.mif`, OAM, retângulos/triângulos e framebuffer. |
| Mínimo de **30 atualizações da lógica por segundo** | **Atendido e Comprovado** | O jogo roda a aproximadamente **60 FPS**, com **16,6 ms por quadro**. Isso supera o mínimo exigido de 30 atualizações/s, comprovado com comando ``./jogo --debug``|
| Resposta às entradas em **até 100 ms** | **Atendido e Comprovado** | comprovado com comando ``./jogo --debug`` |
| Imagem estável, sem perda de sincronismo | **Implementado** | FIFO, VBlank, bancos duplos e testbenches dão suporte à estabilidade|


### 17.2 Ambiente de execução e restrições (item 4.1)

| Requisito | Situação | Evidência, lacuna ou observação |
|---|---|---|
| Execução no ARM da DE1-SoC sob Linux | **Implementado** | Há driver Assembly ARM, fontes C, instruções de execução e binário ARM no pacote. |
| Fluxo de compilação e instruções de reprodução | **Implementado** | Seção 10 e `Makefile` explicam `make`; |
| Acesso ao coprocessador exclusivamente via driver MMIO | **Implementado** | A aplicação usa wrappers `gpu_*`, com baixo nível no `gpu_driver.s`. |
| Sem bibliotecas gráficas de terceiros para gerar a cena | **Implementado** | Renderização descrita por comandos do coprocessador. |
| Sem desenho pixel a pixel diretamente pela CPU | **Implementado** | A cena é apresentada pelo coprocessador; há **upload de imagens RLE para o framebuffer via comandos do driver**. |
| Preservação da compatibilidade com a ISA do Problema 2 | **Parcial** | Foi feita uma extensão da ISA (engine 6); |


### 17.3 Driver Assembly ARM (item 4.2)

| Requisito | Situação | Evidência, lacuna ou observação |
|---|---|---|
| API estável acessível em C e conforme convenção ARM | **Implementado** | `gpu.h`, `gpu_hl.c` e `gpu_driver.s`.|
| Carregamento de paleta, tiles e padrões de sprites | **Implementado** | Recursos `.mif` estão presentes na arquitetura e há comandos de escrita de tile. |
| Comandos de background, sprites e polígonos | **Implementado** | Funções de desenho e configuração usadas na aplicação. |
| Controle de quadro e consulta de status | **Parcial** | `gpu_frame_commit()` implementado, mas consulta de status não está plenamente demonstrada. |
| Sincronização `valid`, `busy`, `done` e tratamento de comandos inválidos | **Implementado** | FIFO/handshake, timeout e testes de protocolo documentados tanto no Relatório do PBL02 quanto no README atual; |


**Registro complementar de testes funcionais:**

| Caso | Comportamento observado | Resultado |
|---|---|---|
| Tecla não utilizada | Entrada ignorada, sem interferir no jogo | **PASSOU** |
| Várias teclas simultâneas | Jogo continuou respondendo corretamente | **PASSOU** |
| Disparo com munição esgotada | Nenhum disparo; contador não ficou negativo | **PASSOU** |
| Seleção do Lança-Granada antes da coleta | Troca de arma impedida | **PASSOU** |

Os quatro resultados acima foram **confirmados** pelos autores do projeto. São testes de comportamento da **aplicação**.

<a id="mapa-topico-51"></a>

##  🔧 18. Gargalos e limitações

 - Limite de 32 slots de sprites; 
 - Sobreposição de mais de dois sprites no mesmo pixel em versões documentadas; 
 - Saturação/espera da FIFO; 
 - Travessia entre domínios de clock; 
 - Custo de upload de telas para o framebuffer;


### 18.1 Justificativas das decisões de arquitetura


**Handshake e timeout no envio:** A leitura do estado impede escrita enquanto a FIFO informa cheia, o contador evita espera sem fim. O limite `0x100000` é uma quantidade de iterações de polling, **não um tempo fixo em milissegundos**.

**32 posições de sprites (OAM):** Possibilitam reutilizar slots para personagens, inimigos, projéteis e HUD; o Boss 48×48 usa nove sprites de 16×16.Cenas densas precisam controlar a ocupação; o número de slots não é prova de que toda cena cabe sem disputa.

**Bancos alternados e commit em VBlank:** Evitam que alterações de quadro apareçam parcialmente durante a varredura de vídeo.Dependem da sincronização correta entre solicitação e troca de banco.

**Modularização conservadora em C:** `driver/main.c` inclui `src/*.c` em uma unidade de tradução para preservar variáveis `static` e a lógica original. Melhora a organização inicial, mas ainda não proporciona compilação independente de cada módulo. 

**RLE para armazenamento das telas estáticas**: As imagens de menu, pausa, vitória e *game over* são armazenadas de forma compactada no arquivo `telas.h` e reconstruídas para exibição pelo coprocessador gráfico. A técnica reduz a necessidade de utilizar os 32 slots de sprites para representar elementos dessas telas. A eficiência da compressão depende da repetição de cores na imagem; a reconstrução exige processamento adicional antes da exibição.

### 18.2 Handshake, sincronização e erros

O procedimento de `gpu_write_cmd` observado no Assembly é:

1. Verificar se o endereço MMIO foi mapeado; se não foi, retornar `-1`.
2. Ler o registrador de estado em `0x04`.
3. Enquanto o **bit 0** indicar FIFO cheia, repetir a leitura até liberar espaço ou esgotar `POLL_TIMEOUT`.
4. Quando houver espaço, escrever a palavra em `0x00`, executar a barreira `dmb sy` e retornar `0`.
5. Se o contador terminar sem liberação, retornar `-1` **sem realizar a escrita**.

No RTL documentado, a FIFO assíncrona e o handshake (`cmd_valid`, `cmd_payload`, `cmd_ready`) transferem comandos entre domínios de clock. O `gpu_frame_commit()` solicita a troca de banco, prevista para o VBlank; portanto, **aceitação do comando**, **consumo pelo hardware** e **apresentação na tela** são eventos distintos.

**Comandos inválidos:** o Assembly examinado executa `and r0, r0, #0x1F` em `gpu_drv_spr_id`. Assim, o identificador `32` vira `0`, em vez de produzir um erro explícito. 


### 18.3 Análise de desempenho e utilização de recursos
<p>
  <img width="481" height="485" alt="image" src="https://github.com/user-attachments/assets/ac14ac9c-ae99-4c17-8a6d-751d7f85f0fa" />
  
  *Figura 13. A compilação do projeto no Quartus Prime, elementos lógicos utilizados da placa.*
</p>

Os elementos lógicos e registradores são utilizados na implementação dos circuitos digitais, motores gráficos, decodificação de comandos e unidades de controle. Os recursos de memória estão associados ao armazenamento de sprites, tiles, paletas, framebuffer, OAM e FIFO, entre outras estruturas do sistema.

A implementação apresentou uma ocupação de 20% dos elementos lógicos, 36% dos bits de memória e 28% dos blocos DSP disponíveis. Esses resultados indicam que existe margem de recursos físicos para futuras expansões e melhorias do projeto.
A utilização dos pinos apresentou o maior percentual de ocupação, atingindo 84%, sendo um ponto de atenção para possíveis expansões das interfaces físicas.


<p>
  <img width="1440" height="338" alt="Terminal" src="https://github.com/user-attachments/assets/6c5eeebe-9719-46a2-9cbf-3d10bd0f715d" />

   *Figura 14. Desempenho da aplicação pelo modo --debug, executado diretamente na DE1-SoC durante o funcionamento do jogo.*
</p>


Durante o intervalo analisado, o jogo manteve uma taxa de atualização de 60 FPS, atingindo o dobro da taxa mínima de 30 atualizações por segundo estabelecida pelo Problema 3.
Em relação ao tempo de resposta às entradas do usuário, nenhuma das 68 amostras ultrapassou o limite de 100 ms, considerando o intervalo entre o recebimento da entrada pelo software e a conclusão do commit do quadro.

Durante o intervalo analisado, o jogo manteve uma taxa de atualização de 60 FPS, atingindo o dobro da taxa mínima de 30 atualizações por segundo estabelecida pelo Problema 3.
Em relação ao tempo de resposta às entradas do usuário, nenhuma das 68 amostras ultrapassou o limite de 100 ms, considerando o intervalo entre o recebimento da entrada pelo software e a conclusão do commit do quadro.

<a id="mapa-topico-55"></a>

## 🧪 19. Evidências reproduzíveis — FIFO e modelo de timeout

Esta seção reúne os **testes efetivamente executados pelos autores no **ModelSim Intel FPGA Edition 10.5b**.

### 19.1 FIFO assíncrona — `tb_fifo_cheia.v`

**Resultado: PASSOU.** A compilação de `async_fifo.v` e `tb_fifo_cheia.v` apresentou **0 erros e 0 avisos**. O Transcript registrou: FIFO cheia após 16 escritas (`wfull=1`); escrita adicional bloqueada; FIFO vazia após 16 leituras; e liberação de espaço. A simulação terminou em **2040 ns**, com `RESULTADO FINAL: PASSOU`. O `$finish` encerrou normalmente o testbench.

![Resultado aprovado do testbench de FIFO cheia no ModelSim](docs/evidencias/fifo_cheia_passou.png)

*Figura 15 — Transcript do ModelSim: teste de capacidade, bloqueio e esvaziamento da FIFO, feito em 17/11/2026.*

Reprodução no Transcript do ModelSim, a partir da pasta `tests/modelsim`:

```tcl
vlib work
vlog async_fifo.v tb_fifo_cheia.v
vsim work.tb_fifo_cheia
run -all
```

### 19.2 Modelo comportamental de timeout — `tb_timeout_driver.v`

**Resultado: PASSOU (modelo).** Compilação com **0 erros e 0 avisos**. O Transcript confirma quatro cenários: FIFO livre → envio e retorno `0`; FIFO inicialmente cheia, depois liberada → envio; FIFO permanentemente cheia → retorno `-1` sem escrita; ponte não mapeada → retorno `-1` sem escrita. A simulação terminou em **120 ns**, com `RESULTADO FINAL DO MODELO: PASSOU`.

![Resultado aprovado do modelo de timeout no ModelSim](docs/evidencias/timeout_modelo_passou.png)

*Figura 16 — Transcript do ModelSim: quatro cenários do modelo comportamental de timeout, feito em 17/11/2026.*

Reprodução no Transcript do ModelSim, a partir da pasta `tests/modelsim`:

```tcl
quit -sim
vlog tb_timeout_driver.v
vsim work.tb_timeout_driver
run -all
```

### 19.3 Arquivos para auditoria e reprodução

| Arquivo | Finalidade |
|---|---|
| `tests/modelsim/async_fifo.v` | RTL utilizado no teste de FIFO cheia |
| `tests/modelsim/tb_fifo_cheia.v` | Estímulos e verificações da FIFO |
| `tests/modelsim/tb_timeout_driver.v` | Modelo de teste da lógica de timeout |
| `tests/modelsim/COMO_TESTAR_FIFO.md` e `COMO_TESTAR_TIMEOUT.md` | Instruções de execução |

<a id="mapa-topico-59"></a>

## 🛠️ 20. Melhorias futuras — evolução do jogo e do projeto

As propostas abaixo são **oportunidades de melhoria** a partir da implementação, dos testes e jogabilidade da aplicação/Jogo.

### 20.1 Arquitetura e manutenção

- **Reduzir acoplamento e estado global:** concentrar dados de partida, jogador, inimigos e recursos em estruturas bem definidas, evitando acesso a variáveis internas.
- **Ampliar testes automatizados:** criar testes de lógica para pontuação, progressão de waves, munição, desbloqueio de armas, colisões e ranking.

### 20.2 Experiência de jogo e apresentação

- **Aprimorar a interface:** avaliar indicadores de munição de reserva, avisos de recarga, feedback visual de dano e informações de wave/Boss, respeitando as limitações de texto e sprites da GPU.
- **Variar inimigos e padrões de ataque:** estudar novos comportamentos e níveis de dificuldade sem exceder o orçamento de 32 slots OAM.
- **Melhorar animações e efeitos:** adicionar transições ou efeitos apenas após medir o custo em tiles, paleta, sprites e desempenho.
- **Aprimorar persistência e usabilidade:** validar o ranking em reinícios, ausência de arquivo e falhas de escrita; tornar as mensagens de erro mais claras.

<a id="mapa-topico-62"></a>

## 🏁 21. Conclusão

A evolução do projeto resultou em um jogo de ação com integração entre software embarcado e lógica programável, controle por teclado e mouse, possibilidade de escolha entre três níveis de dificuldade (fácil, médio e difícil), progressão por cinco waves, chefe final composto por múltiplos sprites, recursos de combate e coleta, telas completas de interface, pontuação persistente e acompanhamento de desempenho. O desenvolvimento também envolveu a otimização de sprites, a compatibilização dos assets com o hardware e a implementação de mecanismos de sincronização na apresentação dos quadros.

Do ponto de vista acadêmico, o projeto contribuiu para o aprofundamento dos conhecimentos em arquitetura de computadores, permitindo colocar em prática conceitos estudados ao longo da disciplina, desde a implementação do datapath até a definição da ISA. Além disso, possibilitou compreender, na prática, como ocorre a comunicação entre software e hardware por meio de um driver desenvolvido em Assembly.

<a id="mapa-topico-63"></a>

## 📚 Referências

- **INTEL / ALTERA.** *DE1-SoC Board User Manual*. Documentação da plataforma DE1-SoC, HPS e FPGA. Disponível em: https://www.terasic.com.tw/cgi-bin/page/archive.pl?Language=English&CategoryNo=165&No=836
- **INTEL / ALTERA.** *Avalon Interface Specifications*. Documentação das interfaces de barramento, registradores e controle de fluxo. Disponível em: https://docs.altera.com/r/docs/683091/22.3/avalon-interface-specifications/introduction-to-the-avalon-interface-specifications
- **ADAMS, V. Hunter. VGA Driver in Verilog. [S. l.], [s. d.].** Disponível em: https://vanhunteradams.com/DE1/VGA_Driver/Driver.html. Acesso em: 24 ago. 2026.
- **PATTERSON, David A.; HENNESSY, John L.** Computer Organization and Design: The Hardware/Software Interface, ARM Edition. [S. l.]: Morgan Kaufmann, 2016. (The Morgan Kaufmann Series in Computer Architecture and Design).

---
