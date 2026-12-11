//
//  MusicPlayerView.swift
//  LNPopupControllerExample
//
//  Created by Léo Natan on 19/10/25.
//  Copyright © 2015-2026 Léo Natan. All rights reserved.
//

import SwiftUI
#if LNPOPUP
import LNPopupController

@available(iOS 17.0, *)
protocol PlaybackStateContainer {
	init()
	
	var playbackState: PlaybackState { get }
}

@available(iOS 17.0, *)
@Observable
class PlaybackState {
	var popupItem: LNPopupItem? = nil
	
	var isPlaying: Bool = false {
		didSet {
			if(isPlaying)
			{
				print("play")
			}
		}
	}
	
	var progress: Float = 0.0
	var isUserScrubbing: Bool = false
	var volume: Float = 0.5
	
	let duration: TimeInterval = 250
	
	var closeButtonMaxY: CGFloat = 0
	var layoutSafeAreaInsets: EdgeInsets?
	
	var onPrevSong: (() -> Void)?
	var onNextSong: (() -> Void)?
}

fileprivate struct PlayerMetrics {
	let titleFont: Font = .system(size: 20, weight: .semibold)
	let subtitleFont: Font = .system(size: 20, weight: .regular)
	let titleLineHeight: CGFloat = 24
	let titleFadeWidth: CGFloat = 24
	let starFont: Font = .system(size: 20, weight: .regular)
	let ellipsisFont: Font = .system(size: 20, weight: .bold)
	let titleAccessoryWidth: CGFloat = 30
	let titleAccessorySpacing: CGFloat = 15
	
	let timeFont: Font = .system(size: 12.5, weight: .semibold).monospacedDigit()
	let progressToTimes: CGFloat = 21
	
	let shuffleRepeatFont: Font = .system(size: 15, weight: .semibold)
	let transportButtonSize: CGFloat = 60
	
	let volumeIconFont: Font = .system(size: 16, weight: .regular)
	let volumeLeadingIconSpacing: CGFloat = 8
	let volumeTrailingIconSpacing: CGFloat = 6
	
	let bottomIconFont: Font = .system(size: 21, weight: .regular)
	let bottomButtonSize: CGFloat = 44
	
	let artCornerRadius: CGFloat = 12
	
	func skipOffset(columnWidth: CGFloat) -> CGFloat {
		min(107, columnWidth * 0.285)
	}
	
	func shuffleRepeatOffset(columnWidth: CGFloat) -> CGFloat {
		min(184, columnWidth / 2 - 16)
	}
}

