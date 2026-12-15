#include "image.h"
#include <getopt.h>
#include <stdio.h>
#include <stdlib.h>
#include <stdbool.h>

#define HELP "sim: S-MIPS simulator and debugger\n" \
  "\n" \
  "Usage: sim [OPTIONS] image\n" \
  "\n" \
  "-h: Print this help\n" \
  "-d: Debug the given program\n" \
  "\n"

int main(int argc, char **args) {
  bool doneargs = false;
  char *imagename, *err = NULL;
  FILE *imagefile = NULL;
  struct Image image;

  while(!doneargs) {
    switch(getopt(argc, args, "hd")) {
    case 'h':
      printf(HELP);
      return EXIT_SUCCESS;

    case 'd':
      break;
      
    case '?':
      fprintf(stderr, "sim: unrecognized option: %s\n", args[optopt]);
      return EXIT_FAILURE;
    
    case -1:
    default:
      doneargs = true;
      break;
    }
  }

  if(optind >= argc) {
    fprintf(stderr, "sim: image was not specified\n");
    return EXIT_FAILURE;
  }

  if(optind < argc-1) {
    fprintf(stderr, "sim: too many arguments\n");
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

  image_dump(&image, stdout);
  
  return EXIT_SUCCESS;

abort:

  if(imagefile == NULL) {
    return EXIT_FAILURE;
  }
  
  fclose(imagefile);

  image_free(&image);

  return EXIT_FAILURE;
}
