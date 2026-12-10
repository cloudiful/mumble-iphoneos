#import "MUInterface.h"
// Copyright 2009-2011 The 'Mumble for iOS' Developers. All rights reserved.
// Use of this source code is governed by a BSD-style
// license that can be found in the LICENSE file.

#import "MUAudioQualityPreferencesViewController.h"
#import "MUApplicationDelegate.h"
#import "MLClient.h"
#include <math.h>

@implementation MUAudioQualityPreferencesViewController

- (id) init {
    self = [super initWithStyle:UITableViewStyleInsetGrouped];
    return self;
}

- (void) viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    MUConfigureTable(self.tableView);
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
    self.title = NSLocalizedString(@"Audio Quality", nil);
    self.tableView.backgroundView = nil;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleSingleLine;
    self.tableView.scrollEnabled = YES;
}

- (int)customDuration {
    NSInteger duration = [NSUserDefaults.standardUserDefaults integerForKey:@"AudioQualityCustomAudioPerPacket"];
    return duration == 1 || duration == 2 || duration == 4 || duration == 6 ? (int)duration : 2;
}

- (int)customBitrate {
    NSInteger bitrate = [NSUserDefaults.standardUserDefaults integerForKey:@"AudioQualityCustomBitrate"];
    return (int)MAX((NSInteger)8000, MIN(bitrate, (NSInteger)[MLAudio maximumTargetBitrateForAudioPerPacket:[self customDuration]]));
}

- (NSString *)customSummary {
    return [NSString stringWithFormat:NSLocalizedString(@"Custom: %d kbit/s target, %d ms", nil), [self customBitrate] / 1000, [self customDuration] * 10];
}

- (NSInteger) numberOfSectionsInTableView:(UITableView *)tableView {
    return [[NSUserDefaults.standardUserDefaults stringForKey:@"AudioQualityKind"] isEqualToString:@"custom"] ? 2 : 1;
}

- (NSInteger) tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? 4 : 2;
}

- (UITableViewCell *) tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 1) {
        UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
        MUConfigureStandardCell(cell);
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        UILabel *label = [[UILabel alloc] init];
        label.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
        label.adjustsFontForContentSizeCategory = YES;
        label.numberOfLines = 0;
        UIControl *control;
        if (indexPath.row == 0) {
            label.text = [NSString stringWithFormat:NSLocalizedString(@"Target bitrate: %d kbit/s", nil), [self customBitrate] / 1000];
            label.tag = 141;
            UISlider *slider = [[UISlider alloc] init];
            slider.minimumValue = 8;
            slider.maximumValue = [MLAudio maximumTargetBitrateForAudioPerPacket:[self customDuration]] / 1000;
            slider.value = [self customBitrate] / 1000;
            slider.accessibilityLabel = NSLocalizedString(@"Target bitrate", nil);
            slider.accessibilityValue = label.text;
            [slider addTarget:self action:@selector(bitrateChanged:) forControlEvents:UIControlEventValueChanged];
            control = slider;
        } else {
            label.text = NSLocalizedString(@"Audio per packet", nil);
            NSMutableArray *titles = [NSMutableArray array];
            for (NSNumber *duration in @[@10, @20, @40, @60])
                [titles addObject:[NSString stringWithFormat:NSLocalizedString(@"%d ms", nil), duration.intValue]];
            UISegmentedControl *segments = [[UISegmentedControl alloc] initWithItems:titles];
            [segments setTitleTextAttributes:@{NSFontAttributeName: [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline]} forState:UIControlStateNormal];
            segments.selectedSegmentIndex = [@[@1, @2, @4, @6] indexOfObject:@([self customDuration])];
            segments.accessibilityLabel = label.text;
            [segments addTarget:self action:@selector(durationChanged:) forControlEvents:UIControlEventValueChanged];
            control = segments;
        }
        UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[label, control]];
        stack.axis = UILayoutConstraintAxisVertical;
        stack.spacing = 8;
        stack.translatesAutoresizingMaskIntoConstraints = NO;
        [cell.contentView addSubview:stack];
        UILayoutGuide *margins = cell.contentView.layoutMarginsGuide;
        [NSLayoutConstraint activateConstraints:@[
            [stack.leadingAnchor constraintEqualToAnchor:margins.leadingAnchor],
            [stack.trailingAnchor constraintEqualToAnchor:margins.trailingAnchor],
            [stack.topAnchor constraintEqualToAnchor:margins.topAnchor],
            [stack.bottomAnchor constraintEqualToAnchor:margins.bottomAnchor]
        ]];
        return cell;
    }
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"MUAudioQualityPreferencesCell"];
    if (cell == nil) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"MUAudioQualityPreferencesCell"];
        MUConfigureStandardCell(cell);
    }
    NSArray *kinds = @[@"low", @"balanced", @"high", @"custom"];
    NSArray *titles = @[NSLocalizedString(@"Low", nil), NSLocalizedString(@"Balanced", nil), NSLocalizedString(@"High", nil), NSLocalizedString(@"Custom", nil)];
    NSArray *details = @[NSLocalizedString(@"24 kbit/s, 40 ms audio per packet", nil), NSLocalizedString(@"48 kbit/s, 20 ms audio per packet", nil), NSLocalizedString(@"96 kbit/s, 20 ms audio per packet", nil), [self customSummary]];
    cell.textLabel.text = titles[indexPath.row];
    cell.detailTextLabel.text = details[indexPath.row];
    cell.detailTextLabel.numberOfLines = 0;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    cell.accessoryView = nil;
    NSString *selected = [NSUserDefaults.standardUserDefaults stringForKey:@"AudioQualityKind"];
    if (![kinds containsObject:selected ?: @""]) selected = @"balanced";
    cell.accessoryType = [kinds[indexPath.row] isEqualToString:selected] ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
    return cell;
}

