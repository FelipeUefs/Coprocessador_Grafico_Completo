# Build da versao modularizada (corrigido no teste).
# Na DE1-SoC: make | Cross: make CC=arm-linux-gnueabihf-gcc
CC     ?= gcc
CFLAGS ?= -Wall -Wextra -O2 -std=gnu99 -no-pie -I. -Iinclude
LIBS    = -pthread -lm -lrt
SRC     = src/main.c gpu_hl.c platform_linux.c gpu_driver.s gpu_debug.c
MODULES := $(wildcard src/game/*.c)

jogo: $(SRC) $(MODULES) include/gpu.h include/platform.h include/telas.h
	$(CC) $(CFLAGS) -o $@ $(SRC) $(LIBS)

clean:
	rm -f jogo

.PHONY: clean
