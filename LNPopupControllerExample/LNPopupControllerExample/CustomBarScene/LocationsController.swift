//
//  LocationsController.swift
//  LNPopupControllerExample
//
//  Created by Léo Natan on 2016-12-30.
//  Copyright © 2015-2026 Léo Natan. All rights reserved.
//

import UIKit
#if LNPOPUP
import LNPopupController
#endif

class LocationsController: UITableViewController, UISearchBarDelegate {
	@IBOutlet weak var searchBar: UISearchBar!
	
#if LNPOPUP
	var contentController: UIViewController {
		return navigationController ?? self
	}
	
	var contentPopupItem: LNPopupItem {
		return contentController.popupItem
	}
#endif
		
	override func viewDidLoad() {
		super.viewDidLoad()
		
		let appearance = UINavigationBarAppearance()
		appearance.configureWithTransparentBackground()
		navigationItem.standardAppearance = appearance
		navigationItem.scrollEdgeAppearance = appearance
		navigationItem.compactAppearance = appearance

		searchBar.delegate = self
	}

	override func viewWillAppear(_ animated: Bool) {
		super.viewWillAppear(animated)
		
#if LNPOPUP
		searchBar.text = contentPopupItem.title
#endif
	}
	
	override func scrollViewDidScroll(_ scrollView: UIScrollView) {
		searchBar.resignFirstResponder()
	}
	
	override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)
		searchBar.resignFirstResponder()
#if LNPOPUP
		contentPopupItem.title = tableView.cellForRow(at: indexPath)?.textLabel?.text
		contentController.popupPresentationContainer?.closePopup()
#endif
	}
	
	func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
#if LNPOPUP
		contentPopupItem.title = searchText
#endif
	}

#if LNPOPUP
	override func positionPopupCloseButton(_ popupCloseButton: LNPopupCloseButton) -> Bool {
		if popupCloseButton.superview == nil || popupCloseButton.superview !== navigationItem.rightBarButtonItem?.customView {
			let closeItem = UIBarButtonItem(customView: CloseButtonContainerView(closeButton: popupCloseButton))
			if #available(iOS 26.0, *) {
				//The close button draws its own background
				closeItem.hidesSharedBackground = true
			}
			if #available(iOS 27.1, *) {
				//Custom view items are not placed in the vertical bar by default
				closeItem.axisBehavior = .verticalPreferred
			}
			navigationItem.rightBarButtonItem = closeItem
		}
		
		return true
	}
#endif
}

#if LNPOPUP
private class CloseButtonContainerView: UIView {
	let closeButton: LNPopupCloseButton
	
	init(closeButton: LNPopupCloseButton) {
		self.closeButton = closeButton
		
		super.init(frame: CGRect(origin: .zero, size: closeButton.intrinsicContentSize))
		
		closeButton.translatesAutoresizingMaskIntoConstraints = true
		closeButton.autoresizingMask = []
		addSubview(closeButton)
	}
	
	override func layoutSubviews() {
		super.layoutSubviews()
		
		var center = CGPoint(x: bounds.midX, y: bounds.midY)

		var isInVerticalBar = false
		if #available(iOS 27.1, *) {
			isInVerticalBar = traitCollection.verticalBarEdge != .unspecified
		}

		var navigationBar = isInVerticalBar ? nil : superview
		while navigationBar != nil && !(navigationBar is UINavigationBar) {
			navigationBar = navigationBar?.superview
		}
		if let navigationBar {
			center.y = navigationBar.convert(CGPoint(x: 0, y: navigationBar.bounds.midY), to: self).y
		}
		
		closeButton.bounds = CGRect(origin: .zero, size: closeButton.intrinsicContentSize)
		closeButton.center = center
	}
	
	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}
	
	override var intrinsicContentSize: CGSize {
		return closeButton.intrinsicContentSize
	}
	
	override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
		return super.point(inside: point, with: event) || closeButton.frame.contains(point)
	}
}

#endif

class LocationsNavigationBar: UINavigationBar {
#if LNPOPUP
	override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
		if let container = topItem?.rightBarButtonItem?.customView as? CloseButtonContainerView, container.window != nil, container.closeButton.isUserInteractionEnabled, !container.closeButton.isHidden {
			let pointInButton = convert(point, to: container.closeButton)
			if let hit = container.closeButton.hitTest(pointInButton, with: event) {
				return hit
			}
		}
		
		return super.hitTest(point, with: event)
	}
#endif
}
