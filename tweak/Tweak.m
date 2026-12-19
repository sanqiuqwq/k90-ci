#import <Foundation/Foundation.h>
#include <unistd.h>
#include <stdio.h>

static void k90_log(const char *msg) {
    FILE *f = fopen("/var/jb/var/tmp/k90test.log", "a");
    if (f) {
        fprintf(f, "%s\n", msg);
        fclose(f);
    }
}

__attribute__((constructor)) static void k90_init(void) {
    NSString *name = [[NSProcessInfo processInfo] processName];
    NSString *line = [NSString stringWithFormat:@"[k90test] injected into %@ pid=%d", name, getpid()];
    NSLog(@"%@", line);
    k90_log([line UTF8String]);
}

__attribute__((destructor)) static void k90_fini(void) {
    k90_log("[k90test] unloaded");
}