fileprivate struct PlayerLayout {
	enum BottomRowStyle {
		case spread(inset: CGFloat)
		case corners
	}
	
	var art: CGRect = .zero
	var column: CGRect = .zero
	var titleRowY: CGFloat = 0
	var progressY: CGFloat = 0
	var timesY: CGFloat = 0
	var transportY: CGFloat = 0
	var volumeY: CGFloat = 0
	var bottomRow: CGRect = .zero
	var bottomRowStyle: BottomRowStyle = .spread(inset: 20)
	var cornerLeadingInset: CGFloat = 63
	var cornerTrailingInset: CGFloat = 71
	var showsInlineShuffleRepeat = false
	var skipFontSize: CGFloat = 23.6
	var playPauseFontSize: CGFloat = 40
	var skipOffset: CGFloat?
	var titleLineSpacing: CGFloat = 0
	
	init(size: CGSize, insets: EdgeInsets, metrics: PlayerMetrics, closeButtonMaxY: CGFloat) {
		guard size.width > 0, size.height > 0 else {
			return
		}
		
		let isCompactHeight = size.width > size.height && size.height < 500
		let isSideBySide = isCompactHeight || (size.width > size.height * 1.2 && size.height < 580)
		
		if isCompactHeight && size.height >= 440 {
			layoutMediumSideBySide(size: size, metrics: metrics)
			return
		}
		
		if !isSideBySide && size.width < 600 && size.height / size.width < 1.8 {
			layoutShortVertical(size: size, insets: insets, metrics: metrics)
			return
		}
		
		let minimumContentTop = closeButtonMaxY > 0 && !isSideBySide ? closeButtonMaxY + 12 : 0
		var insets = insets
		for _ in 0..<4 {
			if isSideBySide {
				layoutSideBySide(size: size, insets: insets, metrics: metrics, bottomRowInColumn: isCompactHeight)
			} else {
				layoutVertical(size: size, insets: insets, metrics: metrics, isRegularWidth: size.width >= 600)
			}
			
			let contentTop = min(art.minY, titleRowY - metrics.titleLineHeight)
			guard contentTop < minimumContentTop - 0.5 else {
				break
			}
			insets.top += minimumContentTop - contentTop
		}
	}
	
	private mutating func layoutVertical(size: CGSize, insets: EdgeInsets, metrics: PlayerMetrics, isRegularWidth: Bool) {
		let safeHeight = size.height - insets.top - insets.bottom
		
		let minimumMargin = isRegularWidth ? max(32, size.width * 0.116) : 32
		let leadingEdge = max(minimumMargin, insets.leading + 2)
		let trailingEdge = size.width - max(minimumMargin, insets.trailing + 2)
		let maxColumnWidth = max(0, trailingEdge - leadingEdge)
		let centerX = (leadingEdge + trailingEdge) / 2
		
		let gaps: [(min: CGFloat, max: CGFloat)]
		let contentTop: CGFloat
		var artSize = maxColumnWidth
		var available: CGFloat
		if isRegularWidth {
			gaps = [(40.4, 81.8), (33.7, 42.5), (metrics.titleLineHeight, metrics.titleLineHeight), (29, 40), (metrics.progressToTimes, metrics.progressToTimes), (37.6, 48.3), (58.5, 68.5), (47, 65.5), (48.5, 48.5)]
			contentTop = 0
			let minSum = gaps.reduce(0) { $0 + $1.min }
			artSize = min(artSize, size.height - minSum)
			available = size.height - artSize - minSum
		} else {
			gaps = [(44, 70), (34, 50), (metrics.titleLineHeight - 1.3, metrics.titleLineHeight - 1.3), (26.7, 46.7), (metrics.progressToTimes, metrics.progressToTimes), (38.3, 78.3), (58, 99), (51, 51), (7, 44)]
			contentTop = insets.top
			let minSum = gaps.reduce(0) { $0 + $1.min }
			if size.width > size.height {
				artSize = min(artSize, size.height * 0.48)
			}
			available = safeHeight - artSize - minSum
		}
		let stretchSum = gaps.reduce(0) { $0 + ($1.max - $1.min) }
		
		if available < 0 {
			artSize = max(0, artSize + available)
			available = 0
		}
		var stretch = available / stretchSum
		let maxStretch: CGFloat = isRegularWidth ? 1 : 1.6
		var extra: CGFloat = 0
		if stretch > maxStretch {
			extra = (stretch - maxStretch) * stretchSum
			stretch = maxStretch
		}
		
		let distances = gaps.map { $0.min + ($0.max - $0.min) * stretch }
		
		let columnWidth = min(maxColumnWidth, max(artSize, 400))
		
		let artTop = contentTop + extra / 2 + distances[0]
		art = CGRect(x: centerX - artSize / 2, y: artTop, width: artSize, height: artSize)
		column = CGRect(x: centerX - columnWidth / 2, y: artTop, width: columnWidth, height: artSize)
		
		let titleY = art.maxY + distances[1]
		let subtitleY = titleY + distances[2]
		titleLineSpacing = distances[2] - metrics.titleLineHeight
		titleRowY = titleY + metrics.titleLineHeight / 2 + titleLineSpacing / 2
		progressY = subtitleY + distances[3]
		timesY = progressY + distances[4]
		transportY = timesY + distances[5]
		volumeY = transportY + distances[6]
		let bottomRowY = volumeY + distances[7]
		
		showsInlineShuffleRepeat = columnWidth >= 380
		if isRegularWidth {
			skipFontSize = 25.6
			playPauseFontSize = 44
		}
		
		if (size.width - columnWidth) / 2 >= 150 {
			bottomRowStyle = .corners
			bottomRow = CGRect(x: 0, y: bottomRowY - metrics.bottomButtonSize / 2, width: size.width, height: metrics.bottomButtonSize)
			cornerLeadingInset = max(63, insets.leading + 22)
			cornerTrailingInset = max(71, insets.trailing + 22)
		} else {
			let isPhoneLike = size.height / size.width > 1.75
			bottomRowStyle = .spread(inset: isPhoneLike ? columnWidth * 0.197 : 20)
			bottomRow = CGRect(x: column.minX, y: bottomRowY - metrics.bottomButtonSize / 2, width: columnWidth, height: metrics.bottomButtonSize)
		}
	}
	
	private mutating func layoutShortVertical(size: CGSize, insets: EdgeInsets, metrics: PlayerMetrics) {
		let margin: CGFloat = 34.3
		let leadingEdge = max(margin, insets.leading + 2)
		let trailingEdge = size.width - max(margin, insets.trailing + 2)
		let columnWidth = max(0, trailingEdge - leadingEdge)
		let centerX = (leadingEdge + trailingEdge) / 2
		
		let gaps: [CGFloat] = [46, 33.7, metrics.titleLineHeight, 29.2, metrics.progressToTimes, 38, 58.1, 52.2, 47.5]
		let gapSum = gaps.reduce(0, +)
		let artSize = max(0, min(columnWidth, size.height - gapSum))
		let extra = max(0, size.height - gapSum - artSize)
		
		art = CGRect(x: centerX - artSize / 2, y: extra / 2 + gaps[0], width: artSize, height: artSize)
		column = CGRect(x: leadingEdge, y: art.minY, width: columnWidth, height: artSize)
		
		let titleY = art.maxY + gaps[1]
		let subtitleY = titleY + gaps[2]
		titleRowY = (titleY + subtitleY) / 2
		progressY = subtitleY + gaps[3]
		timesY = progressY + gaps[4]
		transportY = timesY + gaps[5]
		volumeY = transportY + gaps[6]
		let bottomRowY = volumeY + gaps[7]
		
		showsInlineShuffleRepeat = false
		skipFontSize = 20.6
		playPauseFontSize = 35
		
		bottomRowStyle = .spread(inset: 20)
		bottomRow = CGRect(x: column.minX, y: bottomRowY - metrics.bottomButtonSize / 2, width: columnWidth, height: metrics.bottomButtonSize)
	}
	
	private mutating func layoutMediumSideBySide(size: CGSize, metrics: PlayerMetrics) {
		let columnWidth: CGFloat = 254
		let gap: CGFloat = 44.7
		let bottomRowY = size.height - 55
		let artTop: CGFloat = 90.3
		let artSize = max(0, bottomRowY - 79.7 - artTop)
		
		column = CGRect(x: size.width - 38 - columnWidth, y: artTop, width: columnWidth, height: artSize)
		art = CGRect(x: column.minX - gap - artSize, y: artTop, width: artSize, height: artSize)
		
		let centerY = art.midY
		titleRowY = centerY - 84
		progressY = centerY - 26.7
		timesY = progressY + metrics.progressToTimes
		transportY = centerY + 37
		volumeY = centerY + 100.3
		
		showsInlineShuffleRepeat = false
		skipFontSize = 25.8
		playPauseFontSize = 38.7
		skipOffset = columnWidth / 2 - 20.3
		
		let lyricsX = art.minX + 10.4
		let queueX = column.maxX - 19.3
		bottomRowStyle = .spread(inset: metrics.bottomButtonSize / 2)
		bottomRow = CGRect(x: lyricsX - metrics.bottomButtonSize / 2, y: bottomRowY - metrics.bottomButtonSize / 2, width: queueX - lyricsX + metrics.bottomButtonSize, height: metrics.bottomButtonSize)
	}
	
	private mutating func layoutSideBySide(size: CGSize, insets: EdgeInsets, metrics: PlayerMetrics, bottomRowInColumn: Bool) {
		let leadingEdge = max(40, insets.leading)
		let trailingEdge = size.width - max(40, insets.trailing)
		let availableWidth = max(0, trailingEdge - leadingEdge)
		let gap: CGFloat = 35
		
		let artBottomToBottomRow: CGFloat = 68
		
		var artSize: CGFloat
		let artTop: CGFloat
		if bottomRowInColumn {
			artSize = max(0, min(size.height - 75, (availableWidth - gap) * 0.46))
			artTop = (size.height - artSize) / 2
		} else {
			let bottomRowY = size.height - insets.bottom - 30
			let artRegionTop = insets.top + 30
			artSize = max(0, min((availableWidth - gap) / 2, bottomRowY - artBottomToBottomRow - artRegionTop))
			artTop = bottomRowY - artBottomToBottomRow - artSize
		}
		let columnWidth = min(availableWidth - gap - artSize, max(artSize, 400))
		
		let blockWidth = artSize + gap + columnWidth
		let blockLeft = leadingEdge + (availableWidth - blockWidth) / 2
		
		art = CGRect(x: blockLeft, y: artTop, width: artSize, height: artSize)
		column = CGRect(x: art.maxX + gap, y: artTop, width: columnWidth, height: artSize)
		
		let bottomRowY: CGFloat
		if bottomRowInColumn {
			bottomRowY = art.maxY - 17
			volumeY = bottomRowY - 74
		} else {
			bottomRowY = art.maxY + artBottomToBottomRow
			volumeY = art.maxY - 24
		}
		transportY = volumeY - 60
		progressY = transportY - (bottomRowInColumn ? 61.1 : 60)
		timesY = progressY + metrics.progressToTimes
		let titleY = progressY - 65
		if bottomRowInColumn {
			titleLineSpacing = -1.3
			skipOffset = 97.7
		}
		titleRowY = titleY + metrics.titleLineHeight / 2 + titleLineSpacing / 2
		
		showsInlineShuffleRepeat = false
		
		if bottomRowInColumn {
			bottomRowStyle = .spread(inset: 18)
			bottomRow = CGRect(x: column.minX, y: bottomRowY - metrics.bottomButtonSize / 2, width: columnWidth, height: metrics.bottomButtonSize)
		} else {
			bottomRowStyle = .spread(inset: 22)
			bottomRow = CGRect(x: blockLeft, y: bottomRowY - metrics.bottomButtonSize / 2, width: blockWidth, height: metrics.bottomButtonSize)
		}
	}
}

