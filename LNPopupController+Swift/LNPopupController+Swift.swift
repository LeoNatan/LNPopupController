//
//  LNPopupController+Swift.swift
//  LNPopupController
//
//  Created by Léo Natan on 2021-08-02.
//  Copyright © 2015-2026 Léo Natan. All rights reserved.
//

import UIKit
import SwiftUI
#if canImport(LNPopupController_ObjC)
@_exported import LNPopupController_ObjC
#endif

public
extension Double {
	/// The default popup snap percent. See `UIViewController.PopupInteractionStyle.customizedSnap(percent:)` for more information.
	static var defaultPopupSnapPercent: Double {
		return __LNSnapPercentDefault
	}
}

public
extension UIViewController {
	/// Available interaction styles with the popup bar and popup content view.
	enum PopupInteractionStyle {
		/// The default interaction style for the current environment.
		case `default`
		/// Drag interaction style.
		case drag
		/// Snap interaction style.
		case snap
		/// Customized snap interaction style.
		/// - Parameter percent: The percent of the container controller's view height to drag before closing the popup.
		case customizedSnap(percent: Double)
		/// Scroll interaction style.
		case scroll
		/// Automatic interaction style.
		///
		/// Use this to let the system manage popup interactions.
		///
		/// The system may choose different interaction styles for opening and closing the popup.
		case automatic
		/// No interaction.
		case none
	}

	
	/// The popup interaction style.
	var popupInteractionStyle: PopupInteractionStyle {
		get {
			switch __popupInteractionStyle {
			case .default:
				.default
			case .drag:
				.drag
			case .snap:
				__popupSnapPercent == .defaultPopupSnapPercent ? .snap : .customizedSnap(percent: __popupSnapPercent)
			case .scroll:
				.scroll
			case .automatic:
				.automatic
			case .none:
				.none
			@unknown default:
				fatalError("Please open an issue here: https://github.com/LeoNatan/LNPopupController/issues/new/choose")
			}
		}
		set {
			switch newValue {
			case .default:
				__popupInteractionStyle = .default
				return
			case .drag:
				__popupInteractionStyle = .drag
				return
			case .snap:
				__popupInteractionStyle = .snap
				__popupSnapPercent = .defaultPopupSnapPercent
				return
			case .customizedSnap(let percent):
				__popupInteractionStyle = .snap
				__popupSnapPercent = percent
				return
			case .scroll:
				__popupInteractionStyle = .scroll
				return
			case .automatic:
				__popupInteractionStyle = .automatic
			case .none:
				__popupInteractionStyle = .none
				return
			}
		}
	}
	
	/// The effective popup interaction style. (read-only)
	///
	/// Use this property's value to determine, at runtime, what interaction style the system has chosen to use.
	///
	/// - Note: This property does not resolve the automatic interaction style.
	var effectivePopupInteractionStyle: PopupInteractionStyle {
		switch __effectivePopupInteractionStyle {
		case .drag:
			.drag
		case .snap:
			__popupSnapPercent == .defaultPopupSnapPercent ? .snap : .customizedSnap(percent: __popupSnapPercent)
		case .scroll:
			.scroll
		case .automatic:
			.automatic
		case .none:
			.none
		case .default:
			fallthrough
		@unknown default:
			fatalError("Please open an issue here: https://github.com/LeoNatan/LNPopupController/issues/new/choose")
		}
	}
}

public
extension LNPopupItem {
	/// The popup item's attributed title.
	///
	/// If no title or subtitle is set, the system will use the view controller's title.
	@available(iOS 15, *)
	var attributedTitle: AttributedString? {
		get {
			return __attributedTitle != nil ? AttributedString(__attributedTitle.unsafelyUnwrapped) : nil
		}
		set {
			__attributedTitle = newValue == nil ? nil : NSAttributedString(newValue.unsafelyUnwrapped)
		}
	}
	
	/// The popup item's attributed subtitle.
	@available(iOS 15, *)
	var attributedSubtitle: AttributedString? {
		get {
			return __attributedSubtitle != nil ? AttributedString(__attributedSubtitle.unsafelyUnwrapped) : nil
		}
		set {
			__attributedSubtitle = newValue == nil ? nil : NSAttributedString(newValue.unsafelyUnwrapped)
		}
	}
}

public
extension LNPopupBarAppearance {
	/// Display attributes for the popup bar’s title text.
	///
	/// Only attributes from the UIKit scope are supported.
	@available(iOS 15, *)
	var titleTextAttributes: AttributeContainer? {
		get {
			return __titleTextAttributes != nil ? AttributeContainer(__titleTextAttributes.unsafelyUnwrapped) : nil
		}
		set {
			__titleTextAttributes = newValue != nil ? Dictionary(newValue.unsafelyUnwrapped) : nil
		}
	}
	
