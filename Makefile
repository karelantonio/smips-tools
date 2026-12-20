.PHONY: smips-sim

smips-sim:
	hare build -o $@ cmd/sim

smips-asm: asm.c
	cc -g --std=c89 -Wall -o $@ $^