@available(iOS 17.0, *)
struct PlayerView: View, PlaybackStateContainer {
	@State var playbackState = PlaybackState()
	
	private static let secondaryOpacity = 0.55
	private static let tertiaryOpacity = 0.35
	private static let bottomRowOpacity = 0.8
	
	func imageToUse() -> UIImage {
		playbackState.popupItem?.image ?? UIImage(named: "NotPlaying")!
	}
	
	@ViewBuilder
	fileprivate func albumArtImage(metrics: PlayerMetrics) -> some View {
		PopupTransitionImage(uiImage: imageToUse(), isEmptyPlayback: playbackState.popupItem == nil, cornerRadius: metrics.artCornerRadius)
	}
	
	@ViewBuilder
	fileprivate func titles(metrics: PlayerMetrics, layout: PlayerLayout) -> some View {
		HStack(spacing: 0) {
			VStack(alignment: .leading, spacing: layout.titleLineSpacing) {
				FadeTruncatingText(text: playbackState.popupItem?.title ?? NSLocalizedString("Not Playing", comment: ""), font: metrics.titleFont, fadeWidth: metrics.titleFadeWidth)
					.foregroundStyle(.white)
					.frame(height: metrics.titleLineHeight)
				FadeTruncatingText(text: playbackState.popupItem?.subtitle ?? "", font: metrics.subtitleFont, fadeWidth: metrics.titleFadeWidth)
					.foregroundStyle(.white.opacity(Self.secondaryOpacity))
					.frame(height: metrics.titleLineHeight)
			}
			.frame(maxWidth: .infinity, alignment: .leading)
			.padding(.trailing, 12)
			.accessibilityElement(children: .combine)
			
			HStack(spacing: metrics.titleAccessorySpacing) {
				Button {} label: {
					Image(systemName: "star")
						.font(metrics.starFont)
						.frame(width: metrics.titleAccessoryWidth, height: metrics.titleAccessoryWidth)
						.contentShape(Rectangle())
				}
				.accessibilityLabel(NSLocalizedString("Favorite", comment: ""))
				Button {} label: {
					Image(systemName: "ellipsis")
						.font(metrics.ellipsisFont)
						.frame(width: metrics.titleAccessoryWidth, height: metrics.titleAccessoryWidth)
						.contentShape(Rectangle())
				}
				.accessibilityLabel(NSLocalizedString("More", comment: ""))
			}
			.foregroundStyle(.white)
		}
	}
	
