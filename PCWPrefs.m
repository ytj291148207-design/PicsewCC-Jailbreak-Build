#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <dlfcn.h>
#import <mach-o/dyld.h>
#import <string.h>
#import <notify.h>

static NSString * const kPCWPrefsPath = @"/var/mobile/Library/Preferences/com.minis.picsewcc.plist";
static NSString * const kPCWLegacyIconDirectory = @"/var/mobile/Library/Preferences/PicsewCC";
static const char kPCWIconChangedNotification[] = "com.minis.picsewcc.iconchanged";

static NSMutableDictionary *PCWReadPrefs(void) {
    NSDictionary *dict = [NSDictionary dictionaryWithContentsOfFile:kPCWPrefsPath];
    return dict ? [dict mutableCopy] : [NSMutableDictionary dictionary];
}

static void PCWWritePrefs(NSMutableDictionary *dict) {
    if (![dict writeToFile:kPCWPrefsPath atomically:YES]) {
        NSLog(@"[PicsewCC] failed to write settings to %@", kPCWPrefsPath);
    }
}

static float PCWReadIconSize(void) {
    NSNumber *value = PCWReadPrefs()[@"iconSize"];
    float size = [value isKindOfClass:[NSNumber class]] ? value.floatValue : 24.0f;
    if (size < 8.0f || size > 48.0f) size = 24.0f;
    return size;
}

static NSString *PCWCurrentDylibPath(void) {
    Dl_info info;
    memset(&info, 0, sizeof(info));
    if (dladdr((const void *)&PCWCurrentDylibPath, &info) == 0 || !info.dli_fname) return nil;
    return [NSString stringWithUTF8String:info.dli_fname];
}

static NSString *PCWResolveModuleBundlePath(void) {
    Class moduleClass = NSClassFromString(@"PicsewCC");
    if (moduleClass) {
        NSString *path = [NSBundle bundleForClass:moduleClass].bundlePath;
        if (path.length) return path;
    }

    NSString *dylib = PCWCurrentDylibPath();
    NSRange jbrootRange = dylib ? [dylib rangeOfString:@".jbroot-"] : NSMakeRange(NSNotFound, 0);
    if (jbrootRange.location != NSNotFound) {
        NSString *root = [dylib substringToIndex:jbrootRange.location];
        NSString *candidate = [root stringByAppendingString:@"/Library/ControlCenter/Bundles/PicsewCC.bundle"];
        if ([[NSFileManager defaultManager] fileExistsAtPath:candidate]) return candidate;
    }

    NSArray<NSString *> *parents = @[ @"/var/containers/Bundle/Application", @"/private/var/containers/Bundle/Application" ];
    for (NSString *parent in parents) {
        NSArray<NSString *> *entries = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:parent error:nil];
        for (NSString *entry in [entries sortedArrayUsingSelector:@selector(compare:)]) {
            if (![entry hasPrefix:@".jbroot-"]) continue;
            NSString *candidate = [parent stringByAppendingPathComponent:entry];
            candidate = [candidate stringByAppendingString:@"/Library/ControlCenter/Bundles/PicsewCC.bundle"];
            if ([[NSFileManager defaultManager] fileExistsAtPath:candidate]) return candidate;
        }
    }

    NSArray<NSString *> *fallbacks = @[
        @"/var/jb/Library/ControlCenter/Bundles/PicsewCC.bundle",
        @"/Library/ControlCenter/Bundles/PicsewCC.bundle"
    ];
    for (NSString *candidate in fallbacks) {
        if ([[NSFileManager defaultManager] fileExistsAtPath:candidate]) return candidate;
    }
    return nil;
}

static NSString *PCWResolveIconDirectory(void) {
    NSString *bundle = PCWResolveModuleBundlePath();
    if (bundle.length) return [bundle stringByAppendingPathComponent:@"CustomIcons"];
    return kPCWLegacyIconDirectory;
}

static void PCWPostIconChanged(void) {
    notify_post(kPCWIconChangedNotification);
}

@interface PCWSettingsController : UIViewController
@property(nonatomic, strong) UILabel *iconSizeLabel;
@property(nonatomic, strong) UISlider *iconSizeSlider;
@end

