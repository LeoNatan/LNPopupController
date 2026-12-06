//
//  LNPopupCloseButton.m
//  LNPopupController
//
//  Created by Léo Natan on 2015-08-23.
//  Copyright © 2015-2026 Léo Natan. All rights reserved.
//

#import "LNPopupControllerImpl.h"
#import "LNPopupCloseButton+Private.h"
#import <objc/runtime.h>
#import "LNChevronView.h"
#import "_LNPopupBase64Utils.hh"
#import "LNPopupContentView+Private.h"
#import "_LNPopupGlassUtils.h"
#import "_LNPopupSwizzlingUtils.h"
#import "_LNPopupCatalystHelper.h"
#import "UIView+LNPopupSupportPrivate.h"

BOOL _LNPopupCloseButtonStyleIsGlass(LNPopupCloseButtonStyle style)
{
	static const NSUInteger __LNPopupButtonGlassStyleMask = 0x100;
	return (style != LNPopupCloseButtonStyleNone && (style & __LNPopupButtonGlassStyleMask) == __LNPopupButtonGlassStyleMask);
}

void _LNPopupResolveCloseButtonStyleAndPositioning(LNPopupCloseButtonStyle style, LNPopupCloseButtonPositioning positioning, LNPopupCloseButtonStyle* resolvedStyle, LNPopupCloseButtonPositioning* resolvedPositioning)
{
	*resolvedStyle = style;
	if(style == LNPopupCloseButtonStyleDefault)
	{
		if(LNPopupEnvironmentHasGlass())
		{
#if TARGET_OS_MACCATALYST
			*resolvedStyle = LNPopupCloseButtonStyleGlass;
#else
			*resolvedStyle = LNPopupCloseButtonStyleProminentGlass;
#endif
		}
		else
		{
			if([LNPopupBar isCatalystApp])
			{
				*resolvedStyle =  LNPopupCloseButtonStyleRound;
			}
			else
			{
				*resolvedStyle = LNPopupCloseButtonStyleGrabber;
			}
		}
	}
	
	if(NSProcessInfo.processInfo.operatingSystemVersion.majorVersion < 26.0 && _LNPopupCloseButtonStyleIsGlass(style))
	{
		*resolvedStyle = LNPopupCloseButtonStyleRound;
	}
	
	*resolvedPositioning = positioning;
	if(positioning == LNPopupCloseButtonPositioningDefault)
	{
		if(_LNPopupCloseButtonStyleIsGlass(*resolvedStyle))
		{
			*resolvedPositioning = LNPopupCloseButtonPositioningTrailing;
		}
		else
		{
			switch(*resolvedStyle)
			{
				case LNPopupCloseButtonStyleChevron:
				case LNPopupCloseButtonStyleGrabber:
					*resolvedPositioning = LNPopupCloseButtonPositioningCenter;
					break;
				case LNPopupCloseButtonStyleRound:
				default:
					*resolvedPositioning = LNPopupCloseButtonPositioningLeading;
					break;
			}
		}
	}
}

@interface LNPopupCloseButton ()

- (id)_aPVFGR;
- (void)_didTouchDown;
- (void)_didTouchDragExit;
- (void)_didTouchDragEnter;
- (void)_didTouchUp;
- (void)_didTouchCancel;

@end

@interface LNPopupCloseButton () <UIPointerInteractionDelegate> @end

__attribute__((objc_direct_members))
@implementation LNPopupCloseButton
{
	UIVisualEffectView* _effectView;
	UIView* _highlightView;
	
	LNChevronView* _chevronView;
}

@synthesize style=__style;

static const CGFloat _LNPopupCloseButtonFlexCoefficient = 0.53;
static void* _LNPopupCloseButtonFlexModifierKey = &_LNPopupCloseButtonFlexModifierKey;

static CATransform3D _LNPopupCloseButtonDampenFlexTransform(CATransform3D transform)
{
	CATransform3D undampenedTransform = transform;
	if(undampenedTransform.m11 == 0 || undampenedTransform.m22 == 0)
	{
		return transform;
	}

	//CATransform3DTranslate(CATransform3DMakeScale(sx, sy, 1), dx, dy)
	//m11 = sx, m22 = sy
	//m41 = sx · dx, m42 = sy · dy
	
	//The translation is applied after the scale so it is scaled with it. Reverse the scale, dampen the translation and reapply the scale.
	CGFloat press = (transform.m11 + transform.m22) / 2.0;
	transform.m11 = press + _LNPopupCloseButtonFlexCoefficient * (transform.m11 - press);
	transform.m22 = press + _LNPopupCloseButtonFlexCoefficient * (transform.m22 - press);
	transform.m41 = _LNPopupCloseButtonFlexCoefficient * transform.m41 / undampenedTransform.m11;
	transform.m42 = _LNPopupCloseButtonFlexCoefficient * transform.m42 / undampenedTransform.m22;

	return transform;
}

