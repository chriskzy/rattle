// SPDX-License-Identifier: Apache-2.0
#include <stddef.h>
#include <sys/stat.h>
#include <fcntl.h>
_Static_assert(sizeof(struct stat) == 144, "Darwin stat extent");
_Static_assert(_Alignof(struct stat) == 8, "Darwin stat alignment");
_Static_assert(offsetof(struct stat, st_mode) == 4, "Darwin stat mode offset");
_Static_assert(offsetof(struct stat, st_ino) == 8, "Darwin stat inode offset");
_Static_assert(offsetof(struct stat, st_size) == 96, "Darwin stat size offset");
_Static_assert(O_DIRECTORY == 0x00100000, "Darwin directory open flag");
_Static_assert(AT_SYMLINK_NOFOLLOW == 0x20, "Darwin nofollow flag");
_Static_assert(AT_REMOVEDIR == 0x80, "Darwin rmdir flag");
int main(void) { return 0; }
