#import "RimeBridge.h"
#include <rime_api.h>

@implementation RimeCandidateItem
@end

@implementation RimeContextState
@end

@interface RimeBridge () {
    RimeSessionId _sessionId;
    RimeApi *_api;
    BOOL _isInitialized;
}
@end

@implementation RimeBridge

+ (instancetype)shared {
    static RimeBridge *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[RimeBridge alloc] init];
    });
    return instance;
}

- (void)setupWithSharedDataDir:(NSString *)sharedDir userDataDir:(NSString *)userDir {
    if (_isInitialized) return;
    _api = rime_get_api();
    if (!_api) return;

    // 强制锁定雾凇全拼方案，过滤掉符号表和双拼方案，每页返回 20 个候选词供横向滑动与下拉网格展示
    NSString *customYamlPath = [userDir stringByAppendingPathComponent:@"default.custom.yaml"];
    NSString *customContent = @"patch:\n  schema_list:\n    - schema: rime_ice\n  menu/page_size: 20\n";
    [customContent writeToFile:customYamlPath atomically:YES encoding:NSUTF8StringEncoding error:nil];

    // 禁用 rime_ice 默认开启的英文/符号/火星文滤镜，让常规汉字排在最前面
    NSString *iceCustomPath = [userDir stringByAppendingPathComponent:@"rime_ice.custom.yaml"];
    NSString *iceCustomContent = @"patch:\n  switches/@0/reset: 0\n  switches/@1/reset: 1\n  switches/@2/reset: 0\n  switches/@3/reset: 0\n";
    [iceCustomContent writeToFile:iceCustomPath atomically:YES encoding:NSUTF8StringEncoding error:nil];

    RIME_STRUCT(RimeTraits, traits);
    traits.shared_data_dir = [sharedDir UTF8String];
    traits.user_data_dir = [userDir UTF8String];
    traits.distribution_name = "HexRime";
    traits.distribution_code_name = "HexRime";
    traits.distribution_version = "1.0.0";
    traits.app_name = "rime.hex";

    _api->setup(&traits);
    _api->initialize(&traits);
    _api->start_maintenance(false);
    if (_api->join_maintenance_thread) {
        _api->join_maintenance_thread();
    }

    _sessionId = _api->create_session();
    if (_sessionId) {
        _api->select_schema(_sessionId, "rime_ice");
    }
    _isInitialized = YES;
}

- (BOOL)processKeyCode:(int)keycode modifier:(int)modifier {
    if (!_isInitialized || !_sessionId) return NO;
    return _api->process_key(_sessionId, keycode, modifier) ? YES : NO;
}

- (nullable RimeContextState *)currentContext {
    if (!_isInitialized || !_sessionId) return nil;
    RIME_STRUCT(RimeContext, context);
    if (!_api->get_context(_sessionId, &context)) return nil;

    RimeContextState *state = [[RimeContextState alloc] init];
    if (context.composition.preedit && strlen(context.composition.preedit) > 0) {
        state.preedit = [NSString stringWithUTF8String:context.composition.preedit];
    } else {
        const char *raw = _api->get_input ? _api->get_input(_sessionId) : NULL;
        state.preedit = (raw && strlen(raw) > 0) ? [NSString stringWithUTF8String:raw] : @"";
    }

    NSMutableArray<RimeCandidateItem *> *list = [NSMutableArray array];
    for (int i = 0; i < context.menu.num_candidates; i++) {
        RimeCandidate cand = context.menu.candidates[i];
        RimeCandidateItem *item = [[RimeCandidateItem alloc] init];
        item.text = cand.text ? [NSString stringWithUTF8String:cand.text] : @"";
        item.comment = cand.comment ? [NSString stringWithUTF8String:cand.comment] : nil;
        item.index = i;
        [list addObject:item];
    }
    state.candidates = list;
    _api->free_context(&context);
    return state;
}

- (nullable NSString *)selectCandidateAtIndex:(NSInteger)index {
    if (!_isInitialized || !_sessionId) return nil;
    if (_api->select_candidate_on_current_page(_sessionId, (size_t)index)) {
        RIME_STRUCT(RimeCommit, commit);
        NSString *result = nil;
        if (_api->get_commit(_sessionId, &commit) && commit.text) {
            result = [NSString stringWithUTF8String:commit.text];
            _api->free_commit(&commit);
        }
        return result;
    }
    return nil;
}

- (nullable NSString *)commitComposition {
    if (!_isInitialized || !_sessionId) return nil;
    if (_api->commit_composition(_sessionId)) {
        RIME_STRUCT(RimeCommit, commit);
        NSString *result = nil;
        if (_api->get_commit(_sessionId, &commit) && commit.text) {
            result = [NSString stringWithUTF8String:commit.text];
            _api->free_commit(&commit);
        }
        return result;
    }
    return nil;
}

- (void)clearComposition {
    if (!_isInitialized || !_sessionId) return;
    _api->clear_composition(_sessionId);
}

@end
