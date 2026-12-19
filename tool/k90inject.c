// k90inject: insert LC_LOAD_DYLIB into a thin arm64 Mach-O, keeping the file size.
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#define MH_MAGIC_64 0xfeedfacf
#define FAT_MAGIC 0xcafebabe
#define LC_SEGMENT_64 0x19
#define LC_LOAD_DYLIB 0x0c
#define LC_ID_DYLIB 0x0d
#define LC_LOAD_WEAK_DYLIB 0x18
#define LC_REEXPORT_DYLIB 0x1f

static uint32_t rd32(const uint8_t *p)
{
    return (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
}

static void wr32(uint8_t *p, uint32_t v)
{
    p[0] = (uint8_t)v;
    p[1] = (uint8_t)(v >> 8);
    p[2] = (uint8_t)(v >> 16);
    p[3] = (uint8_t)(v >> 24);
}

static uint8_t *read_file(const char *path, size_t *out)
{
    FILE *f = fopen(path, "rb");
    if (!f) {
        fprintf(stderr, "k90inject: %s: %s\n", path, strerror(errno));
        return NULL;
    }
    if (fseek(f, 0, SEEK_END) != 0) {
        fclose(f);
        return NULL;
    }
    long size = ftell(f);
    rewind(f);
    if (size <= 0) {
        fclose(f);
        return NULL;
    }
    uint8_t *buf = malloc((size_t)size);
    if (!buf || fread(buf, 1, (size_t)size, f) != (size_t)size) {
        free(buf);
        fclose(f);
        return NULL;
    }
    fclose(f);
    *out = (size_t)size;
    return buf;
}

int main(int argc, char **argv)
{
    if (argc < 3) {
        fprintf(stderr, "usage: k90inject BINARY DYLIB_PATH [--check]\n");
        return 2;
    }
    const char *path = argv[1];
    const char *dylib = argv[2];
    int check = argc > 3 && strcmp(argv[3], "--check") == 0;

    size_t size = 0;
    uint8_t *buf = read_file(path, &size);
    if (!buf)
        return 2;
    if (size < 32) {
        fprintf(stderr, "k90inject: too small to be a Mach-O\n");
        return 2;
    }
    uint32_t magic = rd32(buf);
    if (magic == FAT_MAGIC || magic == 0xbebafeca) {
        fprintf(stderr, "k90inject: fat binary is not supported\n");
        return 2;
    }
    if (magic != MH_MAGIC_64) {
        fprintf(stderr, "k90inject: not a thin 64-bit Mach-O (magic %08x)\n", magic);
        return 2;
    }

    uint32_t ncmds = rd32(buf + 16);
    uint32_t sizeofcmds = rd32(buf + 20);
    size_t end = 32 + sizeofcmds;
    if (end > size) {
        fprintf(stderr, "k90inject: load commands run past the end of the file\n");
        return 2;
    }

    int present = 0;
    long text_off = -1;
    size_t off = 32;
    for (uint32_t i = 0; i < ncmds; i++) {
        if (off + 8 > end) {
            fprintf(stderr, "k90inject: truncated load command\n");
            return 2;
        }
        uint32_t cmd = rd32(buf + off);
        uint32_t cmdsize = rd32(buf + off + 4);
        if (cmdsize < 8 || off + cmdsize > end) {
            fprintf(stderr, "k90inject: bad load command size\n");
            return 2;
        }
        if (cmd == LC_LOAD_DYLIB || cmd == LC_ID_DYLIB || cmd == LC_LOAD_WEAK_DYLIB ||
            cmd == LC_REEXPORT_DYLIB) {
            uint32_t name_at = rd32(buf + off + 8);
            if (name_at < cmdsize) {
                const char *name = (const char *)(buf + off + name_at);
                if (strcmp(name, dylib) == 0)
                    present = 1;
            }
        }
        if (cmd == LC_SEGMENT_64 && memcmp(buf + off + 8, "__TEXT", 7) == 0) {
            uint32_t nsects = rd32(buf + off + 64);
            if (nsects > 0) {
                size_t sect = off + 72;
                if (sect + 52 <= end && (long)rd32(buf + sect + 48) > 0)
                    text_off = (long)rd32(buf + sect + 48);
            }
        }
        off += cmdsize;
    }

    if (present) {
        printf("k90inject: already present in %s\n", path);
        return 0;
    }
    if (check)
        return 1;
    if (text_off < 0) {
        fprintf(stderr, "k90inject: no __TEXT section offset\n");
        return 2;
    }

    size_t need = 24 + strlen(dylib) + 1;
    need = (need + 7) & ~(size_t)7;
    long pad = text_off - (long)end;
    if (pad < (long)need) {
        fprintf(stderr, "k90inject: only %ld bytes of padding, %zu needed\n", pad, need);
        return 2;
    }
    if (24 + strlen(dylib) + 1 > need) {
        fprintf(stderr, "k90inject: internal size error\n");
        return 2;
    }

    memset(buf + end, 0, need);
    wr32(buf + end, LC_LOAD_DYLIB);
    wr32(buf + end + 4, (uint32_t)need);
    wr32(buf + end + 8, 24);
    wr32(buf + end + 12, 2);
    wr32(buf + end + 16, 0x10000);
    wr32(buf + end + 20, 0x10000);
    memcpy(buf + end + 24, dylib, strlen(dylib) + 1);
    wr32(buf + 16, ncmds + 1);
    wr32(buf + 20, sizeofcmds + (uint32_t)need);

    struct stat st;
    if (stat(path, &st) != 0) {
        fprintf(stderr, "k90inject: %s: %s\n", path, strerror(errno));
        return 2;
    }
    char temp[4096];
    snprintf(temp, sizeof temp, "%s.k90tmp", path);
    int fd = open(temp, O_WRONLY | O_CREAT | O_TRUNC, st.st_mode & 07777);
    if (fd < 0) {
        fprintf(stderr, "k90inject: %s: %s\n", temp, strerror(errno));
        return 2;
    }
    size_t done = 0;
    while (done < size) {
        ssize_t n = write(fd, buf + done, size - done);
        if (n <= 0) {
            fprintf(stderr, "k90inject: write: %s\n", strerror(errno));
            close(fd);
            unlink(temp);
            return 2;
        }
        done += (size_t)n;
    }
    if (fchmod(fd, st.st_mode & 07777) != 0)
        fprintf(stderr, "k90inject: fchmod: %s\n", strerror(errno));
    if (fchown(fd, st.st_uid, st.st_gid) != 0)
        fprintf(stderr, "k90inject: fchown: %s\n", strerror(errno));
    if (close(fd) != 0 || rename(temp, path) != 0) {
        fprintf(stderr, "k90inject: rename: %s\n", strerror(errno));
        unlink(temp);
        return 2;
    }
    printf("k90inject: inserted %s into %s\n", dylib, path);
    return 0;
}
