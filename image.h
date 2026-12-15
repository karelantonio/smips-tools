#ifndef IMAGE_H_
#define IMAGE_H_

#include <stdio.h>

struct Image {
  char *data;
  int len;
};

/* Parses the given image, if it encounters
  any invalid sequence it aborts and just stores
  the data up to that point. The error message
  is stored in the second parameter, if not NULL.
  The user is responsible for freeing it, and for
  closing the file, and calling image_free */
struct Image image_parse(FILE *, char **);

/* Frees the data field */
void image_free(struct Image *);

/* Dumps the given Image to a file */
void image_dump(struct Image *, FILE *);

#endif