	@ViewBuilder
	func slider() -> some View {
		let slider = Slider(value: $playbackState.progress)
			.tint(.white.opacity(0.7))
			.simultaneousGesture(DragGesture(minimumDistance: 0.0).onChanged { _ in
				playbackState.isUserScrubbing = true
			} .onEnded { _ in
				playbackState.isUserScrubbing = false
			})

#if targetEnvironment(macCatalyst)
		slider
#else
		if #available(iOS 26.0, *) {
			slider.sliderThumbVisibility(.hidden)
		} else {
			slider
		}
#endif
	}
	
	func timeString(_ time: TimeInterval) -> String {
		let seconds = Int(max(0, time).rounded(.down))
		return String(format: "%d:%02d", seconds / 60, seconds % 60)
	}
	
	@ViewBuilder
	fileprivate func times(metrics: PlayerMetrics) -> some View {
		let duration = playbackState.popupItem == nil ? 0 : playbackState.duration
		let elapsed = duration * TimeInterval(playbackState.progress)
		HStack {
			Text(timeString(elapsed))
			Spacer()
			Text("\u{2212}" + timeString(duration - elapsed))
		}
		.font(metrics.timeFont)
		.foregroundStyle(.white.opacity(Self.tertiaryOpacity))
		.accessibilityHidden(true)
	}
	
	@ViewBuilder
	fileprivate func playbackControls(metrics: PlayerMetrics, layout: PlayerLayout) -> some View {
		let skipOffset = layout.skipOffset ?? metrics.skipOffset(columnWidth: layout.column.width)
		let skipFont = Font.system(size: layout.skipFontSize, weight: .bold)
		let buttonSize = metrics.transportButtonSize
		ZStack {
			if layout.showsInlineShuffleRepeat {
				let shuffleRepeatOffset = metrics.shuffleRepeatOffset(columnWidth: layout.column.width)
				Button {} label: {
					Image(systemName: "shuffle")
						.frame(width: 44, height: 44)
						.contentShape(Rectangle())
				}
				.font(metrics.shuffleRepeatFont)
				.foregroundStyle(.white.opacity(Self.secondaryOpacity))
				.offset(x: -shuffleRepeatOffset)
				.accessibilityLabel(NSLocalizedString("Shuffle", comment: ""))
				Button {} label: {
					Image(systemName: "repeat")
						.frame(width: 44, height: 44)
						.contentShape(Rectangle())
				}
				.font(metrics.shuffleRepeatFont)
				.foregroundStyle(.white.opacity(Self.secondaryOpacity))
				.offset(x: shuffleRepeatOffset)
				.accessibilityLabel(NSLocalizedString("Repeat", comment: ""))
			}
			Button {
				playbackState.onPrevSong?()
			} label: {
				Image(systemName: "backward.fill")
					.frame(width: buttonSize, height: buttonSize)
					.contentShape(Rectangle())
			}
			.font(skipFont)
			.offset(x: -skipOffset)
			.accessibilityLabel(NSLocalizedString("Previous", comment: ""))
			Button {
				playbackState.isPlaying.toggle()
			} label: {
				Image(systemName: playbackState.isPlaying ? "pause.fill" : "play.fill")
					.contentTransition(.symbolEffect(.replace))
					.frame(width: buttonSize, height: buttonSize)
					.contentShape(Rectangle())
			}
			.font(.system(size: layout.playPauseFontSize, weight: .bold))
			.accessibilityLabel(playbackState.isPlaying ? NSLocalizedString("Pause", comment: "") : NSLocalizedString("Play", comment: ""))
			Button {
				playbackState.onNextSong?()
			} label: {
				Image(systemName: "forward.fill")
					.frame(width: buttonSize, height: buttonSize)
					.contentShape(Rectangle())
			}
			.font(skipFont)
			.offset(x: skipOffset)
			.accessibilityLabel(NSLocalizedString("Next", comment: ""))
		}
		.foregroundStyle(.white)
	}
	
	@ViewBuilder
	fileprivate func volumeControls(metrics: PlayerMetrics) -> some View {
		let slider = Slider(value: $playbackState.volume)
			.tint(.white.opacity(0.7))
		HStack(spacing: 0) {
			Image(systemName: "speaker.fill")
				.padding(.trailing, metrics.volumeLeadingIconSpacing)
			Group {
#if targetEnvironment(macCatalyst)
				slider
#else
				if #available(iOS 26.0, *) {
					slider.sliderThumbVisibility(.hidden)
				} else {
					slider
				}
#endif
			}
			.accessibilityLabel(NSLocalizedString("Volume", comment: ""))
			Image(systemName: "speaker.wave.3.fill")
				.padding(.leading, metrics.volumeTrailingIconSpacing)
		}
		.font(metrics.volumeIconFont)
		.foregroundStyle(.white.opacity(Self.secondaryOpacity))
	}
	
	@ViewBuilder
	fileprivate func bottomButton(_ systemName: String, accessibilityLabel: String, opacity: Double, metrics: PlayerMetrics) -> some View {
		Button {} label: {
			Image(systemName: systemName)
				.font(metrics.bottomIconFont)
				.frame(width: metrics.bottomButtonSize, height: metrics.bottomButtonSize)
				.contentShape(Rectangle())
		}
		.foregroundStyle(.white.opacity(opacity))
		.accessibilityLabel(accessibilityLabel)
	}
	
	@ViewBuilder
	fileprivate func bottomControls(metrics: PlayerMetrics, layout: PlayerLayout) -> some View {
		let lyrics = bottomButton("quote.bubble", accessibilityLabel: NSLocalizedString("Lyrics", comment: ""), opacity: Self.tertiaryOpacity, metrics: metrics)
		let airPlay = bottomButton("airplay.audio", accessibilityLabel: NSLocalizedString("AirPlay", comment: ""), opacity: Self.bottomRowOpacity, metrics: metrics)
		let queue = bottomButton("list.bullet", accessibilityLabel: NSLocalizedString("Playing Next", comment: ""), opacity: Self.bottomRowOpacity, metrics: metrics)
		let halfButton = metrics.bottomButtonSize / 2
		
		switch layout.bottomRowStyle {
		case .corners:
			ZStack(alignment: .leading) {
				Color.clear
				airPlay
					.offset(x: layout.cornerLeadingInset - halfButton)
				HStack(spacing: 54 - metrics.bottomButtonSize) {
					lyrics
					queue
				}
				.frame(maxWidth: .infinity, alignment: .trailing)
				.padding(.trailing, layout.cornerTrailingInset - halfButton)
			}
		case .spread(let inset):
			HStack(spacing: 0) {
				lyrics
				Spacer(minLength: 0)
				airPlay
				Spacer(minLength: 0)
				queue
			}
			.padding(.horizontal, inset - halfButton)
		}
	}
	
	var body: some View {
		GeometryReader { geometry in
			let metrics = PlayerMetrics()
			let insets = geometry.safeAreaInsets
			let fullSize = CGSize(width: geometry.size.width + insets.leading + insets.trailing, height: geometry.size.height + insets.top + insets.bottom)
			let layout = PlayerLayout(size: fullSize, insets: playbackState.layoutSafeAreaInsets ?? insets, metrics: metrics, closeButtonMaxY: playbackState.closeButtonMaxY)
			let column = layout.column
			
			ZStack(alignment: .topLeading) {
				albumArtImage(metrics: metrics)
					.frame(width: layout.art.width, height: layout.art.height)
					.position(x: layout.art.midX, y: layout.art.midY)
				
				Group {
					titles(metrics: metrics, layout: layout)
						.frame(width: column.width, height: metrics.titleLineHeight * 2 + layout.titleLineSpacing)
						.position(x: column.midX, y: layout.titleRowY)
					
					slider()
						.frame(width: column.width)
						.position(x: column.midX, y: layout.progressY)
					
					times(metrics: metrics)
						.frame(width: column.width)
						.position(x: column.midX, y: layout.timesY)
					
					playbackControls(metrics: metrics, layout: layout)
						.frame(width: column.width, height: metrics.transportButtonSize)
						.position(x: column.midX, y: layout.transportY)
					
					volumeControls(metrics: metrics)
						.frame(width: column.width)
						.position(x: column.midX, y: layout.volumeY)
					
					bottomControls(metrics: metrics, layout: layout)
						.frame(width: layout.bottomRow.width, height: layout.bottomRow.height)
						.position(x: layout.bottomRow.midX, y: layout.bottomRow.midY)
				}
				.buttonStyle(.plain)
				.disabled(playbackState.popupItem == nil)
			}
			.frame(width: geometry.size.width, height: geometry.size.height)
			.offset(x: -insets.leading, y: -insets.top)
		}
		.background {
			ZStack {
				ZStack {
					Image(uiImage: imageToUse())
						.resizable()
					Color(uiColor: .systemBackground)
						.opacity(0.4)
				}.compositingGroup().blur(radius: 90, opaque: true)
				LinearGradient(colors: [.black.opacity(0.0), .black.opacity(0.35)], startPoint: .top, endPoint: .bottom)
				BackgroundView()
			}.edgesIgnoringSafeArea(.all)
		}
	}
}

