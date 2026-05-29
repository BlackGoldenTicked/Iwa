import AVFoundation
import SwiftUI

struct RootView: View {
    @State var model: FolderNavigatorModel
    @Environment(\.floatingPanel) private var panel

    private var bubbleSize: CGFloat {
        CGFloat(model.bubbleSize)
    }

    private var expandedLeadingOffset: CGFloat {
        bubbleSize + 6
    }

    private var expandedSize: CGSize {
        let screenFrame = panel?.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1120, height: 700)
        return ExpandedLayout.size(
            for: model.displayedGroups,
            in: CGSize(width: screenFrame.width, height: screenFrame.height)
        )
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            if model.isExpanded {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture {
                        model.isExpanded = false
                    }

                ExpandedNavigator(model: model)
                    .frame(width: expandedSize.width, height: expandedSize.height)
                    .padding(.leading, expandedLeadingOffset)
            }

            BubbleButton(
                isExpanded: model.isExpanded,
                expandTitle: model.text(.expand),
                collapseTitle: model.text(.collapse),
                quitTitle: model.text(.quit),
                imagePath: model.bubbleImagePath
            ) {
                toggleExpanded()
            }
            .frame(width: bubbleSize, height: bubbleSize)
        }
        .preferredColorScheme(model.appearance.colorScheme)
        .frame(
            width: model.isExpanded ? expandedSize.width + expandedLeadingOffset : bubbleSize,
            height: model.isExpanded ? expandedSize.height : bubbleSize,
            alignment: .topLeading
        )
        .background(WindowDragArea())
        .background(
            EscapeKeyHandler(isActive: model.isExpanded && !model.showingSettings) {
                model.isExpanded = false
            }
        )
        .sheet(isPresented: $model.showingSettings) {
            SettingsView(model: model)
                .frame(width: 760, height: 520)
                .preferredColorScheme(model.appearance.colorScheme)
        }
        .onAppear {
            resizeWindow(animated: false)
        }
        .onChange(of: model.isExpanded) { _, _ in
            resizeWindow(animated: false)
        }
        .onChange(of: model.bubbleSize) { _, _ in
            resizeWindow(animated: false)
        }
        .onChange(of: model.displayedItemCount) { _, _ in
            if model.isExpanded {
                resizeWindow(animated: true)
            }
        }
        .onChange(of: model.selectedRootID) { _, _ in
            if model.isExpanded {
                resizeWindow(animated: true)
            }
        }
    }

    private func resizeWindow(animated: Bool = true) {
        resizeWindow(expanded: model.isExpanded, animated: animated)
    }

    private func resizeWindow(expanded: Bool, animated: Bool = true) {
        guard let panel else { return }
        let newSize = expanded
            ? CGSize(width: expandedSize.width + expandedLeadingOffset, height: expandedSize.height)
            : CGSize(width: bubbleSize, height: bubbleSize)

        var frame = panel.frame
        let topY = frame.maxY
        frame.size = newSize
        frame.origin.y = topY - newSize.height
        panel.setFrame(frame, display: true, animate: animated)
        panel.contentView?.needsDisplay = true
        panel.contentView?.displayIfNeeded()
    }

    private func toggleExpanded() {
        let expanding = !model.isExpanded
        if expanding {
            resizeWindow(expanded: true, animated: false)
        }
        model.toggleExpanded()
        if !expanding {
            resizeWindow(expanded: false, animated: false)
        }
    }
}

struct BubbleButton: View {
    let isExpanded: Bool
    let expandTitle: String
    let collapseTitle: String
    let quitTitle: String
    let imagePath: String
    let action: () -> Void

    var body: some View {
        ZStack {
            bubbleSurface
                .allowsHitTesting(false)

            FlowingRing()
                .allowsHitTesting(false)

            Circle()
                .fill(Color.white.opacity(0.001))
                .contentShape(Circle())
                .onTapGesture(perform: action)
        }
        .help(isExpanded ? collapseTitle : expandTitle)
        .contextMenu {
            Button(quitTitle) {
                NSApp.terminate(nil)
            }
        }
    }

    @ViewBuilder
    private var bubbleSurface: some View {
        if let url = mediaURL, isVideo(url) {
            LoopingBubbleVideoView(url: url)
                .clipShape(Circle())
                .contentShape(Circle())
                .allowsHitTesting(false)
        } else if let image = NSImage(contentsOfFile: imagePath) {
            ballImage(image)
        } else if let logo = Self.defaultLogoImage {
            ballImage(logo, fillScale: 1.34)
        } else {
            gradientBall
        }
    }

