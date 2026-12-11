//
//  LNPopupContentView.mm
//  LNPopupController
//
//  Created by Léo Natan on 2020-08-04.
//  Copyright © 2015-2026 Léo Natan. All rights reserved.
//

#import "LNPopupControllerImpl.h"
#import "LNPopupContentView+Private.h"
#import "LNPopupCloseButton+Private.h"
#import <LNPopupController/UIViewController+LNPopupSupport.h>
#import "UIScreen+LNPopupSupportPrivate.h"
#import "_LNPopupBase64Utils.hh"
#import "_LNPopupCatalystHelper.h"
#import "LNPopupVerticalBarSupport.h"

#if !TARGET_OS_MACCATALYST
@implementation _LNPopupContentViewLayoutEmptyController

#if defined(__IPHONE_27_1)
@synthesize preferredVerticalBarBehavior=_preferredVerticalBarBehavior;

- (void)setPreferredVerticalBarBehavior:(UIVerticalBarBehavior)preferredVerticalBarBehavior
{
	if(_preferredVerticalBarBehavior == preferredVerticalBarBehavior)
	{
		return;
	}
	
	_preferredVerticalBarBehavior = preferredVerticalBarBehavior;
	
	[self setNeedsUpdateOfVerticalBarConfiguration];
}
#endif

@end

@implementation _LNPopupContentViewLayoutController

+ (void)load
{
	@autoreleasepool
	{
		SEL _effectiveFloatingBarContainerProxySEL = NSSelectorFromString(LNPopupHiddenString("_effectiveFloatingBarContainerProxy"));
		SEL _floatingBarContainerProxySEL = NSSelectorFromString(LNPopupHiddenString("_floatingBarContainerProxy"));
		if([UINavigationController instancesRespondToSelector:_effectiveFloatingBarContainerProxySEL] == NO || [UINavigationController instancesRespondToSelector:_floatingBarContainerProxySEL] == NO)
		{
			return;
		}

		static id (*_floatingBarContainerProxyFunc)(id, SEL) = reinterpret_cast<decltype(_floatingBarContainerProxyFunc)>(objc_msgSend);
		Method m = LNSwizzleClassGetInstanceMethod(UINavigationController.class, @selector(topViewController));
		class_addMethod(self, _effectiveFloatingBarContainerProxySEL, imp_implementationWithBlock(^ id (UINavigationController* _self) {
			return _floatingBarContainerProxyFunc(_self, _floatingBarContainerProxySEL);
		}), method_getTypeEncoding(m));
	}
}

- (void)viewDidLayoutSubviews
{
	[super viewDidLayoutSubviews];
	
	[self._layoutDelegate _layoutBarDidLayoutSubviews];
}

@end
#endif

@interface LNPopupContentView () <_LNPopupLayoutBarLayoutDelegate> @end

@implementation LNPopupContentView
{
	NSLayoutConstraint* _popupCloseButtonTopConstraint;

	NSLayoutConstraint* _popupCloseButtonCenterConstraint;
	NSLayoutConstraint* _popupCloseButtonLeadingConstraint;
	NSLayoutConstraint* _popupCloseButtonTrailingConstraint;
	
#if !TARGET_OS_MACCATALYST
	UIBarButtonItem* _leadingBarItem;
	UIBarButtonItem* _trailingBarItem;
#endif
}