+ (void)load
{
	@autoreleasepool
	{
		Method m = LNSwizzleClassGetInstanceMethod(self, @selector(_aPVFGR));
		class_addMethod(self, NSSelectorFromString(LNPopupHiddenString("_actingParentViewForGestureRecognizers")), method_getImplementation(m), method_getTypeEncoding(m));

		if(@available(iOS 27.0, *))
		{
			{
				SEL sel = NSSelectorFromString(LNPopupHiddenString("addPresentationModifier:"));
				Method m = class_getInstanceMethod(CALayer.class, sel);
				if(m != NULL)
				{
					void (*orig)(id, SEL, id) = reinterpret_cast<decltype(orig)>(method_getImplementation(m));
					method_setImplementation(m, imp_implementationWithBlock(^ (CALayer* _self, NSObject* modifier) {
						static NSString* const keyPath = LNPopupHiddenString("keyPath");
						static NSString* const additive = LNPopupHiddenString("additive");
						
						if([[modifier valueForKey:keyPath] isEqualToString:@"transform"] && [[modifier valueForKey:additive] boolValue] && [(UIView*)_self.delegate _ln_firstAncestorPassingTest:^BOOL(UIView* viewToTest) {
							return [viewToTest isKindOfClass:LNPopupCloseButton.class];
						} includingSelf:YES] != nil)
						{
							objc_setAssociatedObject(modifier, _LNPopupCloseButtonFlexModifierKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
						}

						orig(_self, sel, modifier);
					}));
				}
			}

			{
				Class cls = NSClassFromString(LNPopupHiddenString("CAPresentationModifier"));
				SEL sel = NSSelectorFromString(LNPopupHiddenString("setValue:velocity:"));
				Method m = class_getInstanceMethod(cls, sel);
				if(m != NULL)
				{
					void (*orig)(id, SEL, id, id) = reinterpret_cast<decltype(orig)>(method_getImplementation(m));
					method_setImplementation(m, imp_implementationWithBlock(^ (id _self, NSValue* transformValue, NSValue* velocityValue) {
						if([objc_getAssociatedObject(_self, _LNPopupCloseButtonFlexModifierKey) boolValue] == YES)
						{
							transformValue = @(_LNPopupCloseButtonDampenFlexTransform(transformValue.CATransform3DValue));
						}

						orig(_self, sel, transformValue, velocityValue);
					}));
				}
			}
		}
	}
}

//_actingParentViewForGestureRecognizers
- (id)_aPVFGR
{
	return _popupContentView.currentPopupContentViewController.view;
}

- (instancetype)initWithContainingContentView:(LNPopupContentView*)contentView
{
	self = [super init];
	
	if(self)
	{
		if(@available(iOS 15.0, *))
		{
			self.preferredBehavioralStyle = UIBehavioralStylePad;
		}
		
		_popupContentView = contentView;
		
		self.accessibilityLabel = NSLocalizedString(@"Close", @"");
		
		[self setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
		[self setContentHuggingPriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisVertical];
		
		[self setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisHorizontal];
		[self setContentCompressionResistancePriority:UILayoutPriorityRequired forAxis:UILayoutConstraintAxisVertical];
		
		__style = LNPopupCloseButtonStyleDefault;
		
		if(@available(iOS 13.4, *))
		{
			self.pointerInteractionEnabled = YES;
		}
	}
	
	return self;
}

- (LNPopupCloseButtonStyle)effectiveStyle
{
	return self.popupContentView.effectivePopupCloseButtonStyle;
}

- (LNPopupCloseButtonPositioning)effectivePositioning
{
	return self.popupContentView.effectivePopupCloseButtonPositioning;
}

- (void)setStyle:(LNPopupCloseButtonStyle)style
{
	//This will take care of cases where the user sets LNPopupCloseButtonStyleDefault as well as close button repositioning.
	[self.popupContentView setPopupCloseButtonStyle:style];
}

- (void)_setStyle:(LNPopupCloseButtonStyle)style
{
	__style = style;
	
	[self _cleanup];
	
	if(@available(iOS 26.0, *))
	{
		if(_LNPopupCloseButtonStyleIsGlass(self.effectiveStyle))
		{
			[self _setupForGlassButton];
		}
	}
	if(self.effectiveStyle == LNPopupCloseButtonStyleRound)
	{
		[self _setupForCircularButton];
	}
	else if(self.effectiveStyle == LNPopupCloseButtonStyleChevron || self.effectiveStyle == LNPopupCloseButtonStyleGrabber)
	{
		[self _setupForChevronButton];
	}
}

- (void)setPositioning:(LNPopupCloseButtonPositioning)positioning
{
	[self.popupContentView setPopupCloseButtonPositioning:positioning];
}

- (void)_setPositioning:(LNPopupCloseButtonPositioning)positioning
{
	_positioning = positioning;
}

- (UIVisualEffectView*)backgroundView
{
	return _effectView;
}

- (void)_cleanup
{
	if(@available(iOS 21.0, *))
	{
		self.configuration = nil;
	}
	
	[_chevronView removeFromSuperview];
	_chevronView = nil;
	
	[_effectView removeFromSuperview];
	_effectView = nil;
	
	[_highlightView removeFromSuperview];
	_highlightView = nil;
	
	[self setImage:nil forState:UIControlStateNormal];
	self.tintColor = nil;
	
	self.layer.shadowColor = nil;
	self.layer.shadowOpacity = 0;
	self.layer.shadowRadius = 0;
	self.layer.shadowOffset = CGSizeMake(0, 0);
	self.layer.cornerRadius = 0;
	self.layer.masksToBounds = NO;
}

static CGFloat LNPopupCloseButtonGrabberWidth(void)
{
	static CGFloat rv;
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		rv = LNPopupEnvironmentHasGlass() ? 70 : 42;
	});
	return rv;
}

