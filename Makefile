HAREFLAGS=

.PHONY: all smips-sim smips-asm

all: smips-sim smips-asm

smips-sim:
	hare build $(HAREFLAGS) -o $@ cmd/sim

smips-asm:
	hare build $(HAREFLAGS) -o $@ cmd/asm
