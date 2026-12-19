#include <stdio.h>
#include <unistd.h>
#include <string.h>

static void k90_log(const char *msg) {
    FILE *f = fopen("/var/jb/var/tmp/k90test.log", "a");
    if (f) {
        fprintf(f, "%s\n", msg);
        fclose(f);
    }
}

__attribute__((constructor)) static void k90_init(void) {
    char buf[256];
    snprintf(buf, sizeof(buf), "[k90test] injected pid=%d ppid=%d", getpid(), getppid());
    k90_log(buf);
}

__attribute__((destructor)) static void k90_fini(void) {
    k90_log("[k90test] unloaded");
}
