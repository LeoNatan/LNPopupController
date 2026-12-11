//
//  DemoMusicPlayerController.swift
//  LNPopupControllerExample
//
//  Created by Léo Natan on 2015-08-23.
//  Copyright © 2015-2026 Léo Natan. All rights reserved.
//

#if LNPOPUP
import UIKit
import SwiftUI
import LNPopupController
import ObjectiveC

#if targetEnvironment(macCatalyst)
@_cdecl("LNDemoMusicPlayerController") public
func _DemoMusicPlayerController() -> UIViewController {
	DemoMusicPlayerController<PlayerViewMac>()
}
#endif

protocol MusicPlayerController: AnyObject {
	var nextSong: ((LNPopupItem) -> Bool)? { get set }
	var prevSong: ((LNPopupItem) -> Void)? { get set }
	
	func play()
}

@available(iOS 18.0, *)
class DemoMusicPlayerController<PlatformPlayerView: View & PlaybackStateContainer>: UIHostingController<PlatformPlayerView>, MusicPlayerController {
	let accessibilityDateComponentsFormatter = DateComponentsFormatter()
	var timer : Timer?
	var popupCloseButton: LNPopupCloseButton?
	var closeButtonRegularTopConstraint: NSLayoutConstraint?
	var closeButtonCompactTopConstraint: NSLayoutConstraint?
	var closeButtonRegularSizeTopConstraint: NSLayoutConstraint?
	
	lazy var vibrancyView : UIVisualEffectView = {
		let background = self.view.viewWithTag(666)!
		let rv = UIVisualEffectView(effect: UIVibrancyEffect(blurEffect: UIBlurEffect(style: .systemMaterial), style: .separator))
		rv.translatesAutoresizingMaskIntoConstraints = false
		background.addSubview(rv)
		NSLayoutConstraint.activate([
			rv.leadingAnchor.constraint(equalTo: background.leadingAnchor),
			rv.trailingAnchor.constraint(equalTo: background.trailingAnchor),
			rv.topAnchor.constraint(equalTo: background.topAnchor),
			rv.bottomAnchor.constraint(equalTo: background.bottomAnchor)
		])
		
		return rv
	}()
	
	let playerView = PlatformPlayerView()
	
	@objc
	required init() {
		super.init(rootView: playerView)
		
		registerForTraitChanges([LNPopupBar.EnvironmentTrait.self]) { (self: Self, previousTraitCollection) in
			self.reloadBarItems(with: self.traitCollection, animated: true)
		}
		
		playerView.playbackState.onPrevSong = { [weak self] in
			self?.goPrev()
		}
		
		playerView.playbackState.onNextSong = { [weak self] in
			self?.goNext()
		}
		
		updateTimerFromPlayerView()
		updateBarItemsFromPlayerView()
		updateItemProgressFromPlayerView()
		
		accessibilityDateComponentsFormatter.unitsStyle = .spellOut
	}
	
	func updateTimerFromPlayerView() {
		withObservationTracking {
			_ = playerView.playbackState.popupItem
			if playerView.playbackState.isUserScrubbing || !playerView.playbackState.isPlaying {
				stopTimer()
			} else {
				startTimer()
			}
		} onChange: { [weak self] in
			Task { @MainActor in
				self?.updateTimerFromPlayerView()
			}
		}
	}
	
	func updateBarItemsFromPlayerView() {
		withObservationTracking {
			_ = playerView.playbackState.isPlaying
			updateBarItems(with: traitCollection.popupBarEnvironment, animated: true)
		} onChange: { [weak self] in
			Task { @MainActor in
				self?.updateBarItemsFromPlayerView()
			}
		}
	}
	
	func updateItemProgressFromPlayerView() {
		withObservationTracking {
			let progress = playerView.playbackState.progress
			popupItem.progress = popupItem.isEmptyPlaybackItem ? 0.0 : progress
		} onChange: { [weak self] in
			Task { @MainActor in
				self?.updateItemProgressFromPlayerView()
			}
		}

	}
	
	fileprivate func reloadBarItems(with traitCollection: UITraitCollection, animated: Bool = false) {
		guard let popupBar = popupPresentationContainer?.popupBar else {
			return
		}
		
		LNPopupItemSetStandardMusicControls(popupItem, popupBar, popupItem.isEmptyPlaybackItem || !playerView.playbackState.isPlaying, animated, traitCollection, UIAction { [weak self] _ in
			self?.goPrev()
		}, UIAction { [weak self] _ in
			self?.playerView.playbackState.isPlaying.toggle()
		}, UIAction { [weak self] _ in
			self?.goNext()
		})
		updateBarItems(with: traitCollection.popupBarEnvironment, animated: false)
	}
	
