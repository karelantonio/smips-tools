#include "vm.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define REG_V0 2
#define REG_A0 4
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
    sprintf(buf, "lw $%s, %d($%s)", regname(instr->rt), instr->imm, regname(instr->rs));
  }else if(o==0x2B) {
    sprintf(buf, "sw $%s, %d($%s)", regname(instr->rt), instr->imm, regname(instr->rs));
  }else if(o==0x20) {
    sprintf(buf, "lb $%s, %d($%s)", regname(instr->rt), instr->imm, regname(instr->rs));
  }else if(o==0x24) {
    sprintf(buf, "lbu $%s, %d($%s)", regname(instr->rt), instr->imm, regname(instr->rs));
  }else if(o==0x28) {
    sprintf(buf, "sb $%s, %d($%s)", regname(instr->rt), instr->imm, regname(instr->rs));
  }else if(o==0x04) {
    sprintf(buf, "beq $%s, $%s, %d", regname(instr->rs), regname(instr->rt), instr->imm);
  }else if(o==0x05) {
    sprintf(buf, "bne $%s, $%s, %d", regname(instr->rs), regname(instr->rt), instr->imm);
  }else if(o==0x02) {
    sprintf(buf, "j %d", instr->addr);
  }else if(o==0x03) {
    sprintf(buf, "jal %d", instr->addr);
  }else if(o==0x00 && f==0x08) {
    sprintf(buf, "jr $%s", regname(instr->rs));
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

static void handle_syscall(struct VmState *vm) {
  switch(vm->reg[REG_V0]) {
  case 11:
    if(vm->out != NULL) {
      fprintf(vm->out, "%c", vm->reg[REG_A0]&0xff);
      fflush(vm->out);
    }
    break;
  case 10:
    vm->halted = true;
    break;
  default:
    /* Ignore */
    break;
  }
}

static int32_t sign_ext(int32_t n) {
  int bit = (n>>15)&1;
  return ( (-bit) << 16) | (n & 0xffff);
}

static int32_t zero_ext(int32_t n) {
  return n&0xffff;
}

static int32_t sign_ext8(int32_t n) {
  int bit = (n>>7)&1;
  return ((-bit) << 8) | (n & 0xff);
}

static int32_t zero_ext8(int32_t n) {
  return n&0xff;
}

static int32_t peekb(struct VmState *vm, int32_t addr) {
  int bank = addr&0b11;
  int32_t word = vm_peekw(vm, addr);
  return (word>>(4*bank))&0xff;
}

void vm_step(struct VmState *vm) {
  struct Instruction i = vm_peeki(vm);
  int o = i.op, f = i.funct;
  int32_t rs = i.rs, rd = i.rd, rt = i.rt, shamt = i.shamt;
  int32_t imm = i.imm;

  /* Point to the next instruction after fetch */
  vm->pc += 4;

  
#define R vm->reg

  /* Is an arithmetic/simple */
  if(o==0x00) {

    switch(f) {
    case 0x20: /* add */
      R[rd] = R[rs] + R[rt];
      break;
    case 0x21: /* addu */
      R[rd] = R[rs] + R[rt];
      break;
    case 0x22: /* sub */
      R[rd] = R[rs] - R[rt];
      break;
    case 0x24: /* and */
      R[rd] = R[rs] & R[rt];
      break;
    case 0x25: /* or */
      R[rd] = R[rs] | R[rt];
      break;
    case 0x2A: /* slt */ 
      R[rd] = (R[rs] < R[rt]) ? 1 : 0;
      break;
    case 0x00: /* sll */
      R[rd] = R[rt] << shamt;
      break;
    case 0x02: /* srl */
      R[rd] = ( (uint32_t) R[rt] ) >> shamt;
      break;
    case 0x08: /* jr */
      vm->pc = R[rs];
      break;
    case 0x0C: /* syscall */

      handle_syscall(vm);
      
      break;
    default:
      /* Invalid instruction */
      vm->halted = true;
    }


    R[0] = 0;
    return;
  }

  switch(o) {
  case 0x08: /* addi */
    R[rt] = R[rs] + sign_ext(imm);
    break;
  case 0x0A: /* slti */
    R[rt] = (R[rs] < sign_ext(imm)) ? 1 : 0;
    break;
  case 0x0C: /* andi */
    R[rt] = R[rs] & zero_ext(imm);
    break;
  case 0x0D: /* ori */
    R[rt] = R[rs] | zero_ext(imm);
    break;
  case 0x0F: /* lui */
    R[rt] = imm<<16;
    break;
  case 0x23: /* lw */
    R[rt] = vm_peekw(vm, sign_ext(imm) + R[rs]);
    break;
  case 0x2B: /* sw */
    vm_pokew(vm, sign_ext(imm) + R[rs], R[rt]);
    break;
  case 0x20: /* lb */
    R[rt] = sign_ext8(peekb(vm, sign_ext(imm) + R[rs]));
    break;
  case 0x24: /* lbu */
    R[rt] = peekb(vm, sign_ext(imm) + R[rs]);
    break;
  case 0x28: /* sb */
    vm_pokeb(vm, sign_ext(imm) + R[rs], R[rt]&0xff);
    break;
  case 0x04: /* beq */
    if(R[rs] == R[rt]) {
      vm->pc += sign_ext(imm)<<2;
    }
    break;
  case 0x05: /* bne */
    if(R[rs] != R[rt]) {
      vm->pc += sign_ext(imm)<<2;
    }
    break;
  case 0x02: /* jump */
    vm->pc = (vm->pc & (0b1111<<28)) | (i.addr<<2);
    break;
  case 0x03: /* jal */
    R[REG_RA] = vm->pc;
    vm->pc = (vm->pc & (0b1111<<28)) | (i.addr<<2);
    break;
  case 0x09: /* addiu */
    R[rt] = R[rs] + sign_ext(imm);
    break;
  default:
    /* Invalid instruction */
    vm->halted = true;
  }

  R[0] = 0;

#undef R
}


void vm_pokew(struct VmState *vm, int addr, int data) {
  uint8_t *base;
  
  addr = (addr%vm->memsz)&~0b11;
  base = vm->mem+addr;

  base[0] = (data>>0)&0xff;
  base[1] = (data>>8)&0xff;
  base[2] = (data>>16)&0xff;
  base[3] = (data>>24)&0xff;
}

void vm_pokeb(struct VmState *vm, int addr, uint8_t data) {
  vm->mem[addr%vm->memsz] = data;
}
