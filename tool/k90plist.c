// k90plist: print one string value out of a (binary or XML) Info.plist, without plutil.
#include <CoreFoundation/CoreFoundation.h>
#include <stdio.h>
#include <string.h>

int main(int argc, char **argv)
{
    if (argc < 3) {
        fprintf(stderr, "usage: k90plist INFO_PLIST KEY\n");
        return 2;
    }
    CFURLRef url = CFURLCreateFromFileSystemRepresentation(
        NULL, (const UInt8 *)argv[1], strlen(argv[1]), false);
    if (!url)
        return 2;
    CFReadStreamRef stream = CFReadStreamCreateWithFile(NULL, url);
    CFRelease(url);
    if (!stream)
        return 2;
    if (!CFReadStreamOpen(stream)) {
        CFRelease(stream);
        return 2;
    }
    CFPropertyListRef plist = CFPropertyListCreateWithStream(
        NULL, stream, 0, kCFPropertyListImmutable, NULL, NULL);
    CFReadStreamClose(stream);
    CFRelease(stream);
    if (!plist)
        return 2;

    const void *value = NULL;
    if (CFGetTypeID(plist) == CFDictionaryGetTypeID()) {
        CFStringRef key = CFStringCreateWithCString(NULL, argv[2], kCFStringEncodingUTF8);
        if (key) {
            value = CFDictionaryGetValue((CFDictionaryRef)plist, key);
            if (value)
                CFRetain(value);
            CFRelease(key);
        }
    }
    int rc = 1;
    if (value && CFGetTypeID(value) == CFStringGetTypeID()) {
        char buf[1024];
        if (CFStringGetCString((CFStringRef)value, buf, sizeof buf, kCFStringEncodingUTF8)) {
            printf("%s\n", buf);
            rc = 0;
        }
    }
    if (value)
        CFRelease(value);
    CFRelease(plist);
    return rc;
}
