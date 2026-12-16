#include "image.h"
#include <assert.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <string.h>
#include <stdbool.h>
#include <stdint.h>


static char *resize_buffer(char *buf, int oldsz, int newsz) {
  buf = realloc(buf, newsz*sizeof(char));

  if(newsz<=oldsz) {
    return buf;
  }

  memset(buf+oldsz, 0, newsz-oldsz);

  return buf;
}


static char *ensure_buffer_size(char *buf, int *sz, int ptr) {
  int mx = *sz>=ptr ? *sz : ptr;
  buf = resize_buffer(buf, *sz, mx);
  *sz = mx;
  return buf;
}


static void putword_le(struct Image *img, int ptr, int64_t wd) {
  char *base;
  img->data = ensure_buffer_size(img->data, &img->len, ptr+4);
  base = img->data+ptr;
  base[0] = (wd>>0)&0xff;
  base[1] = (wd>>8)&0xff;
  base[2] = (wd>>16)&0xff;
  base[3] = (wd>>24)&0xff;
}


struct Image image_parse(FILE *file, char **err) {
  struct Image res = { .data = NULL, .len = 0 };
  char *tok;
  char *txt = NULL;
  int txtsz;
  char buf[BUFSIZ];
  int rd;
  bool readdone = false;
  int ptr = 0;
  int word;

  while(!readdone) {
    switch((rd = fread(buf, 1, BUFSIZ, file))) {
    case 0:
      readdone = true;

      /* nul terminator */
      txt = realloc(txt, txtsz+1);
      txt[txtsz] = 0;

      break;
    case -1:
      if(err != NULL) asprintf(err, "Could not read image: %s", strerror(errno));
      free(txt);
      return res;
    default:
      txt = realloc(txt, txtsz+rd);
      memcpy(txt+txtsz, buf, rd);
      txtsz += rd;
      break;
    }
  }

  /* Read version (3.0) */
  tok = strtok(txt, " \r\n");

  if(strcmp(tok, "v3.0") != 0) {
    if(err != NULL) asprintf(err, "Unsupported image version: %s", tok);
    free(txt);
    return res;
  }

  /* Base (hex) */
  tok = strtok(NULL, " \r\n");

  if(strcmp(tok, "hex") != 0) {
    if(err != NULL) asprintf(err, "Unsupported base: %s, only hex is supported", tok);
    free(txt);
    return res;
  }

  /* Size */
  tok = strtok(NULL, " \r\n");

  if(strcmp(tok, "words")) {
    if(err != NULL) asprintf(err, "Unsupported size: %s, only words is supported", tok);
    free(txt);
    return res;
  }

  /* Addressed */
  tok = strtok(NULL, " \r\n");

  if(strcmp(tok, "addressed") != 0) {
    if(err != NULL) asprintf(err, "Unsupported mode: %s, addressed was expected", tok);
    free(txt);
    return res;
  }

  /* Read the items */
  while((tok = strtok(NULL, " \r\n")) != NULL) {

    if(tok[strlen(tok)-1] == ':') {
      /* It is a marker */

      switch(sscanf(tok, "%x:", &ptr)){
      case 0:
        if(err != NULL) asprintf(err, "Invalid sequence, expected an address: %s", tok);
        free(txt);
        return res;
      case -1:
        assert(0); /* Shouldnt happen */
      default:
        /* OK */
        ptr *= 4;
        break;
      }

    } else {
      /* Must be an integer */

      switch(sscanf(tok, "%x", &word)){
      case 0:
        if(err != NULL) asprintf(err, "Invalid sequence, expected an hex word: %s", tok);
        free(txt);
        return res;
      case -1:
        assert(0); /* Shouldnt happen */
      default:
        /* OK */
        break;
      }

      /* TODO: Shall we check for alignmnent here? */

      /* Write the word */
      putword_le(&res, ptr, word);
      ptr += 4;
    }
  }

  return res;
}

void image_free(struct Image *img) {
  free(img->data);
  img->data = NULL;
  img->len = 0;
}

void image_dump(struct Image *img, FILE *f) {
  int i, shft, num;
  uint32_t val;
  
  fprintf(f, "v3.0 hex words addressed\n000:");
  for(i = 0; i<img->len; i+=4) {
    num = 0;
    for(shft = 0; shft < 4; shft++) {
      val = img->data[i+shft]&0xff;
      num |= val<<(8*shft);
    }
    fprintf(f, " %08x", num);
  }
  fprintf(f, "\n");
}
