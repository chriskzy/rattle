// SPDX-License-Identifier: Apache-2.0
#include <fcntl.h>
#include <errno.h>
_Static_assert(F_DUPFD == 0, "Darwin duplicate");
_Static_assert(F_GETFD == 1 && F_SETFD == 2, "Darwin descriptor flag commands");
_Static_assert(F_GETFL == 3 && F_SETFL == 4, "Darwin status flag commands");
_Static_assert(F_DUPFD_CLOEXEC == 67, "Darwin CLOEXEC duplicate");
_Static_assert(FD_CLOEXEC == 1, "Darwin CLOEXEC flag");
_Static_assert(O_NONBLOCK == 4, "Darwin NONBLOCK flag");
_Static_assert(EAGAIN == 35 && EBADF == 9 && EINVAL == 22, "Darwin errno");
int main(void) { return 0; }