@implementation PCWSettingsController
- (void)setSpecifier:(id)specifier {}
- (void)setParentController:(id)parentController {}
- (void)setRootController:(id)rootController {}
- (void)setPreferenceValue:(id)value specifier:(id)specifier {}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    // Returning from Filza after changing files refreshes the Control Center glyph.
    PCWPostIconChanged();
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Picsew-cc模块";
    self.view.backgroundColor = UIColor.systemGroupedBackgroundColor;

    UILabel *titleLabel = [UILabel new];
    titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    titleLabel.text = @"磁贴图标大小";
    titleLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleHeadline];

    self.iconSizeLabel = [UILabel new];
    self.iconSizeLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.iconSizeLabel.textColor = UIColor.secondaryLabelColor;
    self.iconSizeLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];

    self.iconSizeSlider = [UISlider new];
    self.iconSizeSlider.translatesAutoresizingMaskIntoConstraints = NO;
    self.iconSizeSlider.minimumValue = 8.0f;
    self.iconSizeSlider.maximumValue = 48.0f;
    self.iconSizeSlider.continuous = YES;
    [self.iconSizeSlider addTarget:self action:@selector(iconSizeChanged:) forControlEvents:UIControlEventValueChanged];

    UIButton *iconButton = [UIButton buttonWithType:UIButtonTypeSystem];
    iconButton.translatesAutoresizingMaskIntoConstraints = NO;
    [iconButton setTitle:@"用 Filza 打开图标素材目录" forState:UIControlStateNormal];
    iconButton.titleLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    [iconButton addTarget:self action:@selector(openIconDirectory) forControlEvents:UIControlEventTouchUpInside];

    UIButton *refreshButton = [UIButton buttonWithType:UIButtonTypeSystem];
    refreshButton.translatesAutoresizingMaskIntoConstraints = NO;
    [refreshButton setTitle:@"刷新磁贴图标" forState:UIControlStateNormal];
    refreshButton.titleLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    [refreshButton addTarget:self action:@selector(refreshIcon) forControlEvents:UIControlEventTouchUpInside];

    UILabel *iconHint = [UILabel new];
    iconHint.translatesAutoresizingMaskIntoConstraints = NO;
    iconHint.text = @"把透明的 Icon@3x.png（144×144）或 Icon@2x.png（96×96）放进该目录，返回设置页或点“刷新磁贴图标”即可生效。";
    iconHint.textColor = UIColor.secondaryLabelColor;
    iconHint.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    iconHint.numberOfLines = 0;

    [self.view addSubview:titleLabel];
    [self.view addSubview:self.iconSizeLabel];
    [self.view addSubview:self.iconSizeSlider];
    [self.view addSubview:iconButton];
    [self.view addSubview:refreshButton];
    [self.view addSubview:iconHint];
    [NSLayoutConstraint activateConstraints:@[
        [titleLabel.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:24],
        [titleLabel.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-24],
        [titleLabel.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:28],
        [self.iconSizeLabel.leadingAnchor constraintEqualToAnchor:titleLabel.leadingAnchor],
        [self.iconSizeLabel.topAnchor constraintEqualToAnchor:titleLabel.bottomAnchor constant:8],
        [self.iconSizeSlider.leadingAnchor constraintEqualToAnchor:titleLabel.leadingAnchor],
        [self.iconSizeSlider.trailingAnchor constraintEqualToAnchor:titleLabel.trailingAnchor],
        [self.iconSizeSlider.topAnchor constraintEqualToAnchor:self.iconSizeLabel.bottomAnchor constant:10],
        [iconButton.leadingAnchor constraintEqualToAnchor:titleLabel.leadingAnchor],
        [iconButton.trailingAnchor constraintEqualToAnchor:titleLabel.trailingAnchor],
        [iconButton.topAnchor constraintEqualToAnchor:self.iconSizeSlider.bottomAnchor constant:24],
        [refreshButton.leadingAnchor constraintEqualToAnchor:titleLabel.leadingAnchor],
        [refreshButton.trailingAnchor constraintEqualToAnchor:titleLabel.trailingAnchor],
        [refreshButton.topAnchor constraintEqualToAnchor:iconButton.bottomAnchor constant:6],
        [iconHint.leadingAnchor constraintEqualToAnchor:titleLabel.leadingAnchor],
        [iconHint.trailingAnchor constraintEqualToAnchor:titleLabel.trailingAnchor],
        [iconHint.topAnchor constraintEqualToAnchor:refreshButton.bottomAnchor constant:6]
    ]];

    float iconSize = PCWReadIconSize();
    self.iconSizeSlider.value = iconSize;
    [self updateIconSizeLabel:iconSize];
}

- (void)iconSizeChanged:(UISlider *)slider {
    float size = roundf(slider.value);
    slider.value = size;
    NSMutableDictionary *dict = PCWReadPrefs();
    dict[@"iconSize"] = @(size);
    PCWWritePrefs(dict);
    [self updateIconSizeLabel:size];
    PCWPostIconChanged();
}

- (void)updateIconSizeLabel:(float)size {
    self.iconSizeLabel.text = [NSString stringWithFormat:@"当前：%.0f pt", size];
}

- (void)refreshIcon {
    PCWPostIconChanged();
}

- (void)openIconDirectory {
    NSString *directory = PCWResolveIconDirectory();
    [[NSFileManager defaultManager] createDirectoryAtPath:directory withIntermediateDirectories:YES attributes:nil error:nil];
    NSString *encoded = [directory stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLPathAllowedCharacterSet]];
    NSURL *url = encoded.length ? [NSURL URLWithString:[@"filza://view" stringByAppendingString:encoded]] : nil;
    UIApplication *application = [UIApplication sharedApplication];
    if (url && [application respondsToSelector:@selector(openURL:options:completionHandler:)]) {
        [application openURL:url options:@{} completionHandler:^(BOOL success) {
            if (success) return;
            dispatch_async(dispatch_get_main_queue(), ^{ [self showIconDirectoryAlert:directory]; });
        }];
    } else {
        [self showIconDirectoryAlert:directory];
    }
}

- (void)showIconDirectoryAlert:(NSString *)directory {
    NSString *message = [NSString stringWithFormat:@"未打开 Filza。\n\n请通过 Filza/SSH 访问：\n%@\n\n替换 Icon@3x.png（推荐 144×144 透明 PNG）后 Respring。", directory];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"图标素材目录"
        message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}
@end