+ (LNPopupViewCorners)cornersForContentView:(LNPopupContentView*)contentView
{
	if(contentView.cornerValues)
	{
		return contentView.cornerValues.viewCornersValue;
	}
	
	if(contentView.window != nil)
	{
		CGRect frameInWindow = [contentView.window convertRect:contentView.bounds fromView:contentView];
		CGRect superFrameInWindow = [contentView.window convertRect:contentView.superview.bounds fromView:contentView.superview];
		
		LNPopupViewCorners corners = {};
		CGFloat topLeft;
		CGFloat topRight;
		CGFloat bottomLeft;
		CGFloat bottomRight;
		if(@available(iOS 27, *))
		{
			topLeft = [contentView.window _ln_whatsMyConcentricRadiusForCorner:UIRectCornerTopLeft];
			topRight = [contentView.window _ln_whatsMyConcentricRadiusForCorner:UIRectCornerTopRight];
			bottomLeft = [contentView.window _ln_whatsMyConcentricRadiusForCorner:UIRectCornerBottomLeft];
			bottomRight = [contentView.window _ln_whatsMyConcentricRadiusForCorner:UIRectCornerBottomRight];
		}
		else
		{
			CGFloat radius = contentView.window.screen._ln_cornerRadius;
			topLeft = radius;
			topRight = radius;
			bottomLeft = radius;
			bottomRight = radius;
		}
		CGSize topLeftCorner = CGSizeMake(topLeft, topLeft);
		CGSize topRightCorner = CGSizeMake(topRight, topRight);
		CGSize bottomLeftCorner = CGSizeMake(bottomLeft, bottomLeft);
		CGSize bottomRightCorner = CGSizeMake(bottomRight, bottomRight);
		
		if(frameInWindow.origin.x == 0)
		{
			if(superFrameInWindow.origin.y == 0)
			{
				corners.leftTop = topLeftCorner;
			}
			if(superFrameInWindow.origin.y + superFrameInWindow.size.height == contentView.window.bounds.size.height)
			{
				corners.leftBottom = bottomLeftCorner;
			}
		}
		
		if(frameInWindow.origin.x + frameInWindow.size.width == contentView.window.bounds.size.width)
		{
			if(superFrameInWindow.origin.y == 0)
			{
				corners.rightTop = topRightCorner;
			}
			if(superFrameInWindow.origin.y + superFrameInWindow.size.height == contentView.window.bounds.size.height)
			{
				corners.rightBottom = bottomRightCorner;
			}
		}
		
		return corners;
	}
	
	return {};
}

+ (void)load
{
	@autoreleasepool
	{
		Method m = LNSwizzleClassGetInstanceMethod(self, @selector(safeAreaInsetsDidChange));
		class_addMethod(self, NSSelectorFromString(LNPopupHiddenString("_updateSafeAreaInsets")), imp_implementationWithBlock(^{}), method_getTypeEncoding(m));
		
		if(@available(iOS 26.0, *))
		{
			SEL parentTraitEnvironmentSEL = NSSelectorFromString(LNPopupHiddenString("_parentTraitEnvironment"));
			Method parentTraitEnvironmentMethod = class_getInstanceMethod(UIView.class, parentTraitEnvironmentSEL);
			if(parentTraitEnvironmentMethod != NULL)
			{
				class_addMethod(self, parentTraitEnvironmentSEL, imp_implementationWithBlock(^ id (LNPopupContentView* _self) {
					return _self.containerController;
				}), method_getTypeEncoding(parentTraitEnvironmentMethod));
			}
		}
	}
}