- (void)_setupForChevronButton
{
	self.layer.masksToBounds = YES;
	
	_chevronView = [[LNChevronView alloc] initWithFrame:CGRectZero];
	_chevronView.translatesAutoresizingMaskIntoConstraints = NO;
	
	_chevronView.width = 5.0;
	[_chevronView setState:self.effectiveStyle == LNPopupCloseButtonStyleGrabber ? LNChevronViewStateFlat : LNChevronViewStateUp animated:NO];
	
	self.tintColor = [UIColor colorWithWhite:0.5 alpha:1.0];
	[self addSubview:_chevronView];
	
	[NSLayoutConstraint activateConstraints:@[
		[_chevronView.topAnchor constraintEqualToAnchor:self.topAnchor],
		[_chevronView.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
		[_chevronView.widthAnchor constraintEqualToConstant:self.effectiveStyle == LNPopupCloseButtonStyleGrabber ? LNPopupCloseButtonGrabberWidth() : 40],
		[_chevronView.heightAnchor constraintEqualToConstant:self.effectiveStyle == LNPopupCloseButtonStyleGrabber ? 15 : 20],
	]];
}

- (void)_setupForCircularButton
{
#if !TARGET_OS_MACCATALYST
	UIBlurEffectStyle blurStyle = UIBlurEffectStyleSystemChromeMaterial;
	
	_effectView = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:blurStyle]];
	_effectView.userInteractionEnabled = NO;
	[self addSubview:_effectView];
	
	UIVisualEffectView* highlightEffectView = [[UIVisualEffectView alloc] initWithEffect:[UIVibrancyEffect effectForBlurEffect:(UIBlurEffect*)_effectView.effect]];
	highlightEffectView.autoresizingMask = UIViewAutoresizingFlexibleHeight | UIViewAutoresizingFlexibleWidth;
	highlightEffectView.frame = _effectView.contentView.bounds;
	_highlightView = [[UIView alloc] initWithFrame:highlightEffectView.contentView.bounds];
	_highlightView.backgroundColor = [UIColor colorWithWhite:1.0f alpha:0.2f];
	_highlightView.autoresizingMask = UIViewAutoresizingFlexibleHeight | UIViewAutoresizingFlexibleWidth;
	_highlightView.alpha = 0.0;
	[highlightEffectView.contentView addSubview:_highlightView];
	[_effectView.contentView addSubview:highlightEffectView];
