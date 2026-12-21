// Portable advisory file lock helper for LibLocale (lock before truncation)
#ifndef CLAIREH_LibLocale_locks
#define CLAIREH_LibLocale_locks

#include <claire.h>

extern "C" CL_INT locale_acquire_path_lock(char *path);
extern "C" void locale_release_path_lock(CL_INT fd);

#endif
