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

void vm_reset(struct VmState *vm) {
  int i;

  vm->halted = false;
  vm->pc = vm->def_pc;
  for(i = 0; i<32; i++) {
    vm->reg[i] = 0;
  }
  vm->reg[REG_SP] = vm->def_sp;
  vm->reg[REG_GP] = vm->def_gp;
}

struct Instruction vm_peeki(struct VmState *vm) {
  int wd = vm_peekw(vm, vm->pc);
  struct Instruction res;

  res.op = (wd >> 26) & 0b111111;
  res.rs = (wd >> 21) & 0b11111;
  res.rt = (wd >> 16) & 0b11111;
  res.rd = (wd >> 11) & 0b11111;
  res.shamt = (wd >> 6) & 0b11111;
  res.funct = wd & 0b111111;

  res.imm = wd & 0xffff;
  res.addr = wd & 0x3ffffff;

  return res;
}

static char *regname(int reg) {
  switch(reg) {
  case 0:
    return "zero";
  case 1:
    return "at";
  case 2:
    return "v0";
  case 3:
    return "v1";
  case 4:
    return "a0";
  case 5:
    return "a1";
  case 6:
    return "a2";
  case 7:
    return "a3";
  case 8:
    return "t0";
  case 9:
    return "t1";
  case 10:
    return "t2";
  case 11:
    return "t3";
  case 12:
    return "t4";
  case 13:
    return "t5";
  case 14:
    return "t6";
  case 15:
    return "t7";
  case 16:
    return "s0";
  case 17:
    return "s1";
  case 18:
    return "s2";
  case 19:
    return "s3";
  case 20:
    return "s4";
  case 21:
    return "s5";
  case 22:
    return "s6";
  case 23:
    return "s7";
  case 24:
    return "t8";
  case 25:
    return "t9";
  case 26:
    return "k0";
  case 27:
    return "k1";
  case 28:
    return "gp";
  case 29:
    return "sp";
  case 30:
    return "fp";
  case 31:
    return "ra";
  default:
    return "";
  }
}

const char *strinstr(struct Instruction *instr) {
  static char buf[1024];
  char *name;
  int o = instr->op, f = instr->funct;

  if(o==0x00 && f==0x20) {
    sprintf(buf, "and $%s, $%s, $%s", regname(instr->rd), regname(instr->rs), regname(instr->rt));
  }else if(o==0x00 && f==0x22) {
    sprintf(buf, "sub $%s, $%s, $%s", regname(instr->rd), regname(instr->rs), regname(instr->rt));
  }else if(o==0x00 && f==0x24) {
    sprintf(buf, "and $%s, $%s, $%s", regname(instr->rd), regname(instr->rs), regname(instr->rt));
  }else if(o==0x00 && f==0x25) {
    sprintf(buf, "or $%s, $%s, $%s", regname(instr->rd), regname(instr->rs), regname(instr->rt));
  }else if(o==0x00 && f==0x2a) {
    sprintf(buf, "slt $%s, $%s, $%s", regname(instr->rd), regname(instr->rs), regname(instr->rt));
  }else if(o==0x00 && f==0x00) {
    sprintf(buf, "sll $%s, $%s, %d", regname(instr->rd), regname(instr->rs), instr->shamt);
  }else if(o==0x00 && f==0x02) {
    sprintf(buf, "srl $%s, $%s, %d", regname(instr->rd), regname(instr->rs), instr->shamt);
  }else if(o==0x00 && f==0x22) {
    sprintf(buf, "sub $%s, $%s, $%s", regname(instr->rd), regname(instr->rs), regname(instr->rt));
  }else if(o==0x08) {
    sprintf(buf, "addi $%s, $%s, %d", regname(instr->rt), regname(instr->rs), instr->imm);
  }else if(o==0x0A) {
    sprintf(buf, "slti $%s, $%s, %d", regname(instr->rt), regname(instr->rs), instr->imm);
  }else if(o==0x0C) {
    sprintf(buf, "andi $%s, $%s, %d", regname(instr->rt), regname(instr->rs), instr->imm);
  }else if(o==0x0D) {
    sprintf(buf, "ori $%s, $%s, %d", regname(instr->rt), regname(instr->rs), instr->imm);
  }else if(o==0x0F) {
    sprintf(buf, "lui $%s, %d", regname(instr->rt), instr->imm);
  }else if(o==0x23) {
    sprintf(buf, "lw $%s, %d(%s)", regname(instr->rt), instr->imm, regname(instr->rs));
  }else if(o==0x2B) {
    sprintf(buf, "sw $%s, %d(%s)", regname(instr->rt), instr->imm, regname(instr->rs));
  }else if(o==0x20) {
    sprintf(buf, "lb $%s, %d(%s)", regname(instr->rt), instr->imm, regname(instr->rs));
  }else if(o==0x24) {
    sprintf(buf, "lbu $%s, %d(%s)", regname(instr->rt), instr->imm, regname(instr->rs));
  }else if(o==0x28) {
    sprintf(buf, "sb $%s, %d(%s)", regname(instr->rt), instr->imm, regname(instr->rs));
  }else if(o==0x04) {
    sprintf(buf, "beq $%s, %s, %d", regname(instr->rs), regname(instr->rt), instr->imm);
  }else if(o==0x05) {
    sprintf(buf, "bne $%s, %s, %d", regname(instr->rs), regname(instr->rt), instr->imm);
  }else if(o==0x02) {
    sprintf(buf, "j %d", instr->addr);
  }else if(o==0x03) {
    sprintf(buf, "jal %d", instr->addr);
  }else if(o==0x00 && f==0x08) {
    sprintf(buf, "jr %s", regname(instr->rs));
  }else if(o==0x00 && f==0x0C) {
    sprintf(buf, "syscall");
  }else if(o==0x00 && f==0x21) {
    sprintf(buf, "addu $%s, $%s, $%s", regname(instr->rd), regname(instr->rs), regname(instr->rt));
  }else if(o==0x09) {
    sprintf(buf, "addiu $%s, $%s, %d", regname(instr->rt), regname(instr->rs), instr->imm);
  }else{
    sprintf(buf, "");
  }
  
  return buf;
}

int vm_peekw(struct VmState *st, int addr) {
  /* Little endiann */
  unsigned char *base = st->mem + ((addr%st->memsz)&~0b11);
  int res = 0, i = 0;

  for(; i<4; i++) {
    res |= base[i]<<(8*i);
  }

  return res;
}