#endif

	UIImageSymbolConfiguration* imageConfig = [UIImageSymbolConfiguration configurationWithPointSize:15 weight:UIImageSymbolWeightHeavy scale:UIImageSymbolScaleSmall];
	UIImage* image = [[UIImage systemImageNamed:@"chevron.down" withConfiguration:imageConfig] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
	
	if(@available(iOS 15.0, *))
	{
		UIButtonConfiguration* config = [UIButtonConfiguration grayButtonConfiguration];
		config.image = image;
		self.configuration = config;
	}
	
	[self addTarget:self action:@selector(_didTouchDown) forControlEvents:UIControlEventTouchDown];
	[self addTarget:self action:@selector(_didTouchDragExit) forControlEvents:UIControlEventTouchDragExit];
	[self addTarget:self action:@selector(_didTouchDragEnter) forControlEvents:UIControlEventTouchDragEnter];
	[self addTarget:self action:@selector(_didTouchUp) forControlEvents:UIControlEventTouchUpInside];
	[self addTarget:self action:@selector(_didTouchUp) forControlEvents:UIControlEventTouchUpOutside];
	[self addTarget:self action:@selector(_didTouchCancel) forControlEvents:UIControlEventTouchCancel];

#if !TARGET_OS_MACCATALYST
	self.layer.shadowColor = [UIColor blackColor].CGColor;
	self.layer.shadowOpacity = 0.15;
	self.layer.shadowRadius = 4.0;
	self.layer.shadowOffset = CGSizeMake(0, 0);
	self.layer.masksToBounds = NO;
#endif
	
	self.tintColor = [UIColor labelColor];
	[self setTitleColor:self.tintColor forState:UIControlStateNormal];
	
	if(ln_unavailable(iOS 15.0, *))
	{
		[self setImage:image forState:UIControlStateNormal];
	}
}

- (void)_setupForGlassButton API_AVAILABLE(ios(26.0))
{
	UIButtonConfiguration* glassConfig;
	switch(self.effectiveStyle)
	{
		case LNPopupCloseButtonStyleGlass:
			glassConfig = UIButtonConfiguration.glassButtonConfiguration;
			break;
		case LNPopupCloseButtonStyleClearGlass:
			glassConfig = UIButtonConfiguration.clearGlassButtonConfiguration;
			break;
		case LNPopupCloseButtonStyleProminentGlass:
			glassConfig = UIButtonConfiguration.prominentGlassButtonConfiguration;
			break;
		case LNPopupCloseButtonStyleProminentClearGlass:
			glassConfig = UIButtonConfiguration.prominentClearGlassButtonConfiguration;
			break;
		case LNPopupCloseButtonStyleShinyGlass:
			static NSString* const shinyGlassConfig = LNPopupHiddenString("_posterSwitcherGlassButtonConfiguration");
			if([UIButtonConfiguration respondsToSelector:NSSelectorFromString(shinyGlassConfig)])
			{
				glassConfig = [UIButtonConfiguration valueForKey:shinyGlassConfig];
			}
			else
			{
				glassConfig = UIButtonConfiguration.glassButtonConfiguration;
			}
			break;
		default:
			return;
			break;
	}
	
	UIFont* fontToUse = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
	fontToUse = [UIFont fontWithDescriptor:[fontToUse.fontDescriptor fontDescriptorByAddingAttributes:@{
		UIFontDescriptorTraitsAttribute: @{ UIFontWeightTrait: @(UIFontWeightMedium) }
	}] size:fontToUse.pointSize];
	
	glassConfig.image = [UIImage systemImageNamed:@"xmark"];
	glassConfig.preferredSymbolConfigurationForImage = [UIImageSymbolConfiguration configurationWithFont:fontToUse scale:UIImageSymbolScaleLarge];
	self.configuration = glassConfig;
}

- (void)_didTouchDown
{
	[self _setHighlighted:YES animated:NO];
}

- (void)_didTouchDragExit
{
	[self _setHighlighted:NO animated:YES];
}

- (void)_didTouchDragEnter
{
	[self _setHighlighted:YES animated:YES];
}

- (void)_didTouchUp
{
	[self _setHighlighted:NO animated:YES];
}