- (instancetype)initWithContainerController:(UIViewController*)containerController
{
	self = [super initWithFrame:containerController.view.bounds];
	
	if(self)
	{
		_containerController = containerController;
		
		_effectView = [[UIVisualEffectView alloc] initWithEffect:nil];
		_effectView.frame = self.bounds;
		_effectView.autoresizingMask = UIViewAutoresizingNone;
		[self addSubview:_effectView];
		
		_contentView = [UIView new];
		_contentView.frame = self.bounds;
		_contentView.autoresizingMask = UIViewAutoresizingNone;
		[self addSubview:_contentView];
		
		_translucent = YES;
		_backgroundEffect = nil;
		_allowsContentTransition = YES;
		
		_popupCloseButton = [[LNPopupCloseButton alloc] initWithContainingContentView:self];
		[self _setStyle:LNPopupCloseButtonStyleDefault positioning:LNPopupCloseButtonPositioningDefault];
		
		__weak __typeof(self) weakSelf = self;
		if(@available(iOS 13.4, *))
		{
			_popupCloseButton.pointerInteractionEnabled = YES;
			_popupCloseButton.pointerStyleProvider = ^ UIPointerStyle* (UIButton *button, UIPointerEffect *proposedEffect, UIPointerShape *proposedShape) {
				LNPopupCloseButtonStyle resolvedStyle = weakSelf.effectivePopupCloseButtonStyle;
				
				if(resolvedStyle == LNPopupCloseButtonStyleRound || _LNPopupCloseButtonStyleIsGlass(resolvedStyle))
				{
					CGRect frame = CGRectInset(weakSelf.popupCloseButton.frame, 5, 5);
					
					return [UIPointerStyle styleWithEffect:proposedEffect shape:[UIPointerShape shapeWithPath:[UIBezierPath bezierPathWithOvalInRect:frame]]];
				}
				
				NSValue* rectValue = [proposedShape valueForKey:@"rect"];
				if(rectValue == nil)
				{
					return [UIPointerStyle styleWithEffect:proposedEffect shape:proposedShape];
				}
				
				CGRect rect = CGRectInset(rectValue.CGRectValue, -5, -5);
				
				return [UIPointerStyle styleWithEffect:proposedEffect shape:[UIPointerShape shapeWithRoundedRect:rect]];
			};
		}
		
		[_popupCloseButton setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisVertical];
		[_popupCloseButton setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
		[_popupCloseButton setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisVertical];
		[_popupCloseButton setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
		
		if(@available(iOS 17.0, *))
		{
			self.traitOverrides.userInterfaceLevel = UIUserInterfaceLevelElevated;
		}

		if(@available(iOS 26.0, *))
		{
			[self addInteraction:[UIScrollEdgeElementContainerInteraction new]];
		}

#if !TARGET_OS_MACCATALYST
		if(LNPopupEnvironmentHasGlass())
		{
			auto vc = [_LNPopupContentViewLayoutEmptyController new];
			_leadingBarItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose target:nil action:nil];
			_trailingBarItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose target:nil action:nil];
			
#if defined(__IPHONE_27_1)
			if(@available(iOS 27.1, *))
			{
				_leadingBarItem.axisBehavior = UIBarButtonItemAxisBehaviorVerticalPreferred;
				_trailingBarItem.axisBehavior = UIBarButtonItemAxisBehaviorVerticalPreferred;
			}
#endif
			
			vc.navigationItem.leftBarButtonItem = _leadingBarItem;
			vc.navigationItem.rightBarButtonItem = _trailingBarItem;
			
			_layoutController = [[_LNPopupContentViewLayoutController alloc] initWithRootViewController:vc];
			_layoutController.view.userInteractionEnabled = NO;
			_layoutController.view.alpha = 0.3;
			_layoutController._layoutDelegate = self;
			_layoutController.view.hidden = YES;
			[self addSubview:_layoutController.view];
		}
#endif
	}
	
	return self;
}

- (void)_updateLayoutAxisBehaviorFromContentController
{
#if !TARGET_OS_MACCATALYST
	if(_currentPopupContentViewController == nil)
	{
		return;
	}
	
	if(LNPopupEnvironmentHasGlass())
	{
#if defined(__IPHONE_27_1)
		if(@available(iOS 27.1, *))
		{
			_LNPopupContentViewLayoutEmptyController* vc = (id)_layoutController.topViewController;
			vc.preferredVerticalBarBehavior = _currentPopupContentViewController.preferredVerticalBarBehavior;
			
			BOOL isDisabled = _LNPopupResolvedVerticalBarBehavior(_currentPopupContentViewController) == UIVerticalBarBehaviorDisabled;
			_LNPopupSetVerticalBarDisabled(_currentPopupContentViewController, isDisabled);
			_LNPopupSetVerticalBarDisabled(_layoutController, isDisabled);
		}
#endif
	}
#endif
}