	fileprivate func updateBarItems(with popupBarEnvironment: LNPopupBar.Environment, animated: Bool = false) {
		popupItem.barButtonItems?.forEach { $0.isEnabled = !popupItem.isEmptyPlaybackItem }
		
		if let playPauseItem = popupItem.barButtonItems?.first(where: { $0.accessibilityIdentifier == "PlayPauseButton" }) {
			let playPauseImage = UIImage(systemName: playerView.playbackState.isPlaying ? "pause.fill" : "play.fill")
			if animated {
				playPauseItem.setSymbolImage(playPauseImage.unsafelyUnwrapped, contentTransition: .replace)
			} else {
				playPauseItem.image = playPauseImage
			}
		}
	}
	
	override func viewDidMove(toPopupContainerContentView popupContentView: LNPopupContentView?) {
		super.viewDidMove(toPopupContainerContentView: popupContentView)
		
#if targetEnvironment(macCatalyst)
		popupContentView?.popupCloseButtonStyle = .clearGlass
		popupContentView?.popupCloseButtonPositioning = .leading
		popupContentView?.popupCloseButton.traitOverrides.userInterfaceStyle = .dark
#else
		popupContentView?.popupCloseButtonStyle = .grabber
#endif
		
		if popupContentView == nil {
			stopTimer()
		}
	}
	
#if !targetEnvironment(macCatalyst)
	override func positionPopupCloseButton(_ popupCloseButton: LNPopupCloseButton) -> Bool {
		self.popupCloseButton = popupCloseButton
		self.view.setNeedsLayout()
		return true
	}
#endif
	
	override func viewDidLoad() {
		super.viewDidLoad()

		overrideUserInterfaceStyle = .dark
		view.tintColor = .white
	}
	
	override func viewDidLayoutSubviews() {
		super.viewDidLayoutSubviews()
		
		if let popupCloseButton = popupCloseButton, popupCloseButton.superview != vibrancyView.contentView {
			vibrancyView.contentView.addSubview(popupCloseButton)
			
			popupCloseButton.translatesAutoresizingMaskIntoConstraints = false
			
			popupCloseButton.centerXAnchor.constraint(equalTo: view.centerXAnchor).isActive = true
			
			let legacy = { [self] in
				closeButtonRegularTopConstraint = popupCloseButton.topAnchor.constraint(equalTo: vibrancyView.layoutMarginsGuide.topAnchor, constant: -4.6)
			}
			
#if canImport(UIKit, _version: 9127.0.85)
			if #available(iOS 27.2, *) {
				closeButtonRegularTopConstraint = popupCloseButton.topAnchor.constraint(equalTo: view.topAnchor)
			} else {
				legacy()
			}
#else
			legacy()
#endif
			
			closeButtonCompactTopConstraint = popupCloseButton.topAnchor.constraint(equalTo: view.topAnchor, constant: 8)
			closeButtonRegularSizeTopConstraint = popupCloseButton.topAnchor.constraint(equalTo: view.topAnchor, constant: 14.1)
		}
		
		let size = view.bounds.size
		closeButtonCompactTopConstraint?.constant = size.height >= 440 ? 9.7 : 8
		closeButtonRegularSizeTopConstraint?.constant = size.width >= 600 ? 14.1 : 14.6
		
#if canImport(UIKit, _version: 9127.0.85)
		if #available(iOS 27.2, *), let window = view.window {
			closeButtonRegularTopConstraint?.constant = window.layoutGuide(for: .bar(onEdge: UIRectEdge.top, extent: 0.0)).layoutFrame.minY - 4.6
		}