- (void)_didTouchCancel
{
	[self _setHighlighted:NO animated:YES];
}

- (void)_setHighlighted:(BOOL)highlighted animated:(BOOL)animated
{
	if(self.effectiveStyle == LNPopupCloseButtonStyleRound)
	{
		dispatch_block_t alphaBlock = ^{
			_highlightView.alpha = highlighted ? 1.0 : 0.0;
			_highlightView.alpha = highlighted ? 1.0 : 0.0;
		};
		
		if(animated)
		{
			[UIView animateWithDuration:0.2 delay:0.0 options:UIViewAnimationOptionBeginFromCurrentState animations:^{
				alphaBlock();
			} completion:nil];
		}
		else
		{
			alphaBlock();
		}
	}
}

- (void)layoutSubviews
{
	[super layoutSubviews];
	
	if(self.effectiveStyle == LNPopupCloseButtonStyleRound)
	{
		[self sendSubviewToBack:_effectView];
		
		CGFloat minSideSize = MIN(self.bounds.size.width, self.bounds.size.height);
		
		_effectView.frame = self.bounds;
		CAShapeLayer *maskLayer = [[CAShapeLayer alloc] init];
		maskLayer.rasterizationScale = [UIScreen mainScreen].nativeScale;
		maskLayer.shouldRasterize = YES;
		
		CGPathRef path = CGPathCreateWithRoundedRect(self.bounds, minSideSize / 2, minSideSize / 2, NULL);
		maskLayer.path = path;
		CGPathRelease(path);
		
		_effectView.layer.mask = maskLayer;
		
		CGRect imageFrame = self.imageView.frame;
		imageFrame.origin.y += 0.5;
		self.imageView.frame = imageFrame;
	}
}

- (CGSize)sizeThatFits:(CGSize)size
{
	CGSize rv;
	if(_LNPopupCloseButtonStyleIsGlass(self.effectiveStyle))
	{
#if TARGET_OS_MACCATALYST
		rv = [_LNPopupCatalystHelper metricsForScene:self.window.windowScene].glassButtonSize;
#else
		rv = _popupContentView.glassButtonSize;
#endif
	}
	else if(self.effectiveStyle == LNPopupCloseButtonStyleRound)
	{
#if TARGET_OS_MACCATALYST
		rv = CGSizeMake(30, 30);
#else
		rv = CGSizeMake(24, 24);
#endif
	}
	else if(self.effectiveStyle == LNPopupCloseButtonStyleChevron)
	{
		rv = CGSizeMake(42, 25);
	}
	else
	{
		rv = CGSizeMake(LNPopupCloseButtonGrabberWidth(), 25);
	}
	
	rv.width = __LNPopupScaledFloat(rv.width, self.traitCollection);
	rv.height = __LNPopupScaledFloat(rv.height, self.traitCollection);
	
	return rv;
}

- (CGSize)intrinsicContentSize
{
	return [self sizeThatFits:CGSizeZero];
}

- (void)_setButtonContainerStationary
{
	if(self.effectiveStyle != LNPopupCloseButtonStyleChevron)
	{
		return;
	}
	
	[_chevronView setState:LNChevronViewStateUp animated:YES];
}

- (void)_setButtonContainerTransitioning
{
	if(self.effectiveStyle != LNPopupCloseButtonStyleChevron)
	{
		return;
	}
	
	[_chevronView setState:LNChevronViewStateFlat animated:YES];
}

- (void)setTintColor:(UIColor *)tintColor
{
	[super setTintColor:tintColor];
	
	_chevronView.tintColor = self.tintColor;
}

- (void)tintColorDidChange
{
	[super tintColorDidChange];
	
	if(_LNPopupCloseButtonStyleIsGlass(self.effectiveStyle) == NO)
	{
		[self setTitleColor:self.tintColor forState:UIControlStateNormal];
	}
}

- (nullable UIPointerStyle *)pointerInteraction:(UIPointerInteraction *)interaction styleForRegion:(UIPointerRegion *)region  API_AVAILABLE(ios(13.4))
{
	UIPointerLiftEffect* effect = [UIPointerLiftEffect effectWithPreview:[[UITargetedPreview alloc] initWithView:self]];
	UIPointerShape* shape = nil;//[UIPointerShape shapeWithRoundedRect:interaction.view.frame];
	
	return [UIPointerStyle styleWithEffect:effect shape:shape];
}

@end
