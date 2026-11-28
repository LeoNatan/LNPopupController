//
//  LNSplitViewController.m
//  LNPopupControllerExample
//
//  Created by Léo Natan on 2023-10-23.
//  Copyright © 2015-2026 Léo Natan. All rights reserved.
//

#import "LNSplitViewController.h"

NSNotificationName const LNSplitViewControllerDidChangeCollapsedStateNotification = @"LNSplitViewControllerDidChangeCollapsedStateNotification";

@implementation LNSplitViewController

- (void)viewDidLoad
{
	[super viewDidLoad];
	
	self.minimumPrimaryColumnWidth = 370;
	self.maximumPrimaryColumnWidth = 500;
	
	if([self isKindOfClass:LNSplitViewControllerSecondaryPopup.class] == NO)
	{
		if(self.style == UISplitViewControllerStyleTripleColumn)
		{
			self.minimumSupplementaryColumnWidth = 370;
			self.maximumSupplementaryColumnWidth = 500;
		}
	}
}

@end

@implementation LNSplitViewControllerPrimaryPopup @end
@implementation LNSplitViewControllerSecondaryPopup @end
@implementation LNSplitViewControllerGlobalPopup @end
@interface LNSplitViewControllerAllPopup () <UISplitViewControllerDelegate> @end

@implementation LNSplitViewControllerAllPopup

- (void)viewDidLoad
{
	[super viewDidLoad];
	
	self.delegate = self;
}

- (void)viewIsAppearing:(BOOL)animated
{
	[super viewIsAppearing:animated];
	
	if(self.isCollapsed)
	{
		[NSNotificationCenter.defaultCenter postNotificationName:LNSplitViewControllerDidChangeCollapsedStateNotification object:self];
	}
}

- (void)splitViewControllerDidCollapse:(UISplitViewController *)svc
{
	[NSNotificationCenter.defaultCenter postNotificationName:LNSplitViewControllerDidChangeCollapsedStateNotification object:self];
}

- (void)splitViewControllerDidExpand:(UISplitViewController *)svc
{
	[NSNotificationCenter.defaultCenter postNotificationName:LNSplitViewControllerDidChangeCollapsedStateNotification object:self];
}

@end
