//
//  LNPopupContentView.h
//  LNPopupController
//
//  Created by Léo Natan on 2015-09-23.
//  Copyright © 2015-2026 Léo Natan. All rights reserved.
//

#import <UIKit/UIKit.h>
#import <LNPopupController/LNPopupDefinitions.h>
#import <LNPopupController/LNPopupCloseButton.h>

NS_ASSUME_NONNULL_BEGIN

NS_SWIFT_UI_ACTOR
@interface LNPopupInteractionPanGestureRecognizer : UIPanGestureRecognizer

/// Enables or disables indirect pointer (e.g. mouse pointer) interactions with the popup content view.
@property (nonatomic, assign) BOOL allowsIndirectPointerInteraction;

@end

/// The corner radii of a view.
typedef struct __attribute__((objc_boxable)) LNPopupViewCorners {
	CGSize leftBottom;
	CGSize rightBottom;
	CGSize rightTop;
	CGSize leftTop;
} LNPopupViewCorners;

@interface NSValue (LNPopupViewCornersSupport)

/// Creates a value object containing the specified corner radii.
+ (NSValue*)valueWithViewCorners:(LNPopupViewCorners)corners;

/// The corner radii contained in the value object.
@property (nonatomic, readonly) LNPopupViewCorners viewCornersValue;

@end

NS_SWIFT_UI_ACTOR
/// Holds the popup content container view, as well as the popup close button and the popup interaction gesture recognizer.
@interface LNPopupContentView : UIView <UIAppearanceContainer>

/// The gesture recognizer responsible for interactive opening and closing of the popup. (read-only)
///
/// The system installs this gesture recognizer on either the popup bar or the popup content view and uses it to open or close the popup.
///
/// Be careful with modifying this gesture recognizer. It is shared for interactively opening the popup by panning the popup bar (when it is closed), or interactively closing the popup interactively by panning the popup content view (when the popup is open). If you disable the gesture recognizer after opening the popup, you must monitor the state of the popup and reenable the gesture recognizer once closed by the user or through code.
@property (nonatomic, strong, readonly) LNPopupInteractionPanGestureRecognizer* popupInteractionGestureRecognizer;

/// The popup close button style.
///
/// Defaults to ``LNPopupCloseButton/Style/default``.
@property (nonatomic, assign) LNPopupCloseButtonStyle popupCloseButtonStyle UI_APPEARANCE_SELECTOR;

/// The effective popup close button style used by the system. (read-only)
///
/// Use this property's value to determine, at runtime, what the result of `LNPopupCloseButtonStyle.default` is.
@property (nonatomic, assign, readonly) LNPopupCloseButtonStyle effectivePopupCloseButtonStyle;

/// The popup close button positioning.
///
/// Defaults to ``LNPopupCloseButton/Positioning/default``.
///
/// The value of this property only has effect if the system positions the popup close button.
@property (nonatomic, assign) LNPopupCloseButtonPositioning popupCloseButtonPositioning UI_APPEARANCE_SELECTOR;

/// The effective popup close button positioning used by the system. (read-only)
///
/// Use this property's value to determine, at runtime, what the result of `LNPopupCloseButtonPositioning.default` is.
///
/// - Note: On devices with a vertical bar, such as the iPhone Duo, `.leading` and `.trailing` values result in a close button positioned at the top of the vertical bar. This can be controlled by `UIViewController.preferredVerticalBarBehavior` in your popup content view controller.
@property (nonatomic, assign, readonly) LNPopupCloseButtonPositioning effectivePopupCloseButtonPositioning;

/// The popup close button. (read-only)
@property (nonatomic, strong, readonly) LNPopupCloseButton* popupCloseButton;

/// The popup content view background effect, used when the popup content controller's view has transparency.
///
/// Use `nil` value to inherit an appropriate effect from the popup bar when possible, or use a default effect.
///
/// Defaults to `nil`.
///
/// - Note: Starting with iOS 26, glass (default) and blur effects are supported.
@property (nonatomic, copy, nullable) UIVisualEffect* backgroundEffect UI_APPEARANCE_SELECTOR;

/// A Boolean value that indicates whether the popup content view is translucent (`true`) or not (`false`).
///
/// Defaults to `true`.
@property(nonatomic, assign, getter=isTranslucent) BOOL translucent UI_APPEARANCE_SELECTOR;

/// A Boolean value indicating if content transition is allowed with this popup content view.
///
/// Disable this in cases where the transition introduces unwanted layout issues.
///
/// Supported on iOS 26.0 and later.
///
///	Defaults to `true`.
///
/// - Note: This does not disable popup image transitions.
@property(nonatomic, assign) BOOL allowsContentTransition;

/// Explicitly sets the popup close button layout margins to a boxed `NSDirectionalEdgeInsets` value.
///
/// Set to `nil` to use the system layout.
///
/// - Note: Only set this in cases where the default system behavior is insufficient.
@property (nonatomic, strong, nullable) NSValue* /* NSDirectionalEdgeInsets */ closeButtonLayoutMargins NS_REFINED_FOR_SWIFT;

/// Explicitly sets the corner values of the popup content view to a boxed `LNPopupViewCorners` value.
///
/// Set to `nil` to use the system corner configuration.
///
/// - Note: Only set this in cases where the default system behavior is insufficient.
@property (nonatomic, strong, nullable) NSValue* /* LNPopupViewCorners */ cornerValues NS_REFINED_FOR_SWIFT;

@end

NS_ASSUME_NONNULL_END
