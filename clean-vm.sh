#!/usr/bin/env bash
set -e
rm -rf /home/builder/0xOS-tmp /home/builder/0xwork /home/builder/0xprofile/out
rm -rf /var/cache/pacman/pkg/*
rm -f /home/builder/0xOS/*.iso
df -h
echo "TEMIZLIK TAMAM"