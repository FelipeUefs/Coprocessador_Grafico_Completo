# Build da versao modularizada (compilacao unificada dos modulos de jogo).
# Na DE1-SoC: make | Cross: make CC=arm-linux-gnueabihf-gcc
CC     ?= gcc
CFLAGS ?= -Wall -Wextra -O2 -std=gnu99 -no-pie -I.
LIBS    = -pthread -lm -lrt
GAME_MODULES := $(wildcard src/*.c)
SRC     = main.c gpu_hl.c platform_linux.c gpu_driver.s

jogo: $(SRC) $(GAME_MODULES) gpu.h platform.h telas.h
	$(CC) $(CFLAGS) -o $@ $(SRC) $(LIBS)

clean:
	rm -f jogo

.PHONY: clean
