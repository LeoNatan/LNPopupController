//
//  MusicPlayerView.swift
//  LNPopupControllerExample
//
//  Created by Léo Natan on 19/10/25.
//  Copyright © 2015-2026 Léo Natan. All rights reserved.
//

import SwiftUI
import AVKit
import CoreImage
#if LNPOPUP
import SwiftUIIntrospect
import LNPopupController

@available(iOS 26.0, *)
fileprivate enum MacMetrics {
	static let maximumArtSize: CGFloat = 464
	static let columnWidthFraction: CGFloat = 0.367
	static let pausedArtScale: CGFloat = 0.729
	static let minimumVerticalMargin: CGFloat = 60
	static let controlsHeight: CGFloat = 152
	
	static let artToTitleBlock: CGFloat = 18.5
	static let titleLineHeight: CGFloat = 19
	static let subtitleLineHeight: CGFloat = 18
	static let titleBlockToProgress: CGFloat = 16
	static let progressHeight: CGFloat = 16
	static let progressToTimes: CGFloat = 2
	static let timesHeight: CGFloat = 12
	static let timesToTransport: CGFloat = 20
	static let transportHeight: CGFloat = 30
	
	static let titleAccessorySize: CGFloat = 26
	static let titleAccessorySpacing: CGFloat = 8
	
	static let skipOffset: CGFloat = 86
	static let shuffleRepeatInset: CGFloat = 14.5
	
	static let chromeInset: CGFloat = 8
	static let chromeHeight: CGFloat = 35
}

@available(iOS 26.0, *)
struct PlayerViewMac: View, PlaybackStateContainer {
	@State var playbackState = PlaybackState()
	
	func imageToUse() -> UIImage {
		playbackState.popupItem?.image ?? UIImage(named: "AppIconPopupBarLarge")!
	}
	
	@ViewBuilder
	func albumArtImage(size: CGFloat) -> some View {
		let isPaused = playbackState.popupItem != nil && !playbackState.isPlaying
		let artSize = isPaused ? size * MacMetrics.pausedArtScale : size
		PopupTransitionImage(uiImage: imageToUse(), isEmptyPlayback: playbackState.popupItem == nil)
			.frame(width: artSize, height: artSize)
			.animation(.spring(duration: 0.5, bounce: 0.25), value: isPaused)
			.frame(width: size, height: size)
	}
	
	@ViewBuilder
	func titleAccessoryButton(_ systemName: String, font: Font, accessibilityLabel: String) -> some View {
		Button {} label: {
			Image(systemName: systemName)
				.font(font)
				.frame(width: MacMetrics.titleAccessorySize, height: MacMetrics.titleAccessorySize)
				.contentShape(Circle())
		}
		.glassEffect(.regular.interactive(), in: Circle())
		.accessibilityLabel(accessibilityLabel)
	}
	
	@ViewBuilder
	func titles() -> some View {
		HStack(spacing: MacMetrics.titleAccessorySpacing) {
			VStack(alignment: .leading, spacing: 0) {
				Text(playbackState.popupItem?.title ?? NSLocalizedString("Not Playing", comment: ""))
					.font(.system(size: 17, weight: .medium))
					.foregroundStyle(.primary)
					.frame(height: MacMetrics.titleLineHeight)
				Text(playbackState.popupItem?.subtitle ?? "—")
					.font(.system(size: 15, weight: .regular))
					.foregroundStyle(.secondary)
					.frame(height: MacMetrics.subtitleLineHeight)
			}
			.lineLimit(1)
			.frame(minWidth: 0,
				   maxWidth: .infinity,
				   alignment: .leading)
			HStack(spacing: MacMetrics.titleAccessorySpacing) {
				titleAccessoryButton("star", font: .system(size: 13, weight: .medium), accessibilityLabel: NSLocalizedString("Favorite", comment: ""))
				titleAccessoryButton("ellipsis", font: .system(size: 15, weight: .bold), accessibilityLabel: NSLocalizedString("More", comment: ""))
			}
			.padding(.bottom, 2)
		}
	}
	
	@ViewBuilder
	func slider() -> some View {
		Slider(value: $playbackState.progress)
			.introspect(.slider, on: .iOS(.v26, .v27), customize: { slider in
				slider.preferredBehavioralStyle = .pad
				slider.sliderStyle = .thumbless
			})
			.simultaneousGesture(DragGesture(minimumDistance: 0.0).onChanged { _ in
				playbackState.isUserScrubbing = true
			} .onEnded { _ in
				playbackState.isUserScrubbing = false
			})
	}
	
	func timeString(_ time: TimeInterval) -> String {
		let seconds = Int(max(0, time).rounded(.down))
		return String(format: "%d:%02d", seconds / 60, seconds % 60)
	}
	
