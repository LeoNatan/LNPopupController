//
//  SettingsLivePreview.swift
//  LNPopupSettings
//
//  Created by Léo Natan on 2/12/26.
//  Copyright © 2026 Léo Natan. All rights reserved.
//

import SwiftUI

#if LNPOPUP

import LNPopupController

@available(iOS 17.0, *)
struct SettingsLivePreview: View {
	var body: some View {
		SettingsLivePreviewRepresentable()
	}
}

@available(iOS 17.0, *)
fileprivate struct SettingsLivePreviewRepresentable: UIViewControllerRepresentable {
	let settings = PopupSettings()

	func makeUIViewController(context: Context) -> SettingsLivePreviewViewController {
		SettingsLivePreviewViewController()
	}

	func updateUIViewController(_ uiViewController: SettingsLivePreviewViewController, context: Context) {
		applyEnvironmentTraits(to: uiViewController, from: context.environment)
		uiViewController.apply(settings)
	}

	func applyEnvironmentTraits(to controller: UIViewController, from environment: EnvironmentValues) {
		controller.traitOverrides.userInterfaceStyle = UIUserInterfaceStyle(environment.colorScheme)
		controller.traitOverrides.accessibilityContrast = UIAccessibilityContrast(environment.colorSchemeContrast)
		controller.traitOverrides.preferredContentSizeCategory = UIContentSizeCategory(environment.dynamicTypeSize)
		controller.traitOverrides.layoutDirection = UITraitEnvironmentLayoutDirection(environment.layoutDirection)
		controller.traitOverrides.legibilityWeight = UILegibilityWeight(environment.legibilityWeight)
		controller.traitOverrides.horizontalSizeClass = UIUserInterfaceSizeClass(environment.horizontalSizeClass)
		controller.traitOverrides.verticalSizeClass = UIUserInterfaceSizeClass(environment.verticalSizeClass)
		controller.traitOverrides.displayScale = environment.displayScale
	}

	func sizeThatFits(_ proposal: ProposedViewSize, uiViewController: SettingsLivePreviewViewController, context: Context) -> CGSize? {
		proposal.replacingUnspecifiedDimensions()
	}
}

