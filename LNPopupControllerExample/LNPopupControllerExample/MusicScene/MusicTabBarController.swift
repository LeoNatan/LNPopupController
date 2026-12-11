//
//  MusicTabBarController.swift
//  LNPopupControllerExample
//
//  Created by Léo Natan on 2015-08-23.
//  Copyright © 2015-2026 Léo Natan. All rights reserved.
//

import UIKit

#if LNPOPUP
extension LNPopupItem {
	var isEmptyPlaybackItem: Bool {
		identifier == "noSong"
	}
	
	static
	var emptyPlayback: LNPopupItem {
		let rv = LNPopupItem()
		rv.identifier = "noSong"
		rv.title = NSLocalizedString("Not Playing", comment: "")
		rv.image = UIImage(named: "NotPlaying")?.withRenderingMode(.alwaysOriginal)
		return rv
	}
}
#endif

@available(iOS 18.0, *)
class MusicTabBarController: UITabBarController {
	var convertedTabs = [UITab]()
	
	override var supportedInterfaceOrientations : UIInterfaceOrientationMask {
#if LNPOPUP
		if popupPresentationState == .open {
			return .allButUpsideDown
		}
#endif
		return .portrait
	}

	@available(iOS 27.1, *)
	override var preferredVerticalBarBehavior: UIVerticalBarBehavior {
		UIVerticalBarBehavior(rawValue: UserDefaults.settings.integer(forKey: .duoVerticalBarBehavior))!
	}

	@available(iOS 27.1, *)
	override var childForPreferredVerticalBarBehavior: UIViewController? {
		nil
	}

	var disableSearchTab: Bool {
		UserDefaults.settings.bool(forKey: .disableSearchTab)
	}
	
	var isProminentSearchTab: Bool {
		UserDefaults.settings.bool(forKey: .enableProminentSearchTab)
	}
	
	override func awakeFromNib() {
		if let viewControllers {
			for enumed in viewControllers.enumerated() {
				let vc = enumed.element
				
				let systemItem = vc.tabBarItem?.value(forKey: "systemItem") as? Int
				if systemItem == UITabBarItem.SystemItem.search.rawValue && disableSearchTab == false {
					convertedTabs.append(UISearchTab(viewControllerProvider: { _ in
						vc
					}))
				} else {
					let title: String
					let image: UIImage?
					if systemItem == UITabBarItem.SystemItem.search.rawValue {
						title = NSLocalizedString("Not Search", comment: "")
						image = UIImage(systemName: "loupe")
					} else {
						title = vc.tabBarItem?.title ?? "Tab"
						image = vc.tabBarItem?.image
					}
					
					convertedTabs.append(UITab(title: title, image: image, identifier: enumed.offset.formatted(), viewControllerProvider: { _ in
						vc
					}))
				}
			}
		}
		
		viewControllers = nil
		
		super.awakeFromNib()
	}
	
	override func viewDidLoad() {
		super.viewDidLoad()
		
		tabs = convertedTabs
		mode = .tabSidebar
		if ProcessInfo.processInfo.isMacCatalystApp {
			setTabBarHidden(true, animated: false)
		}
		
#if LNPOPUP
		let barStyle = LNPopupBar.Style(rawValue: UserDefaults.settings.object(forKey: PopupSetting.barStyle)  as? Int ?? 0)!
		
		popupBar.barStyle = barStyle
		popupBar.progressViewStyle = .top
		if #unavailable(iOS 27.0) {
			popupBar.standardAppearance.isFloatingBarShineEnabled = true
		}
		
		popupBar.usesContentControllersAsDataSource = false
		popupBar.popupItem = LNPopupItem.emptyPlayback
		
		popupBar.supportsMinimization = UserDefaults.settings.bool(forKey: PopupSetting.minimizationEnabled)
		popupBar.tintColor = .label
		
		popupInteractionStyle = .automatic
		popupPresentationDelegate = self
		
		let popupContentController: UIViewController
		if #available(iOS 26.0, *), ProcessInfo.processInfo.isMacCatalystApp {
			popupContentController = DemoMusicPlayerController<PlayerViewMac>()
		} else {
			popupContentController = DemoMusicPlayerController<PlayerView>()
		}
		
		presentPopupBar(with: popupContentController)
#else
		if #available(iOS 26.0, *) {
			let view = UIView()
			let accessory = UITabAccessory(contentView: view)
			bottomAccessory = accessory
		}
#endif
		
		if #available(iOS 26.0, *) {
			tabBarMinimizeBehavior = .onScrollDown
		}
		
#if compiler(>=6.4)
		if #available(iOS 27.0, *) {
			if !disableSearchTab && isProminentSearchTab {
				prominentTabIdentifier = "com.apple.UIKit.Search"
			}
		}
#endif
	}
}

#if LNPOPUP
@available(iOS 18.0, *)
extension MusicTabBarController: LNPopupPresentationDelegate {
	func popupPresentationController(_ popupPresentationController: UIViewController, didOpenPopupWithContentController popupContentController: UIViewController, animated: Bool) {
		setNeedsUpdateOfSupportedInterfaceOrientations()
	}
	
	func popupPresentationController(_ popupPresentationController: UIViewController, didClosePopupWithContentController popupContentController: UIViewController, animated: Bool) {
		setNeedsUpdateOfSupportedInterfaceOrientations()
	}
}
#endif
