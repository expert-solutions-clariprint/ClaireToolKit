// Portable advisory file lock helper for LibLocale.
// The lock is acquired on a separate descriptor before the output file is
// opened in write mode, so no truncation can happen before the lock is held.
#include <claire.h>
#include <Kernel.h>
#include <Core.h>
#include <fcntl.h>
#include <sys/file.h>
#include <unistd.h>
#include "../include/locks.h"

extern "C" CL_INT locale_acquire_path_lock(char *path) {
	int fd = open(path, O_RDWR | O_CREAT, 0644);
	if (fd < 0)
		return -1;
	if (flock(fd, LOCK_EX) != 0) {
		close(fd);
		return -1;
	}
	return (CL_INT)fd;
}

extern "C" void locale_release_path_lock(CL_INT fd) {
	if (fd >= 0) {
		flock((int)fd, LOCK_UN);
		close((int)fd);
	}
}
