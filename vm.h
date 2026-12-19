#ifndef VM_H_
#define VM_H_


#include "image.h"
#include <stdbool.h>
#include <stdint.h>



struct Instruction {
  uint32_t addr;
  uint16_t imm;
  uint8_t op, rs, rt, rd, shamt, funct;
};


struct VmState {
  uint8_t *mem;
  int memsz;
  FILE *out; /* nullable, for syscall(11) */
  uint32_t pc;
  int32_t reg[32];
  int flags; /* For controlling the behaviour, not used rn */

  /* v defaults */
  int32_t def_pc;
  int32_t def_sp;
  int32_t def_gp;
  
  bool halted, bufferout;
};


/* Create a new virtual machine with the given
 memory size, and filled with zeroes. The image,
 if specified, is copied to the memory. If the
 image is larger than the memory size then it is
 truncated to fit in memory. The user is responsible
 for freeing the memory, with vm_free. The FILE arg,
 if specified, will let the program write (via syscall
 11) to it, otherwise those syscalls are ignored. */
void vm_make(struct VmState *st, int memsz, struct Image *img, FILE *out, int flags);

/* Do a step on the program */
void vm_step(struct VmState *st);

/* Set the virtual machine to its default values,
 i.e, set the PC, SP, GP to defaults (the other registers
 are set to zero), memory is intentinally left intact */
void vm_reset(struct VmState *);


/* Free the memory of the virtual machine */
void vm_free(struct VmState *);


/* Take a peek into the memory, The memory reads are
 4-aligned, that means that it will return the aligned
 word that contains the given byte. By default if addr
 is bigger than memory it is mod-ed but on a simulated
 program it might vary, e.g it might cause an abort
 (btw not implemented yet) */
int vm_peekw(struct VmState *, int addr);


/* Like vm_peekw but stores the given data. Take care
 because if data is not aigned then the written word
 is the one that contains the aligned address (e.g
 writing to the address 1 does not modify 1,2,3,4, but
 0,1,2,3) */
void vm_pokew(struct VmState *, int addr, int data);


/* Peek the given decoded instruction that PC points to */
struct Instruction vm_peeki(struct VmState *);


/* Like vm_pokeb but stores a single byte */
void vm_pokeb(struct VmState *, int addr, uint8_t data);


/* Convert the given instruction to a human readable one
 The string is statically allocated and overwritten by
 subsequent calls, returns "" (empty) if invalid */
const char *strinstr(struct Instruction *);

/* The result is statically allocated */
const char *regname(int reg);

#endif
