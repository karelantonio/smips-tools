#ifndef VM_H_
#define VM_H_


#include "image.h"
#include <stdbool.h>


struct VmState {
  unsigned char *mem;
  int memsz;
  FILE *out; /* nullable, for syscall(11) */
  int pc;
  int reg[32];
  int flags; /* For controlling the behaviour, not used rn */

  /* v defaults */
  int def_pc;
  int def_sp;
  int def_gp;
  
  bool halted;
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


/* Like vm_pokeb but stores a single byte */
void vm_pokeb(struct VmState *, int addr, unsigned char data);

#endif