#if !TARGET_OS_MACCATALYST
- (CGRect)_layoutControllerOptimalFrame
{
	CGRect rv = _contentView.frame;
	
	UIViewController* containerController = _currentPopupContentViewController.popupPresentationContainerViewController;
	UIView* openView = containerController.view;
	if(containerController.popupOpensOverSplitViewController && containerController.splitViewController != nil)
	{
		openView = containerController.splitViewController.view;
	}
	
	if(openView != nil && self.window != nil && openView.window == self.window)
	{
		rv.origin.y = [self convertPoint:openView.bounds.origin fromView:openView].y;
	}
	
	return rv;
}
#endif

- (void)pressesEnded:(NSSet<UIPress *> *)presses withEvent:(UIPressesEvent *)event
{
	[super pressesEnded:presses withEvent:event];
}

- (void)_setApplyScreenCorners:(BOOL)applyScreenCorners
{
	if(_applyScreenCorners == applyScreenCorners)
	{
		return;
	}
	
	_applyScreenCorners = applyScreenCorners;
	
	[self setNeedsLayout];
}

- (void)layoutSubviews
{
	if(LNPopupEnvironmentHasGlass())
	{
		self.layer.masksToBounds = YES;
		self.layer.cornerCurve = kCACornerCurveCircular;
	
		if(_applyScreenCorners)
		{
			self.corners = [LNPopupContentView cornersForContentView:self];
		}
		else
		{
			self.corners = {};
		}
	}
	
	[super layoutSubviews];
	
	_effectView.frame = self.bounds;
	
#if !TARGET_OS_MACCATALYST
	if(LNPopupEnvironmentHasGlass())
	{
		_layoutController.view.frame = self._layoutControllerOptimalFrame;
		[_layoutController.view _ln_removeInteractionsFromSubviewTree];
	}
#endif
}

- (void)setCurrentPopupContentViewController:(UIViewController *)currentPopupContentViewController
{
	if(_currentPopupContentViewController == currentPopupContentViewController)
	{
		return;
	}
	
	_currentPopupContentViewController = currentPopupContentViewController;
	
	[self _updateLayoutAxisBehaviorFromContentController];
	
	self.popupCloseButtonStyle = self.popupCloseButtonStyle;
}

- (void)setCloseButtonLayoutMargins:(NSValue *)closeButtonLayoutMargins
{
	_closeButtonLayoutMargins = closeButtonLayoutMargins;
	
	[self _repositionPopupCloseButtonAnimated:NO];
}

- (void)setCornerValues:(NSValue *)cornerValues
{
	_cornerValues = cornerValues;
	
	[self setNeedsLayout];
}

- (void)setPopupCloseButtonStyle:(LNPopupCloseButtonStyle)popupCloseButtonStyle
{
	[self _setStyle:popupCloseButtonStyle positioning:_popupCloseButtonPositioning];
}

- (void)setPopupCloseButtonPositioning:(LNPopupCloseButtonPositioning)popupCloseButtonPositioning
{
	[self _setStyle:_popupCloseButtonStyle positioning:popupCloseButtonPositioning];
}

- (void)_setStyle:(LNPopupCloseButtonStyle)popupCloseButtonStyle positioning:(LNPopupCloseButtonPositioning)popupCloseButtonPositioning
{
	_popupCloseButtonStyle = popupCloseButtonStyle;
	_popupCloseButtonPositioning = popupCloseButtonPositioning;
	
	_LNPopupResolveCloseButtonStyleAndPositioning(_popupCloseButtonStyle, _popupCloseButtonPositioning, &_effectivePopupCloseButtonStyle, &_effectivePopupCloseButtonPositioning);

	[self _configureButton];
}

- (CGSize)glassButtonSize
{
	CGSize rv = CGSizeMake(44.0, 44.0);
	
#if !TARGET_OS_MACCATALYST
	if(@available(iOS 26.0, *))
	{
		
		UIView* buttonView = [_LNPopupToolbar _viewForBarButtonItem:_leadingBarItem];
		
		if(LNPopupEnvironmentHasGlass() == NO)
		{
			return rv;
		}
		
		if(buttonView.window == nil)
		{
			rv = [_layoutController.navigationBar.topItem.overflowPresentationSource frameInView:_layoutController.view].size;
		}
		else
		{
			UIView* platterView = [_LNPopupToolbar _platterForBarButtonItem:_leadingBarItem];
			if(platterView != nil)
			{
				rv = platterView.bounds.size;
			}
			else
			{
				rv = CGRectInset(buttonView.bounds, -4, -4).size;
			}
		}
	}
#endif
	
	return rv;
}

