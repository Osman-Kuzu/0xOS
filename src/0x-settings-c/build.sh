#!/usr/bin/env bash
# VMde derle: sudo pacman -S --needed base-devel gtk3 meson ninja && cd 0xOS/src/0x-settings-c && meson setup build && ninja -C build && sudo ninja -C build install
set -e
sudo pacman -S --needed base-devel gtk3 meson ninja
meson setup build
ninja -C build
echo "derlendi: build/0x-settings-c"
