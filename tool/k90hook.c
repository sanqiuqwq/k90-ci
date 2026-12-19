// k90hook: a real Substrate/ElleKit tweak, used to verify function hooking on arm64 HackiOS.
#include <stdarg.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

extern void MSHookFunction(void *symbol, void *replace, void **result) __attribute__((weak));

static void klog(const char *fmt, ...)
{
    char line[256];
    va_list ap;
    va_start(ap, fmt);
    int n = vsnprintf(line, sizeof line - 2, fmt, ap);
    va_end(ap);
    if (n < 0)
        return;
    if ((size_t)n > sizeof line - 3)
        n = (int)(sizeof line - 3);
    line[n++] = '\n';
    FILE *f = fopen("/var/jb/var/tmp/k90hook.log", "a");
    if (!f)
        return;
    fwrite(line, 1, (size_t)n, f);
    fclose(f);
}

static ssize_t (*orig_write)(int, const void *, size_t);
static int logged;

static ssize_t hook_write(int fd, const void *buf, size_t n)
{
    if (!orig_write)
        return -1;
    if (!logged) {
        logged = 1;
        klog("k90hook: hooked write called fd=%d len=%zu", fd, n);
    }
    return orig_write(fd, buf, n);
}

__attribute__((constructor)) static void k90hook_init(void)
{
    klog("k90hook: loaded pid=%d", getpid());
    if (!MSHookFunction) {
        klog("k90hook: MSHookFunction missing, no hook installed");
        return;
    }
    MSHookFunction((void *)write, (void *)hook_write, (void **)&orig_write);
    klog("k90hook: write hooked, trampoline=%p", (void *)orig_write);
}