- (void)_configureButton
{
	[UIView performWithoutAnimation:^{
		[self.popupCloseButton _setStyle:_popupCloseButtonStyle];
		[self.popupCloseButton _setPositioning:_popupCloseButtonPositioning];
		
		if(self.effectivePopupCloseButtonStyle != LNPopupCloseButtonStyleNone)
		{
			if([_currentPopupContentViewController positionPopupCloseButton:self.popupCloseButton] == YES)
			{
				_popupCloseButtonTopConstraint.active = NO;
				_popupCloseButtonLeadingConstraint.active = NO;
				_popupCloseButtonTrailingConstraint.active = NO;
				_popupCloseButtonCenterConstraint.active = NO;
				return;
			}
			else
			{
				if(self.popupCloseButton.superview != self.contentView)
				{
					[self.contentView addSubview:self.popupCloseButton];
				}
			}
			
			self.popupCloseButton.translatesAutoresizingMaskIntoConstraints = NO;
			
			if(_popupCloseButtonTopConstraint == nil)
			{
				_popupCloseButtonTopConstraint = [self.popupCloseButton.topAnchor constraintEqualToAnchor:self.contentView.topAnchor];
			}

			_popupCloseButtonTopConstraint.active = YES;
			
			if(_popupCloseButtonLeadingConstraint == nil)
			{
				_popupCloseButtonLeadingConstraint = [self.popupCloseButton.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor];
			}
			
			if(_popupCloseButtonTrailingConstraint == nil)
			{
				_popupCloseButtonTrailingConstraint = [self.contentView.trailingAnchor constraintEqualToAnchor:self.popupCloseButton.trailingAnchor];
			}
			
			if(_popupCloseButtonCenterConstraint == nil)
			{
				_popupCloseButtonCenterConstraint = [self.popupCloseButton.centerXAnchor constraintEqualToAnchor:self.contentView.safeAreaLayoutGuide.centerXAnchor];
			}
			
			[self _repositionPopupCloseButtonAnimated:NO];
		}
		else
		{
			[self.popupCloseButton removeFromSuperview];
		}
	}];
}

- (UIView*)_view:(UIView*)view selfOrSuperviewKindOfClass:(Class)aClass
{
	if([view isKindOfClass:aClass])
	{
		return view;
	}
	
	UIView* superview = view.superview;
	
	while(superview != nil)
	{
		if([superview isKindOfClass:aClass])
		{
			return superview;
		}
		
		superview = superview.superview;
	}
	
	return nil;
}

- (void)_repositionPopupCloseButton
{
	[self _repositionPopupCloseButtonAnimated:YES];
}