	@ViewBuilder
	func times() -> some View {
		let duration = playbackState.popupItem == nil ? 0 : playbackState.duration
		let elapsed = duration * TimeInterval(playbackState.progress)
		HStack {
			Text(timeString(elapsed))
			Spacer()
			Text("\u{2212}" + timeString(duration - elapsed))
		}
		.font(.system(size: 10, weight: .medium).monospacedDigit())
		.foregroundStyle(.tertiary)
		.accessibilityHidden(true)
	}
	
	@ViewBuilder
	func playbackControls(columnWidth: CGFloat) -> some View {
		let skipOffset = MacMetrics.skipOffset * min(1, columnWidth / MacMetrics.maximumArtSize)
		ZStack {
			HStack {
				Button {} label: {
					Image(systemName: "shuffle")
						.frame(width: 29, height: 29)
						.contentShape(Rectangle())
				}
				.accessibilityLabel(NSLocalizedString("Shuffle", comment: ""))
				Spacer()
				Button {} label: {
					Image(systemName: "repeat")
						.frame(width: 29, height: 29)
						.contentShape(Rectangle())
				}
				.accessibilityLabel(NSLocalizedString("Repeat", comment: ""))
			}
			.font(.system(size: 17, weight: .medium))
			.foregroundStyle(.secondary)
			
			Button {
				playbackState.onPrevSong?()
			} label: {
				Image(systemName: "backward.fill")
					.font(.system(size: 23.5))
			}
			.offset(x: -skipOffset)
			.accessibilityLabel(NSLocalizedString("Previous", comment: ""))
			Button {
				playbackState.isPlaying.toggle()
			} label: {
				Image(systemName: playbackState.isPlaying ? "pause.fill" : "play.fill")
					.contentTransition(.symbolEffect(.replace, options: .speed(2)))
					.font(.system(size: 26))
					.frame(width: 40, height: MacMetrics.transportHeight)
			}
			.accessibilityLabel(playbackState.isPlaying ? NSLocalizedString("Pause", comment: "") : NSLocalizedString("Play", comment: ""))
			Button {
				playbackState.onNextSong?()
			} label: {
				Image(systemName: "forward.fill")
					.font(.system(size: 23.5))
			}
			.offset(x: skipOffset)
			.accessibilityLabel(NSLocalizedString("Next", comment: ""))
		}
		.frame(height: MacMetrics.transportHeight)
	}
	
	@ViewBuilder
	func volumeControls(with geometry: GeometryProxy) -> some View {
		HStack {
			Image(systemName: "speaker.fill")
			Slider(value: $playbackState.volume)
			Image(systemName: "speaker.wave.2.fill")
		}
		.font(.footnote)
		.foregroundColor(.secondary)
	}
	
	@ViewBuilder
	func backgroundView() -> some View {
		ZStack {
			ZStack {
				Image(uiImage: BlurredBackgroundCache.blurredImage(for: imageToUse()))
					.resizable()
					.interpolation(.high)
				Color(uiColor: .systemBackground)
					.opacity(0.2)
			}
			BackgroundView()
		}.edgesIgnoringSafeArea(.all)
	}
	
	@ViewBuilder
	func playerContent() -> some View {
		GeometryReader { geometry in
			let artSize = max(0, min(MacMetrics.maximumArtSize,
									 geometry.size.width * MacMetrics.columnWidthFraction,
									 geometry.size.height - MacMetrics.controlsHeight - 2 * MacMetrics.minimumVerticalMargin))
			VStack(spacing: 0) {
				albumArtImage(size: artSize)
				titles()
					.padding(.top, MacMetrics.artToTitleBlock)
				slider()
					.frame(height: MacMetrics.progressHeight)
					.padding(.top, MacMetrics.titleBlockToProgress)
				times()
					.frame(height: MacMetrics.timesHeight)
					.padding(.top, MacMetrics.progressToTimes)
				playbackControls(columnWidth: artSize)
					.padding(.top, MacMetrics.timesToTransport)
			}
			.buttonStyle(.plain)
			.frame(width: artSize)
			.frame(width: geometry.size.width, height: geometry.size.height)
			.disabled(playbackState.popupItem == nil)
		}
		.ignoresSafeArea()
	}
	
	func volumeImageName() -> String {
		switch playbackState.volume {
		case 0.0:
			"speaker.slash.fill"
		case 0.0..<0.3333:
			"speaker.wave.1.fill"
		case 0.3333..<0.66667:
			"speaker.wave.2.fill"
		case 0.66667...1.0:
			"speaker.wave.3.fill"
		default: fatalError()
		}
	}
	
