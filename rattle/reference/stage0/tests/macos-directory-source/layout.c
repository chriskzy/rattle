// SPDX-License-Identifier: Apache-2.0
#include <stddef.h>
#include <sys/attr.h>
#include <unistd.h>
_Static_assert(sizeof(struct attrlist) == 24, "Darwin attrlist extent");
_Static_assert(_Alignof(struct attrlist) == 4, "Darwin attrlist alignment");
_Static_assert(offsetof(struct attrlist, commonattr) == 4, "commonattr offset");
_Static_assert(sizeof(attribute_set_t) == 20, "returned attribute extent");
_Static_assert(sizeof(attrreference_t) == 8, "name reference extent");
_Static_assert(ATTR_BIT_MAP_COUNT == 5, "bitmap group count");
_Static_assert((ATTR_CMN_NAME | ATTR_CMN_RETURNED_ATTRS) == 0x80000001, "required attributes");
int main(void) { return 0; }
