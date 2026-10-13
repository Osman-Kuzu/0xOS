CC      ?= gcc
PREFIX  ?= /usr/local
CFLAGS  ?= -std=c11 -O2 -Wall -Wextra -Werror
CFLAGS  += -D_GNU_SOURCE
LDLIBS  := -lalpm

HAVE_ALPM := $(shell echo | $(CC) -E -include alpm.h - >/dev/null 2>&1 && echo yes || echo no)
ifeq ($(HAVE_ALPM),no)
$(error libalpm gelistirme dosyalari yok: sudo pacman -S pacman base-devel)
endif

all: 0xpm

0xpm: 0xpm.c
	$(CC) $(CFLAGS) -o $@ $< $(LDLIBS)

debug: CFLAGS += -g -fsanitize=address,undefined -fno-omit-frame-pointer
debug: 0xpm

install: 0xpm
	install -Dm755 0xpm $(DESTDIR)$(PREFIX)/bin/0xpm

clean:
	rm -f 0xpm

.PHONY: all debug install clean