	@ViewBuilder
	func chromeWrapper() -> some View {
		VStack(spacing: 0) {
			HStack(spacing: 0) {
				Spacer()
				HStack(spacing: 0) {
					AirPlayView()
						.frame(width: 21, height: 21)
						.padding(.leading, 9)
					Divider()
						.frame(height: 20)
						.padding(.leading, 7)
					Slider(value: $playbackState.volume)
						.frame(width: 113)
						.padding(.leading, 14)
						.accessibilityLabel(NSLocalizedString("Volume", comment: ""))
					ZStack {
						Image(systemName: volumeImageName())
						Image(systemName: "speaker.wave.3.fill").opacity(0.0)
					}
					.font(.system(size: 15, weight: .medium))
					.frame(width: 20)
					.padding(.leading, 14)
					.padding(.trailing, 18)
				}
				.frame(height: MacMetrics.chromeHeight)
				.glassEffect()
			}
			.padding(.top, MacMetrics.chromeInset)
			.padding(.trailing, MacMetrics.chromeInset)
			Spacer()
			HStack(spacing: 0) {
				Spacer()
				HStack(spacing: 16) {
					Button {} label: {
						Image(systemName: "quote.bubble")
							.frame(width: 20)
					}
					.accessibilityLabel(NSLocalizedString("Lyrics", comment: ""))
					Button {} label: {
						Image(systemName: "list.bullet")
							.frame(width: 20)
					}
					.accessibilityLabel(NSLocalizedString("Playing Next", comment: ""))
				}
				.buttonStyle(.plain)
				.font(.system(size: 15, weight: .medium))
				.padding(.leading, 7)
				.padding(.trailing, 8)
				.frame(height: MacMetrics.chromeHeight)
				.glassEffect()
			}
			.padding(.bottom, 11)
			.padding(.trailing, MacMetrics.chromeInset)
		}
		.ignoresSafeArea()
	}
	
	var body: some View {
		ZStack(alignment: .center) {
			backgroundView()
			playerContent()
			chromeWrapper()
		}
	}
}

fileprivate enum BlurredBackgroundCache {
	private static let cache = NSCache<UIImage, UIImage>()
	private static let context = CIContext()
	
	static func blurredImage(for image: UIImage) -> UIImage {
		if let cached = cache.object(forKey: image) {
			return cached
		}
		
		let side: CGFloat = 64
		let format = UIGraphicsImageRendererFormat()
		format.scale = 1
		let small = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { _ in
			image.draw(in: CGRect(x: 0, y: 0, width: side, height: side))
		}
		
		guard let input = CIImage(image: small) else {
			return small
		}
		let blurred = input.clampedToExtent().applyingGaussianBlur(sigma: 8).cropped(to: input.extent)
		guard let cgImage = context.createCGImage(blurred, from: input.extent) else {
			return small
		}
		
		let rv = UIImage(cgImage: cgImage)
		cache.setObject(rv, forKey: image)
		return rv
	}
}

fileprivate struct BackgroundView: UIViewRepresentable {
	func makeUIView(context: Context) -> UIView {
		let rv = UIView()
		rv.tag = 666
		return rv
	}
	func updateUIView(_ uiView: UIView, context: Context) {
	}
}

fileprivate struct PopupTransitionImage: UIViewRepresentable {
	let uiImage: UIImage
	let isEmptyPlayback: Bool
	
	func makeUIView(context: Context) -> LNPopupImageView {
		let rv = LNPopupImageView()
		rv.translatesAutoresizingMaskIntoConstraints = false
		rv.image = uiImage
		rv.cornerRadius = 10.0
		rv.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
		rv.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
		
		let shadow = NSShadow()
		shadow.shadowOffset = .zero
		shadow.shadowColor = isEmptyPlayback ? UIColor.clear : UIColor.black.withAlphaComponent(0.3333)
		shadow.shadowBlurRadius = 20.0
		rv.shadow = shadow
		
		return rv
	}
	
	func updateUIView(_ uiView: LNPopupImageView, context: Context) {
		uiView.image = uiImage
		uiView.shadow.shadowColor = isEmptyPlayback ? UIColor.clear : UIColor.black.withAlphaComponent(0.3333)
	}
}

fileprivate struct AirPlayView: UIViewRepresentable {
	
	func makeUIView(context: Context) -> UIView {
		
		let routePickerView = AVRoutePickerView()
		routePickerView.backgroundColor = .clear
		routePickerView.activeTintColor = .label
		routePickerView.tintColor = .tintColor
		
		return routePickerView
	}
	
	func updateUIView(_ uiView: UIView, context: Context) {
	}
}

#endif
