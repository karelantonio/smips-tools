#include "image.h"
#include "vm.h"
#include <assert.h>
#include <getopt.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdbool.h>

#define HELP "smips-sim: S-MIPS smips simulator and debugger\n" \
  "\n" \
  "Usage: smips-sim [OPTIONS] image\n" \
  "\n" \
  "-h: Print this help\n" \
  "-d: Debug the given program\n" \
  "-m SIZE: Set the memory size, must be a power of 2\n" \
  "-s ADDR: Set the default stack pointer (0x3ffc)\n" \
  "-g ADDR: Set the default global pointer (0x1800)\n" \
  "-q: Quiet mode, disable syscall 11\n" \
  "-p ADDR: Default program counter (0)\n" \
  "-e: Echo to stderr the instructions being executed\n" \
  "-i COUNT: Abort if executed more than COUNT instructions\n" \
  "-x: Print a small summary at the end with total instruction excd\n" \
  "-u: Output is unbuffered (flush on each write)\n" \
  "\n"

int main(int argc, char **args) {
  bool doneargs = false;
  char *imagename, *err = NULL;
  FILE *imagefile = NULL;
  struct Image image = { .data = NULL, .len = 0 };
  struct VmState vm = { .mem = NULL, .memsz = 0 };
  int memsz = 1<<16, defsp = 0x3ffc, defgp = 0x1800, defpc = 0;
  bool quiet = false, echo = false, summary = false, bufferout = true;
  int maxinst = -1, instrcount = 0;


  while(!doneargs) {
    switch(getopt(argc, args, "hdeqxui:m:s:g:p:")) {
    case 'x':
      summary = true;
      break;

    case 'u':
      bufferout = false;
      break;

    case 'e':
      echo = true;
      break;
    
    case 'p':
      if(sscanf(optarg, "%i", &defpc)<=0) {
        fprintf(stderr, "smips-sim: program counter is invalid\n");
        goto abort;
      }
      /* TODO: Check if it is a multiple of 4 */
      break;

    case 'i':
      if(sscanf(optarg, "%i", &maxinst)<=0 || maxinst<0) {
        fprintf(stderr, "smips-sim: max instruction count is invalid");
        goto abort;
      }
      break;
      
    case 'm':
      if(sscanf(optarg, "%i", &memsz)<=0) {
        fprintf(stderr, "smips-sim: memory size is invalid\n");
        goto abort;
      }
      if(memsz != (memsz&(-memsz))) {
        fprintf(stderr, "smips-sim: memory size is not a power of 2\n");
        goto abort;
      }
      break;

    case 's':
      if(sscanf(optarg, "%i", &defsp)<=0) {
        fprintf(stderr, "smips-sim: default stack pointer is invalid\n");
        goto abort;
      }
      /* TODO: Check if it is a multiple of 4 */
      break;

    case 'g':
      if(sscanf(optarg, "%i", &defgp)<=0) {
        fprintf(stderr, "smips-sim: default global pointer is invalid\n");
        goto abort;
      }
      /* TODO: Check if it is a multiple of 4 */
      break;

    case 'q':
      quiet = true;
      break;
      
    case 'h':
      printf(HELP);
      return EXIT_SUCCESS;

    case 'd':
      assert(0); /* not supported yet */
      break;
      
    case '?':
      return EXIT_FAILURE;
    
    case -1:
    default:
      doneargs = true;
      break;
    }
  }

  if(optind >= argc) {
    fprintf(stderr, "smips-sim: image was not specified\n");
    return EXIT_FAILURE;
  }

  if(optind < argc-1) {
    fprintf(stderr, "smips-sim: too many arguments\n");
    return EXIT_FAILURE;
  }

  imagename = args[optind];

  /* Try to open the file */
  if((imagefile = fopen(imagename, "r")) == NULL) {
    perror("fopen");
    goto abort;
  }

  /* Read the image */
  image = image_parse(imagefile, &err);
  if(err != NULL) {
    fprintf(stderr, "image: %s\n", err);
    goto abort;
  }

  /* Close the handle */
  fclose(imagefile);
  imagefile = NULL;

  /* Run the machine */
  vm_make(&vm, memsz, &image, quiet ? NULL : stdout, 0);
  vm.def_sp = defsp;
  vm.def_gp = defgp;
  vm.def_pc = defpc;
  vm.bufferout = bufferout;
  vm_reset(&vm);

  while(!vm.halted) {
    struct Instruction i = vm_peeki(&vm);

    if(maxinst==0) {
      fprintf(stderr, "smips-sim: program exceeded maximum count of instructions\n");
      goto abort;
    }else if(maxinst > 0) {
      maxinst -= 1;
    }

    if(echo) {
      fprintf(stderr, " --> %s (PC=0x%08X, $%s=0x%X",
              strinstr(&i), vm.pc, regname(i.rd), vm.reg[i.rd]);
      fprintf(stderr, ", $%s=0x%X", regname(i.rs), vm.reg[i.rs]);
      fprintf(stderr, ", $%s=0x%X)\n", regname(i.rt), vm.reg[i.rt]);
    }
    vm_step(&vm);
    instrcount += 1;
  }

  if(summary){
    fprintf(stderr, "Total instructions executed: %d\n", instrcount);
  }

  return EXIT_SUCCESS;

abort:

  if(err != NULL) {
    free(err);
  }

  if(imagefile != NULL) {
    fclose(imagefile);
  }

  image_free(&image);

  vm_free(&vm);

  return EXIT_FAILURE;
}