- (void)_repositionPopupCloseButtonAnimated:(BOOL)animated
{
	if(self.popupCloseButton.superview != self.contentView)
	{
		return;
	}
	
	dispatch_block_t leadingOrVerticalTop = ^ {
		_popupCloseButtonLeadingConstraint.active = YES;
		_popupCloseButtonCenterConstraint.active = NO;
		_popupCloseButtonTrailingConstraint.active = NO;
	};
	
	[self _updateLayoutAxisBehaviorFromContentController];
	
	BOOL hasVerticalEdge = NO;
	
#if defined(__IPHONE_27_1) && !TARGET_OS_MACCATALYST
	if(@available(iOS 27.1, *))
	if(_layoutController.topViewController.traitCollection.verticalBarEdge != UIVerticalBarEdgeUnspecified)
	{
		hasVerticalEdge = YES;
	}
#endif
	
	if(self.currentPopupContentViewController == nil)
	{
		return;
	}
	
	else
	{
		switch(self.effectivePopupCloseButtonPositioning)
		{
			default:
			case LNPopupCloseButtonPositioningLeading:
				leadingOrVerticalTop();
				break;
			case LNPopupCloseButtonPositioningCenter:
				_popupCloseButtonLeadingConstraint.active = NO;
				_popupCloseButtonCenterConstraint.active = YES;
				_popupCloseButtonTrailingConstraint.active = NO;
				break;
			case LNPopupCloseButtonPositioningTrailing:
				if(hasVerticalEdge)
				{
					leadingOrVerticalTop();
				}
				else
				{
					_popupCloseButtonLeadingConstraint.active = NO;
					_popupCloseButtonCenterConstraint.active = NO;
					_popupCloseButtonTrailingConstraint.active = YES;
				}
				break;
		}
	}
	
	NSDirectionalEdgeInsets layoutMargins = self.currentPopupContentViewController.view.directionalLayoutMargins;
	CGFloat topConstant = 0.0;
	CGFloat leadingConstant = 0.0;
	CGFloat trailingConstant = 0.0;
	if(self.closeButtonLayoutMargins != nil)
	{
		NSDirectionalEdgeInsets insets = self.closeButtonLayoutMargins.directionalEdgeInsetsValue;
		
		topConstant = insets.top;
		leadingConstant = insets.leading;
		trailingConstant = insets.trailing;
	}
#if TARGET_OS_MACCATALYST
	else
	{
		_LNPopupCatalystMetrics* metrics = [_LNPopupCatalystHelper metricsForScene:self.window.windowScene];
		topConstant = metrics.topConstant;
		leadingConstant = metrics.leadingConstant;
		trailingConstant = metrics.trailingConstant;
	}
#else
	else if(LNPopupEnvironmentHasGlass())
	{
		if(@available(iOS 26.0, *))
		{
			[UIView performWithoutAnimation:^{
				_layoutController.view.frame = self._layoutControllerOptimalFrame;
				[_layoutController.view layoutIfNeeded];
			}];
			
			UIView* layoutView = _layoutController.view;
			
			BOOL hasVerticalBarEdge = NO;
			CGRect leadingFrame;
			
#if defined(__IPHONE_27_1)
			if(@available(iOS 27.1, *))
			if(_layoutController.topViewController.traitCollection.verticalBarEdge != UIVerticalBarEdgeUnspecified)
			{
				hasVerticalBarEdge = YES;
				
				UIView* view = [_LNPopupToolbar _viewForBarButtonItem:_leadingBarItem];
				if(view.window == nil)
				{
					leadingFrame = [_layoutController.navigationBar.topItem.overflowPresentationSource frameInView:layoutView];
				}
				else
				{
					leadingFrame = [layoutView convertRect:view.bounds fromView:view];
				}
				
				leadingConstant = leadingFrame.origin.x - 4;
				
				if(self.effectivePopupCloseButtonPositioning == LNPopupCloseButtonPositioningCenter)
				{
#if defined(__IPHONE_27_2)
					if(@available(iOS 27.2, *))
					{
						topConstant = [layoutView edgeInsetsForLayoutRegion:[UIViewLayoutRegion layoutRegionForBarOnEdge:UIRectEdgeTop]].top;
					}
					else
					{
#endif
						topConstant = 24;
#if defined(__IPHONE_27_2)
					}
#endif
				}
				else
				{
					topConstant = leadingFrame.origin.y - 4;
				}
			}
#endif
			
			if(hasVerticalBarEdge == NO)
			{
				UIView* leadingView = [_LNPopupToolbar _viewForBarButtonItem:_leadingBarItem];
				leadingFrame = [layoutView convertRect:leadingView.bounds fromView:leadingView];
				UIView* trailingView = [_LNPopupToolbar _viewForBarButtonItem:_trailingBarItem];
				CGRect trailingFrame = [layoutView convertRect:trailingView.bounds fromView:trailingView];
				
				NSDirectionalEdgeInsets cornerAdaptionMargin = NSDirectionalEdgeInsetsZero;
				
				UIEdgeInsets insets = [self.window edgeInsetsForLayoutRegion:[UIViewLayoutRegion marginsLayoutRegionWithCornerAdaptation:UIViewLayoutRegionAdaptivityAxisHorizontal]];
				
				BOOL hasWindowControls = insets.left != insets.right;
				if(insets.left > 30 && hasWindowControls)
				{
					insets.left += 10;
				}
				else
				{
					insets.left = 0;
				}
				
				if(insets.right > 30 && hasWindowControls)
				{
					insets.right += 10;
				}
				else
				{
					insets.right = 0;
				}
				
				CGRect frameInWindow = [self.window convertRect:self.bounds fromView:self];
				
				insets.left -= frameInWindow.origin.x;
				insets.right -= self.window.bounds.size.width - CGRectGetMaxX(frameInWindow);
				
				cornerAdaptionMargin = _LNDirectionalEdgeInsetsFromEdgeInsets(self, insets);
				
				if(leadingFrame.origin.x < trailingFrame.origin.x)
				{
					//LTR
					leadingConstant = MAX(cornerAdaptionMargin.leading, leadingFrame.origin.x - 4);
					trailingConstant = MAX(cornerAdaptionMargin.trailing, self.bounds.size.width - trailingFrame.origin.x - trailingFrame.size.width - 4);
				}
				else
				{
					//RTL
					trailingConstant = MAX(cornerAdaptionMargin.trailing, trailingFrame.origin.x - 4);
					leadingConstant = MAX(cornerAdaptionMargin.leading, self.bounds.size.width - leadingFrame.origin.x - leadingFrame.size.width - 4);
				}
				
				topConstant = leadingFrame.origin.y - 4;
			}

			topConstant = MAX(12, topConstant);
		}
	}
	else
	{
		topConstant = MAX(12, layoutMargins.top);
		leadingConstant = layoutMargins.leading;
		trailingConstant = layoutMargins.trailing;
	}
#endif
	
	if(topConstant != _popupCloseButtonTopConstraint.constant || leadingConstant != _popupCloseButtonLeadingConstraint.constant || trailingConstant != _popupCloseButtonTrailingConstraint.constant)
	{
		_popupCloseButtonTopConstraint.constant = topConstant;
		_popupCloseButtonLeadingConstraint.constant = leadingConstant;
		_popupCloseButtonTrailingConstraint.constant = trailingConstant;
		
		if(self.window == nil)
		{
			return;
		}
		
		if(animated == NO || UIView.inheritedAnimationDuration > 0.0)
		{
			[self layoutIfNeeded];
		}
		else
		{
			[UIView animateWithDuration:0.25 delay:0.0 usingSpringWithDamping:500 initialSpringVelocity:0.0 options:UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionAllowAnimatedContent animations:^{
				[self layoutIfNeeded];
			} completion:nil];
		}
	}
}

