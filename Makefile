sim: sim.c image.c image.h vm.c vm.h
	cc -g --std=c89 -Wall -o $@ $^
