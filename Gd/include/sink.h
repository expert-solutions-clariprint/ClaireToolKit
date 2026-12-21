#ifndef CLAIRE_GD_SINK_H
#define CLAIRE_GD_SINK_H

#include <gd.h>

extern void gdImagePngPort(gdImagePtr im, PortObject* p);
extern void gdImageJpegPort(gdImagePtr im, PortObject* p, int qual);

#endif
