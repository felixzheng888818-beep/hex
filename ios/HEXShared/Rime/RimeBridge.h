#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface RimeCandidateItem : NSObject
@property (nonatomic, copy) NSString *text;
@property (nonatomic, copy, nullable) NSString *comment;
@property (nonatomic, assign) NSInteger index;
@end

@interface RimeContextState : NSObject
@property (nonatomic, copy) NSString *preedit;
@property (nonatomic, copy) NSArray<RimeCandidateItem *> *candidates;
@end

@interface RimeBridge : NSObject
+ (instancetype)shared;
- (void)setupWithSharedDataDir:(NSString *)sharedDir userDataDir:(NSString *)userDir;
- (BOOL)processKeyCode:(int)keycode modifier:(int)modifier;
- (nullable RimeContextState *)currentContext;
- (nullable NSString *)selectCandidateAtIndex:(NSInteger)index;
- (nullable NSString *)commitComposition;
- (void)clearComposition;
@end

NS_ASSUME_NONNULL_END