    private func ballImage(_ image: NSImage, fillScale: CGFloat = 1.0) -> some View {
        Image(nsImage: image)
            .resizable()
            .scaledToFill()
            .scaleEffect(fillScale)
            .clipShape(Circle())
            .contentShape(Circle())
            .shadow(color: .black.opacity(0.22), radius: 6, y: 2)
    }

    private var gradientBall: some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [
                        Color.white.opacity(0.95),
                        Color(red: 0.94, green: 0.72, blue: 0.53).opacity(0.68),
                        Color(red: 0.32, green: 0.63, blue: 0.92).opacity(0.72)
                    ],
                    center: .topLeading,
                    startRadius: 2,
                    endRadius: 20
                )
            )
            .overlay(
                Circle()
                    .stroke(Color.white.opacity(0.82), lineWidth: 1.4)
            )
            .shadow(color: .white.opacity(0.95), radius: 4)
            .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
    }

    private static let defaultLogoImage: NSImage? = {
        guard let path = Bundle.main.path(forResource: "logo", ofType: "png") else {
            return nil
        }
        return NSImage(contentsOfFile: path)
    }()

    private var mediaURL: URL? {
        guard !imagePath.isEmpty else { return nil }
        return URL(fileURLWithPath: imagePath)
    }

    private func isVideo(_ url: URL) -> Bool {
        ["mov", "mp4", "m4v", "avi", "mpg", "mpeg"].contains(url.pathExtension.lowercased())
    }
}

private struct FlowingRing: View {
    @State private var rotation = 0.0

    private let colors: [Color] = [
        Color(red: 0.20, green: 0.85, blue: 1.00),
        Color(red: 0.36, green: 0.52, blue: 1.00),
        Color(red: 0.66, green: 0.40, blue: 1.00),
        Color(red: 1.00, green: 0.42, blue: 0.78),
        Color(red: 0.20, green: 0.85, blue: 1.00)
    ]

    var body: some View {
        GeometryReader { geo in
            let lineWidth = max(2, geo.size.width * 0.07)
            let gradient = AngularGradient(
                gradient: Gradient(colors: colors),
                center: .center
            )

            Circle()
                .strokeBorder(gradient, lineWidth: lineWidth)
                .rotationEffect(.degrees(rotation))
                .shadow(color: Color(red: 0.36, green: 0.66, blue: 1.0).opacity(0.7), radius: lineWidth * 0.9)
        }
        .onAppear {
            withAnimation(.linear(duration: 3.2).repeatForever(autoreverses: false)) {
                rotation = 360
            }
        }
    }
}

private struct LoopingBubbleVideoView: NSViewRepresentable {
    let url: URL

    func makeNSView(context: Context) -> PlayerHostView {
        let view = PlayerHostView()
        context.coordinator.configure(view: view, url: url)
        return view
    }

    func updateNSView(_ nsView: PlayerHostView, context: Context) {
        context.coordinator.configure(view: nsView, url: url)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    @MainActor
    final class Coordinator {
        private var currentURL: URL?
        private var player: AVQueuePlayer?
        private var looper: AVPlayerLooper?

        func configure(view: PlayerHostView, url: URL) {
            guard currentURL != url else { return }
            currentURL = url

            let item = AVPlayerItem(url: url)
            let player = AVQueuePlayer()
            player.isMuted = true
            player.actionAtItemEnd = .none
            looper = AVPlayerLooper(player: player, templateItem: item)
            self.player = player

            view.playerLayer.player = player
            player.play()
        }
    }
}

private final class PlayerHostView: NSView {
    let playerLayer = AVPlayerLayer()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        playerLayer.videoGravity = .resizeAspectFill
        playerLayer.backgroundColor = NSColor.clear.cgColor
        layer?.addSublayer(playerLayer)
    }

    required init?(coder: NSCoder) {
        nil
    }

    override func layout() {
        super.layout()
        playerLayer.frame = bounds
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }
}

private struct WindowDragArea: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.postsFrameChangedNotifications = true
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

private struct EscapeKeyHandler: NSViewRepresentable {
    let isActive: Bool
    let action: () -> Void

    func makeNSView(context: Context) -> NSView {
        context.coordinator.install(action: action)
        return NSView(frame: .zero)
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        context.coordinator.isActive = isActive
        context.coordinator.action = action
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(isActive: isActive)
    }

    final class Coordinator {
        var isActive: Bool
        var action: () -> Void = {}
        private var monitor: Any?

        init(isActive: Bool) {
            self.isActive = isActive
        }

        func install(action: @escaping () -> Void) {
            self.action = action
            guard monitor == nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self else { return event }
                guard self.isActive, event.keyCode == 53 else { return event }
                self.action()
                return nil
            }
        }

        deinit {
            if let monitor {
                NSEvent.removeMonitor(monitor)
            }
        }
    }
}