#endif
		
		let windowSafeAreaInsets = view.window?.safeAreaInsets ?? view.safeAreaInsets
		
		let isRightToLeft = view.effectiveUserInterfaceLayoutDirection == .rightToLeft
		let layoutSafeAreaInsets = EdgeInsets(top: windowSafeAreaInsets.top, leading: isRightToLeft ? windowSafeAreaInsets.right : windowSafeAreaInsets.left, bottom: windowSafeAreaInsets.bottom, trailing: isRightToLeft ? windowSafeAreaInsets.left : windowSafeAreaInsets.right)
		if playerView.playbackState.layoutSafeAreaInsets != layoutSafeAreaInsets {
			playerView.playbackState.layoutSafeAreaInsets = layoutSafeAreaInsets
		}
		
		let activeTopConstraint: NSLayoutConstraint?
		if size.width > size.height && size.height < 500 {
			activeTopConstraint = closeButtonCompactTopConstraint
		} else if size.width >= 600 || size.height / size.width < 1.8 {
			activeTopConstraint = closeButtonRegularSizeTopConstraint
		} else {
			activeTopConstraint = closeButtonRegularTopConstraint
		}
		if let activeTopConstraint, activeTopConstraint.isActive == false {
			NSLayoutConstraint.deactivate([closeButtonRegularTopConstraint, closeButtonCompactTopConstraint, closeButtonRegularSizeTopConstraint].compactMap { $0 }.filter { $0 !== activeTopConstraint })
			activeTopConstraint.isActive = true
		}
		
		var closeButtonMaxY: CGFloat = 0
		if let popupCloseButton, popupCloseButton.superview != nil {
			vibrancyView.layoutIfNeeded()
			closeButtonMaxY = popupCloseButton.convert(popupCloseButton.bounds, to: view).maxY
		}
		if playerView.playbackState.closeButtonMaxY != closeButtonMaxY {
			playerView.playbackState.closeButtonMaxY = closeButtonMaxY
		}
	}
	
	override func viewWillTransition(to size: CGSize, with coordinator: any UIViewControllerTransitionCoordinator) {
		super.viewWillTransition(to: size, with: coordinator)
		
		coordinator.animate { context in
			self.reloadBarItems(with: self.traitCollection, animated: context.isAnimated)
		}
	}
	
	override func willTransition(to newCollection: UITraitCollection, with coordinator: any UIViewControllerTransitionCoordinator) {
		super.willTransition(to: newCollection, with: coordinator)
		
		if traitCollection.horizontalSizeClass != newCollection.horizontalSizeClass {
			coordinator.animate { context in
				self.reloadBarItems(with: newCollection, animated: context.isAnimated)
			}
		}
	}
	
	override func popupItemDidChange(_ previousPopupItem: LNPopupItem?) {
		playerView.playbackState.popupItem = popupItem.isEmptyPlaybackItem ? nil : popupItem
		playerView.playbackState.progress = 0.0
		if popupItem.isEmptyPlaybackItem {
			playerView.playbackState.isPlaying = false
		}
		reloadBarItems(with: traitCollection, animated: false)
	}
	
	@objc required dynamic init?(coder aDecoder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}
	
	func startTimer() {
		stopTimer()
		
		timer = Timer(timeInterval: 0.02, target: self, selector: #selector(DemoMusicPlayerController._timerTicked(_:)), userInfo: nil, repeats: true)
		RunLoop.current.add(timer!, forMode: .common)
	}
	
	func stopTimer() {
		if let timer {
			timer.invalidate()
		}
		timer = nil
	}
	
	@objc func _timerTicked(_ timer: Timer) {
		defer {
			popupItem.accessibilityProgressLabel = NSLocalizedString("Playback Progress", comment: "")
			let totalTime = playerView.playbackState.duration
			popupItem.accessibilityProgressValue = "\(accessibilityDateComponentsFormatter.string(from: TimeInterval(popupItem.progress) * totalTime)!) \(NSLocalizedString("of", comment: "")) \(accessibilityDateComponentsFormatter.string(from: totalTime)!)"
		}
		
		playerView.playbackState.progress += 0.001
		
		if playerView.playbackState.progress >= 1.0 {
			stopTimer()
			goNext()
		}
	}
	
	func goNext() {
		if nextSong == nil || nextSong?(popupItem) == false {
			popupPresentationContainer?.popupBar.dataSource = nil
			popupPresentationContainer?.popupBar.popupItem = .emptyPlayback
		}
	}
	
	func goPrev() {
		prevSong?(popupItem)
	}
	
	func play() {
		playerView.playbackState.progress = 0.0
		playerView.playbackState.isPlaying = true
		updateBarItems(with: self.traitCollection.popupBarEnvironment, animated: true)
	}
	
	var nextSong: ((LNPopupItem) -> Bool)? = nil
	var prevSong: ((LNPopupItem) -> Void)? = nil
}

#endif
