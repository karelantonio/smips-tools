#include "vm.h"
#include <stdlib.h>
#include <string.h>

#define REG_GP 28
#define REG_SP 29
#define REG_RA 31


void vm_make(struct VmState *st, int memsz, struct Image *img, FILE *out, int flags) {
  /* The memory */
  unsigned char *data = calloc(memsz, 1);
  memcpy(data, img->data, memsz<=img->len ? memsz : img->len);
  
  *st = (struct VmState){
    .mem = data,
    .memsz = memsz,
    .out = out,
    .pc = 0,
    .reg = {
      0, 0, 0, 0, 0, 0, 0, 0,
      0, 0, 0, 0, 0, 0, 0, 0,
      0, 0, 0, 0, 0, 0, 0, 0,
      0, 0, 0, 0, 0x1800, 0x3ffc, 0, 0,
    },
    .flags = flags,
    .def_pc = 0x0,
    .def_sp = 0x3ffc,
    .def_gp = 0x1800,
    .halted = true,
  };
}

void vm_free(struct VmState *vm) {
  free(vm->mem);
}
