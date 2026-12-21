.PHONY: all smips-sim smips-asm

all: smips-sim smips-asm

smips-sim:
	hare build -o $@ cmd/sim

smips-asm:
	hare build -o $@ cmd/asm