	/// Display attributes for the popup bar’s subtitle text.
	///
	/// Only attributes from the UIKit scope are supported.
	@available(iOS 15, *)
	var subtitleTextAttributes: AttributeContainer? {
		get {
			return __subtitleTextAttributes != nil ? AttributeContainer(__subtitleTextAttributes.unsafelyUnwrapped) : nil
		}
		set {
			__subtitleTextAttributes = newValue != nil ? Dictionary(newValue.unsafelyUnwrapped) : nil
		}
	}
	
	/// A configuration that defines the corners of the floating background view.
	///
	/// Set to `nil` to use the system default.
	@available(iOS 26, *)
	var floatingBackgroundCornerConfiguration: UICornerConfiguration? {
		//These convert from/to Swift UIKit.UICornerConfiguration to/from Objective C UICornerConfiguration
		get {
			if let __floatingBackgroundCornerConfiguration {
				let helper = UIView()
				helper.setValue(__floatingBackgroundCornerConfiguration, forKey: "cornerConfiguration")
				return helper.cornerConfiguration
			} else {
				return nil
			}
		}
		set {
			if let newValue {
				let helper = UIView()
				helper.cornerConfiguration = newValue
				setValue(helper.value(forKey: "cornerConfiguration"), forKey: "floatingBackgroundCornerConfiguration")
			} else {
				__floatingBackgroundCornerConfiguration = nil
			}
		}
	}
}

public
extension UIViewController {
	/// Presents an interactive popup bar in the receiver's view hierarchy and optionally opens the popup in the same animation.
	///
	/// You may call this method multiple times with different content controllers, triggering replacement to the popup content view and update to the popup bar, if the popup is open or the bar presented, respectively.
	///
	/// The provided controller is retained by the system and will be released once a different controller is presented or when the popup bar is dismissed.
	///
	/// The popup bar is attached to the receiver's docking view. See ``UIViewController/bottomDockingViewForPopupBar`` for more information on the bottom docking view.
	///
	/// - Parameters:
	///   - contentViewController: The controller for popup presentation.
	///   - openPopup: Pass `true` to open the popup in the same animation; otherwise, pass `false`.
	///   - animated: Pass `true` to animate the presentation; otherwise, pass `false`.
	///   - completion: The closure to execute after the presentation finishes. This closure has no return value and takes no parameters. You may specify `nil` for this parameter.
	func presentPopupBar(with contentViewController: UIViewController, openPopup: Bool = false, animated: Bool = true, completion: (() -> Void)? = nil) {
		__presentPopupBar(withContentViewController: contentViewController, openPopup: openPopup, animated: animated, completion: completion)
	}
	
	/// Presents an interactive popup bar in the receiver's view hierarchy and optionally opens the popup in the same animation.
	///
	/// You may call this method multiple times with different content controllers, triggering replacement to the popup content view and update to the popup bar, if the popup is open or the bar presented, respectively.
	///
	/// The provided controller is retained by the system and will be released once a different controller is presented or when the popup bar is dismissed.
	///
	/// The popup bar is attached to the receiver's docking view. See ``UIViewController/bottomDockingViewForPopupBar`` for more information on the bottom docking view.
	///
	/// - Parameters:
	///   - contentViewController: The controller for popup presentation.
	///   - openPopup: Pass `true` to open the popup in the same animation; otherwise, pass `false`.
	///   - animated: Pass `true` to animate the presentation; otherwise, pass `false`.
	///   - completion: The closure to execute after the presentation finishes. This closure has no return value and takes no parameters. You may specify `nil` for this parameter.
	@available(*, deprecated, message: "Use presentPopupBar(with:openPopup:animated:completion:) instead.")
	func presentPopupBar(withContentViewController contentViewController: UIViewController, openPopup: Bool = false, animated: Bool = true, completion: (() -> Void)? = nil) {
		__presentPopupBar(withContentViewController: contentViewController, openPopup: openPopup, animated: animated, completion: completion)
	}
	
	/// Opens the popup, displaying the content view controller's view.
	/// - Parameters:
	///   - animated: Pass `true` to animate; otherwise, pass `false`.
	///   - completion: The closure to execute after the popup is opened. This closure has no return value and takes no parameters. You may specify `nil` for this parameter.
	func openPopup(animated: Bool = true, completion: (() -> Void)? = nil) {
		__openPopup(animated: animated, completion: completion)
	}
	
	/// Closes the popup, hiding the content view controller's view.
	/// - Parameters:
	///   - animated: Pass `true` to animate; otherwise, pass `false`.
	///   - completion: The closure to execute after the popup is closed. This closure has no return value and takes no parameters. You may specify `nil` for this parameter.
	func closePopup(animated: Bool = true, completion: (() -> Void)? = nil) {
		__closePopup(animated: animated, completion: completion)
	}
	