- (NSString *) tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return section == 0 ? NSLocalizedString(@"Quality Presets", nil) : NSLocalizedString(@"Custom", nil);
}

- (NSString *) tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section != 1) return nil;
    return [NSString stringWithFormat:NSLocalizedString(@"Maximum target: %d kbit/s. Codec and server limits may lower the bitrate.", nil), [MLAudio maximumTargetBitrateForAudioPerPacket:[self customDuration]] / 1000];
}

- (void)bitrateChanged:(UISlider *)slider {
    int bitrate = (int)lroundf(slider.value) * 1000;
    slider.value = bitrate / 1000;
    [NSUserDefaults.standardUserDefaults setInteger:bitrate forKey:@"AudioQualityCustomBitrate"];
    UITableViewCell *cell = [self.tableView cellForRowAtIndexPath:[NSIndexPath indexPathForRow:0 inSection:1]];
    UILabel *label = [cell.contentView viewWithTag:141];
    label.text = [NSString stringWithFormat:NSLocalizedString(@"Target bitrate: %d kbit/s", nil), bitrate / 1000];
    slider.accessibilityValue = label.text;
    [self.tableView cellForRowAtIndexPath:[NSIndexPath indexPathForRow:3 inSection:0]].detailTextLabel.text = [self customSummary];
    [(MUApplicationDelegate *)UIApplication.sharedApplication.delegate reloadPreferences];
}

- (void)durationChanged:(UISegmentedControl *)segments {
    NSArray *durations = @[@1, @2, @4, @6];
    [NSUserDefaults.standardUserDefaults setInteger:[durations[segments.selectedSegmentIndex] intValue] forKey:@"AudioQualityCustomAudioPerPacket"];
    [NSUserDefaults.standardUserDefaults setInteger:[self customBitrate] forKey:@"AudioQualityCustomBitrate"];
    [(MUApplicationDelegate *)UIApplication.sharedApplication.delegate reloadPreferences];
    [self.tableView reloadData];
}

- (void) tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section != 0) return;
    NSString *kind = @[@"low", @"balanced", @"high", @"custom"][indexPath.row];
    [NSUserDefaults.standardUserDefaults setObject:kind forKey:@"AudioQualityKind"];
    [(MUApplicationDelegate *)UIApplication.sharedApplication.delegate reloadPreferences];
    [tableView reloadData];
}

@end
