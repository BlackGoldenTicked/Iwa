import SwiftUI

struct RootView: View {
    @State var model: FolderNavigatorModel
    @Environment(\.floatingPanel) private var panel

    private let bubbleSize: CGFloat = 28
    private var expandedSize: CGSize {
        let screenFrame = panel?.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1120, height: 700)
        return CGSize(
            width: min(max(screenFrame.width * 0.72, 760), screenFrame.width - 80),
            height: min(max(screenFrame.height * 0.72, 520), screenFrame.height - 80)
        )
    }

    var body: some View {
        ZStack(alignment: .leading) {
            if model.isExpanded {
                ExpandedNavigator(model: model)
                    .frame(width: expandedSize.width, height: expandedSize.height)
                    .padding(.leading, 34)
                    .transition(.move(edge: .leading).combined(with: .opacity))
            }

            BubbleButton(
                isExpanded: model.isExpanded,
                expandTitle: model.text(.expand),
                collapseTitle: model.text(.collapse),
                quitTitle: model.text(.quit)
            ) {
                withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                    model.toggleExpanded()
                }
            }
            .frame(width: bubbleSize, height: bubbleSize)
        }
        .preferredColorScheme(model.appearance.colorScheme)
        .frame(
            width: model.isExpanded ? expandedSize.width + 34 : bubbleSize,
            height: model.isExpanded ? expandedSize.height : bubbleSize,
            alignment: .leading
        )
        .background(WindowDragArea())
        .sheet(isPresented: $model.showingSettings) {
            SettingsView(model: model)
                .frame(width: 620, height: 480)
                .preferredColorScheme(model.appearance.colorScheme)
        }
        .onAppear {
            resizeWindow(animated: false)
        }
        .onChange(of: model.isExpanded) { _, _ in
            resizeWindow()
        }
    }

    private func resizeWindow(animated: Bool = true) {
        guard let panel else { return }
        let newSize = model.isExpanded
            ? CGSize(width: expandedSize.width + 34, height: expandedSize.height)
            : CGSize(width: bubbleSize, height: bubbleSize)

        var frame = panel.frame
        let centerY = frame.midY
        frame.size = newSize
        frame.origin.y = centerY - newSize.height / 2
        if animated {
            panel.animator().setFrame(frame, display: true)
        } else {
            panel.setFrame(frame, display: true)
        }
    }
}

struct BubbleButton: View {
    let isExpanded: Bool
    let expandTitle: String
    let collapseTitle: String
    let quitTitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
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

                Image(systemName: "folder.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.92))
                    .shadow(radius: 1)
            }
        }
        .buttonStyle(.plain)
        .help(isExpanded ? collapseTitle : expandTitle)
        .contextMenu {
            Button(quitTitle) {
                NSApp.terminate(nil)
            }
        }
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