	/// Dismisses the popup presentation, closing the popup if open and dismissing the popup bar.
	/// - Parameters:
	///   - animated: Pass `true` to animate; otherwise, pass `false`.
	///   - completion: The closure to execute after the dismissal. This closure has no return value and takes no parameters. You may specify `nil` for this parameter.
	func dismissPopupBar(animated: Bool = true, completion: (() -> Void)? = nil) {
		__dismissPopupBar(animated: animated, completion: completion)
	}
}

public
extension LNPopupBar {
	/// A trait that specifies the `LNPopupBar.Environment`, if any, of the view or view controller. It is set on popup bars, views inside custom popup bars and popup content view controllers. Defaults to `LNPopupBar.Environment.unspecified`.
	struct EnvironmentTrait: UITraitDefinition {
		public static let defaultValue = LNPopupBar.Environment.unspecified
		public static let name = "LNPopupBarEnvironmentTrait"
		public static let identifier = "com.LeoNatan.LNPopupController.LNPopupBarEnvironmentTrait"
	}
	
	@available(iOS 17.0, *)
	struct Placement: EnvironmentKey, UITraitBridgedEnvironmentKey {
		public static
		let defaultValue = LNPopupBar.Environment.unspecified
		
		public static
		func read(from traitCollection: UITraitCollection) -> LNPopupBar.Environment {
			traitCollection.popupBarEnvironment
		}
		
		public static
		func write(to mutableTraits: inout any UIMutableTraits, value: LNPopupBar.Environment) {
			
		}
	}
}

public
extension LNPopupContentView {
	/// Explicitly sets the popup close button layout margins.
	///
	/// Set to `nil` to use the system layout.
	///
	/// - Note: Only set this in cases where the default system behavior is insufficient.
	var closeButtonLayoutMargins: NSDirectionalEdgeInsets? {
		get {
			__closeButtonLayoutMargins?.directionalEdgeInsetsValue
		}
		set {
			__closeButtonLayoutMargins = newValue.map { NSValue(directionalEdgeInsets: $0) }
		}
	}
	
	/// Explicitly sets the corner values of the popup content view.
	///
	/// Set to `nil` to use the system corner configuration.
	///
	/// - Note: Only set this in cases where the default system behavior is insufficient.
	var cornerValues: LNPopupViewCorners? {
		get {
			__cornerValues?.viewCornersValue
		}
		set {
			__cornerValues = newValue.map { NSValue(viewCorners: $0) }
		}
	}
}

public
extension UITraitCollection {
	/// The popup bar environment represents whether a given trait collection is from a popup bar, a view in a custom popup bar or a popup content view controller.
	var popupBarEnvironment: LNPopupBar.Environment {
		guard #available(iOS 17.0, *) else {
			return .unspecified
		}
		
		return self[LNPopupBar.EnvironmentTrait.self]
	}
	
	/// The popup bar environment represents whether a given trait collection is from a popup bar, a view in a custom popup bar or a popup content view controller.
	@available(*, deprecated, message: "Use popupBarEnvironment instead.")
	var popUpBarEnvironment: LNPopupBar.Environment  {
		return self.popupBarEnvironment
	}
}

public
extension EnvironmentValues {
	/// The current placement of the popup bar.
	///
	/// An ``LNPopupBar/Environment/unspecified`` value corresponds to an undefined placement.
	var popupBarPlacement: LNPopupBar.Environment {
		get {
			guard #available(iOS 26.0, *) else {
				return .regular
			}
			
			return self[LNPopupBar.Placement.self] }
		set {
			guard #available(iOS 26.0, *) else { return }
			self[LNPopupBar.Placement.self] = newValue
		}
	}
}

public
extension LNPopupViewCorners {
	/// Creates corner radii with the same circular radius for all corners.
	/// - Parameter radius: The radius of each corner.
	init(radius: CGFloat) {
		let size = CGSize(width: radius, height: radius)
		self.init(leftBottom: size, rightBottom: size, rightTop: size, leftTop: size)
	}
	
	/// Creates corner radii with a circular radius for each corner.
	/// - Parameters:
	///   - leftBottom: The radius of the bottom-left corner.
	///   - rightBottom: The radius of the bottom-right corner.
	///   - rightTop: The radius of the top-right corner.
	///   - leftTop: The radius of the top-left corner.
	init(leftBottom: CGFloat, rightBottom: CGFloat, rightTop: CGFloat, leftTop: CGFloat) {
		self.init(leftBottom: CGSize(width: leftBottom, height: leftBottom), rightBottom: CGSize(width: rightBottom, height: rightBottom), rightTop: CGSize(width: rightTop, height: rightTop), leftTop: CGSize(width: leftTop, height: leftTop))
	}
	
	/// Corner radii with a zero radius for all corners.
	static let zero = LNPopupViewCorners()
}
