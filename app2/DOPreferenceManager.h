//
//  DOPreferenceManager.h
//  Dopamine (HackiOS port)
//

#import <Foundation/Foundation.h>

@interface DOPreferenceManager : NSObject

+ (instancetype)sharedManager;

- (id)preferenceValueForKey:(NSString *)key;
- (void)setPreferenceValue:(id)value forKey:(NSString *)key;
- (BOOL)boolPreferenceValueForKey:(NSString *)key fallback:(BOOL)fallback;

@end