fileprivate struct FadeTruncatingText: View {
	let text: String
	let font: Font
	let fadeWidth: CGFloat
	
	@State private var textWidth: CGFloat = 0
	@State private var containerWidth: CGFloat = 0
	
	var body: some View {
		let overflows = textWidth > containerWidth + 0.5
		Color.clear
			.overlay(alignment: .leading) {
				Text(text)
					.font(font)
					.lineLimit(1)
					.fixedSize()
					.onGeometryChange(for: CGFloat.self) { proxy in
						proxy.size.width
					} action: { newValue in
						textWidth = newValue
					}
			}
			.onGeometryChange(for: CGFloat.self) { proxy in
				proxy.size.width
			} action: { newValue in
				containerWidth = newValue
			}
			.mask {
				HStack(spacing: 0) {
					Color.black
					if overflows {
						LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
							.frame(width: fadeWidth)
					}
				}
			}
			.accessibilityElement()
			.accessibilityLabel(text)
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
	let cornerRadius: CGFloat
	
	func makeUIView(context: Context) -> LNPopupImageView {
		let rv = LNPopupImageView()
		rv.translatesAutoresizingMaskIntoConstraints = false
		rv.image = uiImage
		rv.cornerRadius = cornerRadius
		
		let shadow = NSShadow()
		shadow.shadowOffset = .zero
		shadow.shadowColor = isEmptyPlayback ? UIColor.clear : UIColor.black.withAlphaComponent(0.3333)
		shadow.shadowBlurRadius = 16.0
		rv.shadow = shadow
		
		return rv
	}
	
	func updateUIView(_ uiView: LNPopupImageView, context: Context) {
		uiView.image = uiImage
		uiView.cornerRadius = cornerRadius
		uiView.shadow.shadowColor = isEmptyPlayback ? UIColor.clear : UIColor.black.withAlphaComponent(0.3333)
	}
}

#endif
