//
//  DOUIManager.h
//  Dopamine (HackiOS port)
//
//  Localization + log sink. Everything update related from upstream is gone.
//

#import <Foundation/Foundation.h>

#define DOLocalizedString(key) [[DOUIManager sharedInstance] localizedString:key]

@interface DOUIManager : NSObject

+ (instancetype)sharedInstance;

- (NSString *)localizedString:(NSString *)key;
- (void)sendLog:(NSString *)message debug:(BOOL)debug;

@end