@available(iOS 17.0, *)
fileprivate class SettingsLivePreviewViewController: UIViewController {
	struct ContentKey: Equatable {
		let transitionType: Int
		let disableDemoSceneColors: Bool
		let longerLoremIpsumTitles: Bool
	}

	var settings: PopupSettings?
	
	let contentController = {
		let rv = UIViewController()
		
		rv.popupItem.title = "Moof!"
		rv.popupItem.image = UIImage(named: "moof_bar")
		rv.popupItem.progress = 0.5
		rv.popupItem.barButtonItems = [
			UIBarButtonItem(image: UIImage(systemName: "play.fill"), style: .plain, target: nil, action: nil),
			UIBarButtonItem(image: UIImage(systemName: "forward.fill"), style: .plain, target: nil, action: nil),
		]
		
		let imageView = UIImageView(image: UIImage(named: "moof"))
		imageView.translatesAutoresizingMaskIntoConstraints = false
		imageView.contentMode = .scaleAspectFill
		rv.view.addSubview(imageView)
		
		NSLayoutConstraint.activate([
			rv.view.leadingAnchor.constraint(equalTo: imageView.leadingAnchor),
			rv.view.trailingAnchor.constraint(equalTo: imageView.trailingAnchor),
			rv.view.topAnchor.constraint(equalTo: imageView.topAnchor),
			rv.view.bottomAnchor.constraint(equalTo: imageView.bottomAnchor),
		])
		
		return rv
	}()

	override func viewDidLoad() {
		super.viewDidLoad()
		
		let imageView = UIImageView(image: UIImage(named: "background"))
		imageView.translatesAutoresizingMaskIntoConstraints = false
		imageView.contentMode = .scaleAspectFill
		view.addSubview(imageView)
		
		NSLayoutConstraint.activate([
			view.leadingAnchor.constraint(equalTo: imageView.leadingAnchor),
			view.trailingAnchor.constraint(equalTo: imageView.trailingAnchor),
			view.topAnchor.constraint(equalTo: imageView.topAnchor),
			view.bottomAnchor.constraint(equalTo: imageView.bottomAnchor),
		])

		view.clipsToBounds = true
		popupOpensOverSplitViewController = false
	}

	override func viewIsAppearing(_ animated: Bool) {
		super.viewIsAppearing(animated)

		applyIfNeeded()
	}

	func apply(_ settings: PopupSettings) {
		self.settings = settings

		applyIfNeeded()
	}

	func reset() {
		popupBar.standardAppearance = LNPopupBarAppearance()
		popupBar.inheritsAppearanceFromDockingView = true
		popupBar.tintColor = nil
		popupBar.customBarViewController = nil
		for interaction in popupBar.interactions where interaction is LNPopupDemoContextMenuInteraction {
			popupBar.removeInteraction(interaction)
		}
		
		if #available(iOS 26.0, *), LNPopupSettingsHasOS26Glass() {
			popupContentView.backgroundEffect = UIGlassEffect(style: .regular)
			popupContentView.closeButtonLayoutMargins = NSDirectionalEdgeInsets(top: 10, leading: 10, bottom: 0, trailing: 10)
			popupContentView.cornerValues = LNPopupViewCorners(radius: 26)
		} else {
			popupContentView.cornerValues = LNPopupViewCorners(radius: 10)
		}
		
		popupBar.imageView.contentMode = .scaleAspectFill
	}
	
	func applyIfNeeded() {
		guard let settings else {
			return
		}

		let useScrollingPopupContent = settings.useScrollingPopupContent

		popupBar.barStyle = settings.barStyle

		reset()

		popupBar.progressViewStyle = settings.progressViewStyle

		__popupInteractionStyle = settings.interactionStyle
		if case .scroll = effectivePopupInteractionStyle, useScrollingPopupContent <= 0 {
			__popupInteractionStyle = .automatic
		}

		popupContentView.popupCloseButtonStyle = settings.closeButtonStyle
		popupContentView.popupCloseButtonPositioning = settings.closeButtonPositioning
		if popupContentView.popupCloseButton.effectiveStyle == .prominentGlass {
			popupContentView.popupCloseButton.tintColor = view.backgroundColor
		} else {
			popupContentView.popupCloseButton.tintColor = nil
		}

		allowPopupHapticFeedbackGeneration = settings.hapticFeedback

		popupBar.limitFloatingContentWidth = settings.limitFloatingWidth
		popupBar.inheritsBottomBarMetrics = settings.minimizationEnabled

		let effectOverride = settings.blurEffectStyle.rawValue
		if effectOverride != UIBlurEffect.Style.default.rawValue && (effectOverride >= 0 || LNPopupSettingsHasOS26Glass()) {
			if #available(iOS 26.0, *), effectOverride < 0 && LNPopupSettingsHasOS26Glass() {
				let glassEffect = UIGlassEffect(style: UIGlassEffect.Style(rawValue: abs(effectOverride) - 1)!)
				glassEffect.isInteractive = true
				popupBar.standardAppearance.floatingBackgroundEffect = glassEffect
			}

			if effectOverride >= 0 {
				if popupBar.effectiveBarStyle == .floating || popupBar.effectiveBarStyle == .floatingCompact {
					popupBar.standardAppearance.floatingBackgroundEffect = UIBlurEffect(style: settings.blurEffectStyle)
				} else {
					popupBar.inheritsAppearanceFromDockingView = false
					popupBar.standardAppearance.backgroundEffect = UIBlurEffect(style: settings.blurEffectStyle)
				}
			}
		}

		if settings.enableCustomizations {
			let appearance = LNPopupBarAppearance()

			let paragraphStyle = NSMutableParagraphStyle()
			paragraphStyle.alignment = .right
			paragraphStyle.lineBreakMode = .byTruncatingTail

			appearance.__titleTextAttributes = [.paragraphStyle: paragraphStyle, .font: UIFontMetrics(forTextStyle: .headline).scaledFont(for: UIFont(name: "Chalkduster", size: 14)!), .foregroundColor: UIColor.yellow]
			appearance.__subtitleTextAttributes = [.paragraphStyle: paragraphStyle, .font: UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: UIFont(name: "Chalkduster", size: 12)!), .foregroundColor: UIColor.green]

			appearance.floatingBarBackgroundShadow?.shadowColor = UIColor.red
			appearance.floatingBarBackgroundShadow?.shadowOffset = .zero

			appearance.imageShadow?.shadowColor = UIColor.yellow

			if popupBar.barStyle == .floating || popupBar.barStyle == .floatingCompact || (popupBar.barStyle == .default && ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 17) {
				appearance.floatingBackgroundEffect = UIBlurEffect(style: .dark)
			} else {
				appearance.backgroundEffect = UIBlurEffect(style: .dark)
				popupBar.inheritsAppearanceFromDockingView = false
			}

			popupBar.tintColor = .yellow
			popupBar.standardAppearance = appearance
		}

		if settings.shineEnabled {
			if #available(iOS 27.0, *) {
				let glass = UIGlassEffect.shiny
				glass.isInteractive = true
				popupBar.standardAppearance.floatingBackgroundEffect = glass
			} else {
				popupBar.standardAppearance.isFloatingBarShineEnabled = true
			}
		}

		popupBar.standardAppearance.marqueeScrollEnabled = settings.marqueeEnabled
		popupBar.standardAppearance.coordinateMarqueeScroll = settings.marqueeCoordinationEnabled

		shouldExtendPopupBarUnderSafeArea = settings.extendBar

		if settings.contextMenu {
			popupBar.addInteraction(LNPopupDemoContextMenuInteraction(title: true))
		}

		if settings.customPopupBar {
			shouldExtendPopupBarUnderSafeArea = false
			popupBar.inheritsAppearanceFromDockingView = false
			popupBar.customBarViewController = ManualLayoutCustomBarViewController(userCustomCornerConfiguration: false)
			popupBar.standardAppearance.configureWithTransparentBackground()
		}

		popupContentView.popupInteractionGestureRecognizer.allowsIndirectPointerInteraction = settings.enableIndirectPointerInteraction

		if popupContent == nil && view.window != nil {
			presentPopupBar(with: contentController, animated: false)
		}
	}
}

#endif