#if DEBUG

- (void)setFrame:(CGRect)frame
{
	if(CGRectEqualToRect(frame, super.frame))
	{
		return;
	}
	
	[super setFrame:frame];
}

- (void)willMoveToSuperview:(UIView *)newSuperview
{
	[super willMoveToSuperview:newSuperview];
}

#endif

- (void)safeAreaInsetsDidChange
{
	[super safeAreaInsetsDidChange];
	
	[self _repositionPopupCloseButtonAnimated:NO];
}

- (UIVisualEffect*)_currentEffect
{
	return self.translucent && _backgroundEffect != nil ? _backgroundEffect : _effectView.effect;
}

- (void)_applyBackgroundEffectWithContentViewController:(UIViewController*)vc popupBar:(LNPopupBar*)popupBar
{
	if(self.translucent == NO)
	{
		if(@available(iOS 26.1, *))
		{
			_effectView.effect = [UIColorEffect effectWithColor:UIColor.systemBackgroundColor];
		}
		else
		{
			//This is so glass effect get's really removed. 🤦‍♂️
			_effectView.effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleLight];
			_effectView.effect = nil;
			_effectView.backgroundColor = UIColor.systemBackgroundColor;
		}
	}
	else
	{
		UIVisualEffect* effectToUse;
		if(_backgroundEffect != nil)
		{
			effectToUse = _backgroundEffect;
		}
		else
		{
			if(LNPopupEnvironmentHasGlass())
			{
				effectToUse = popupBar.contentView.effect;
			}
			else
			{
				effectToUse = popupBar.backgroundView.effect;
			}
		}
		
		if(@available(iOS 26.0, *))
		if(effectToUse.ln_isGlass)
		{
			_LNPopupGlassWrapperEffect* wrapper = [_LNPopupGlassWrapperEffect wrapperWithEffect:effectToUse];
			wrapper.disableForeground = YES;
			wrapper.disableInteractive = _backgroundEffect == nil;
			effectToUse = wrapper;
		}
		
		_effectView.effect = effectToUse;
	}
}

