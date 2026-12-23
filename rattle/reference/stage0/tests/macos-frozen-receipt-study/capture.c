// SPDX-License-Identifier: LicenseRef-MITNC-1.0
#include <assert.h>
#include <fcntl.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>
_Static_assert(sizeof(struct stat)==144, "Darwin arm64 stat size");
_Static_assert(offsetof(struct stat,st_dev)==0, "dev");
_Static_assert(offsetof(struct stat,st_mode)==4, "mode");
_Static_assert(offsetof(struct stat,st_nlink)==6, "nlink");
_Static_assert(offsetof(struct stat,st_ino)==8, "ino");
_Static_assert(offsetof(struct stat,st_size)==96, "size");
static void printstat(const char* key,int fd) {
    struct stat s;memset(&s,0,sizeof(s));assert(fstat(fd,&s)==0);printf("%s",key);
    for(size_t i=0;i<sizeof(s);i++)printf(" %u",((const unsigned char*)&s)[i]);puts("");
}
int main(void) {
    char path[]="frozen-capture.XXXXXX";assert(mkdtemp(path));assert(chmod(path,0700)==0);
    int directory=open(path,O_RDONLY|O_DIRECTORY|O_CLOEXEC);assert(directory>=0);printf("dir %d\n",directory);
    printstat("parent",directory);
    const char* name=".rattled-frozen";
    const int create_flags=O_WRONLY|O_CREAT|O_EXCL|O_NOFOLLOW|O_CLOEXEC;
    const int read_flags=O_RDONLY|O_NOFOLLOW|O_CLOEXEC;
    assert(create_flags==0x01000b01 && read_flags==0x01000100);
    int writer=openat(directory,name,create_flags,0600);assert(writer>=0);printf("writer %d\n",writer);
    unsigned char content[]={100,101,102,103,104};
    ssize_t wrote=write(writer,content,sizeof(content));assert(wrote==5);printf("wrote %zd\n",wrote);
    assert(fchmod(writer,0400)==0);printstat("first",writer);
    int reader=openat(directory,name,read_flags,0);assert(reader>=0 && reader!=writer);printf("reader %d\n",reader);
    printstat("second", reader);
    int status=fcntl(reader,F_GETFL);int descriptor=fcntl(reader,F_GETFD);
    assert(status>=0 && descriptor>=0 && (status&3)==O_RDONLY && (descriptor&FD_CLOEXEC));
    printf("flags %d %d\n",status,descriptor);
    assert(unlinkat(directory,name,0)==0);assert(close(writer)==0);printstat("final",reader);
    unsigned char got[5];assert(pread(reader,got,5,0)==5 && memcmp(content,got,5)==0);
    printf("readback");for(size_t i=0;i<sizeof(got);i++)printf(" %u",got[i]);puts("");
    assert(close(reader)==0 && close(directory)==0 && rmdir(path)==0);
    return 0;
}
