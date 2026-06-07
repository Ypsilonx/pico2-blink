@echo off
.cargo\picotool\picotool.exe uf2 convert "%~1" -t elf --family rp2350-arm-s target\firmware.uf2
.cargo\picotool\picotool.exe load -v -x target\firmware.uf2