#pragma mark _LNPopupLayoutBarLayoutDelegate

- (void)_layoutBarDidLayoutSubviews
{
	[self.popupCloseButton invalidateIntrinsicContentSize];
	[self _repositionPopupCloseButtonAnimated:NO];
}

@end

#pragma mark Popup Transition Coordinator

@implementation _LNPopupTransitionCoordinator

- (BOOL)isInterruptible
{
	return NO;
}

- (BOOL)isAnimated
{
	return NO;
}

- (UIModalPresentationStyle)presentationStyle
{
	return UIModalPresentationNone;
}

- (BOOL)initiallyInteractive
{
	return NO;
}

- (BOOL)isInteractive
{
	return NO;
}

- (BOOL)isCancelled
{
	return NO;
}

- (NSTimeInterval)transitionDuration
{
	return 0.0;
}

- (CGFloat)percentComplete;
{
	return 1.0;
}

- (CGFloat)completionVelocity
{
	return 1.0;
}

- (UIViewAnimationCurve)completionCurve
{
	return UIViewAnimationCurveEaseInOut;
}

- (nullable __kindof UIViewController *)viewControllerForKey:(NSString *)key
{
	if([key isEqualToString:UITransitionContextFromViewControllerKey])
	{
		
	}
	else if([key isEqualToString:UITransitionContextToViewControllerKey])
	{
		
	}
	
	return nil;
}

- (nullable __kindof UIView *)viewForKey:(NSString *)key
{
	return nil;
}

- (UIView *)containerView
{
	return nil;
}

- (CGAffineTransform)targetTransform
{
	return CGAffineTransformIdentity;
}

- (BOOL)animateAlongsideTransition:(void (^ __nullable)(id <UIViewControllerTransitionCoordinatorContext>context))animation
						completion:(void (^ __nullable)(id <UIViewControllerTransitionCoordinatorContext>context))completion
{
	if(animation)
	{
		animation(self);
	}
	
	if(completion)
	{
		completion(self);
	}
	
	return YES;
}

- (BOOL)animateAlongsideTransitionInView:(nullable UIView *)view
							   animation:(void (^ __nullable)(id <UIViewControllerTransitionCoordinatorContext>context))animation
							  completion:(void (^ __nullable)(id <UIViewControllerTransitionCoordinatorContext>context))completion
{
	return [self animateAlongsideTransition:animation completion:completion];
}

- (void)notifyWhenInteractionEndsUsingBlock: (void (^)(id <UIViewControllerTransitionCoordinatorContext>context))handler
{ }

- (void) notifyWhenInteractionChangesUsingBlock:(nonnull void (^)(id<UIViewControllerTransitionCoordinatorContext> _Nonnull))handler
{ }

@end

@implementation NSValue (LNPopupViewCornersSupport)

+ (NSValue*)valueWithViewCorners:(LNPopupViewCorners)corners
{
	return [NSValue valueWithBytes:&corners objCType:@encode(LNPopupViewCorners)];
}

- (LNPopupViewCorners)viewCornersValue
{
	LNPopupViewCorners rv = {};
	[self getValue:&rv size:sizeof(LNPopupViewCorners)];
	return rv;
}

@end
