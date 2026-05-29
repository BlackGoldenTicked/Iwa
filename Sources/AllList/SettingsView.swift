import AppKit
import SwiftUI

private enum SettingsTab: CaseIterable, Identifiable {
    case general
    case folders
    case hidden

    var id: Self { self }

    @MainActor
    func title(model: FolderNavigatorModel) -> String {
        switch self {
        case .general: model.text(.preferences)
        case .folders: model.text(.folderSettings)
        case .hidden: model.text(.hiddenFolders)
        }
    }

    var icon: String {
        switch self {
        case .general: "gearshape"
        case .folders: "folder"
        case .hidden: "eye.slash"
        }
    }
}

struct SettingsView: View {
    @Bindable var model: FolderNavigatorModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab: SettingsTab = .general

    private let bubbleSizeOptions = [16.0, 24.0, 32.0, 48.0, 96.0]

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            HStack(spacing: 0) {
                sidebar
                Divider()
                detail
            }
            Divider()
            footer
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var header: some View {
        HStack {
            Text(model.text(.settings))
                .font(model.font(5, weight: .bold))
            Spacer()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
            }
            .buttonStyle(.plain)
            .frame(width: 32, height: 32)
            .contentShape(Rectangle())
            .help(model.text(.close))
        }
        .padding(.horizontal, 22)
        .frame(height: 62)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(SettingsTab.allCases) { tab in
                SettingsSidebarButton(
                    title: tab.title(model: model),
                    icon: tab.icon,
                    isSelected: selectedTab == tab,
                    model: model
                ) {
                    selectedTab = tab
                }
            }
            Spacer()
        }
        .padding(12)
        .frame(width: 168)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.65))
    }

    private var detail: some View {
        VStack(spacing: 0) {
            switch selectedTab {
            case .general:
                generalSettings
            case .folders:
                folderSettings
            case .hidden:
                hiddenFolderSettings
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private let controlWidth: CGFloat = 232

    private var generalSettings: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                settingsCard(themeSectionTitle) {
                    SettingsRow(title: model.text(.language), model: model) {
                        SettingsSegmentedControl(
                            items: AppLanguage.allCases,
                            selection: $model.language,
                            title: { $0.title },
                            model: model,
                            width: controlWidth
                        )
                    }
                    rowDivider
                    SettingsRow(title: model.text(.appearance), model: model) {
                        SettingsSegmentedControl(
                            items: AppAppearance.allCases,
                            selection: $model.appearance,
                            title: { $0.title(language: model.language) },
                            model: model,
                            width: controlWidth
                        )
                    }
                    rowDivider
                    SettingsRow(title: model.text(.folderColor), model: model) {
                        folderColorPicker
                    }
                }

                settingsCard(typographySectionTitle) {
                    SettingsRow(title: model.text(.font), model: model) {
                        fontPicker
                    }
                    rowDivider
                    fontPreviewRow
                    rowDivider
                    SettingsSliderRow(
                        title: model.text(.fontSize),
                        value: $model.fontSize,
                        range: 12...16,
                        step: 1,
                        valueText: "\(Int(model.fontSize))px",
                        model: model,
                        width: controlWidth
                    )
                }

                settingsCard(bubbleSectionTitle) {
                    SettingsRow(title: model.text(.bubbleImage), model: model) {
                        bubbleImageButtons
                    }
                    rowDivider
                    SettingsSliderRow(
                        title: model.text(.bubbleSize),
                        value: bubbleSizeIndexBinding,
                        range: 0...Double(bubbleSizeOptions.count - 1),
                        step: 1,
                        valueText: "\(Int(model.bubbleSize))px",
                        model: model,
                        width: controlWidth
                    )
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var themeSectionTitle: String {
        model.language == .english ? "Theme & Language" : "主题与语言"
    }

    private var typographySectionTitle: String {
        model.language == .english ? "Typography" : "排版"
    }

    private var bubbleSectionTitle: String {
        model.language == .english ? "Bubble" : "悬浮球"
    }

    @ViewBuilder
    private func settingsCard<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title)
                .font(model.font(-2, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.leading, 6)
            VStack(spacing: 0) {
                content()
            }
            .background(Color(nsColor: .controlBackgroundColor).opacity(0.45))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 1)
            )
        }
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.07))
            .frame(height: 1)
            .padding(.leading, 18)
    }

    private var fontPicker: some View {
        Picker(model.text(.font), selection: $model.fontName) {
            ForEach(model.availableFontNames, id: \.self) { fontName in
                Text(fontName == "System" ? AppFontFamily.system.title(language: model.language) : fontName)
                    .tag(fontName)
            }
        }
        .labelsHidden()
        .pickerStyle(.menu)
        .frame(width: controlWidth)
    }

    private var fontPreviewRow: some View {
        HStack(spacing: 16) {
            Text(model.language == .english ? "Preview" : "预览")
                .font(model.font(weight: .semibold))
                .foregroundStyle(.primary.opacity(0.9))
            Spacer(minLength: 16)
            Text(model.language == .english ? "The quick brown fox 123" : "敏捷的棕色狐狸 Abg 123")
                .font(model.font(1, weight: .semibold))
                .foregroundStyle(.primary.opacity(0.82))
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(width: controlWidth, alignment: .trailing)
        }
        .padding(.horizontal, 18)
        .frame(height: 46)
    }

    private var folderColorPicker: some View {
        HStack(spacing: 12) {
            ForEach(FolderColorChoice.allCases) { choice in
                Button {
                    model.folderColor = choice
                } label: {
                    Circle()
                        .fill(choice.color)
                        .frame(width: 20, height: 20)
                        .overlay(
                            Circle()
                                .stroke(model.folderColor == choice ? Color.primary.opacity(0.76) : Color.clear, lineWidth: 2)
                        )
                        .overlay(
                            Circle().stroke(Color.black.opacity(0.08), lineWidth: 0.5)
                        )
                }
                .buttonStyle(.plain)
                .help(choice.title(language: model.language))
            }
        }
    }

    private var bubbleImageButtons: some View {
        HStack(spacing: 8) {
            Button {
                model.chooseBubbleImage()
            } label: {
                Label(model.text(.chooseImage), systemImage: "photo.on.rectangle.angled")
            }
            .buttonStyle(.borderedProminent)

            Button {
                model.resetBubbleImage()
            } label: {
                Label(model.text(.resetImage), systemImage: "arrow.counterclockwise")
            }
            .disabled(model.bubbleImagePath.isEmpty)
        }
        .font(model.font())
    }

    private var bubbleSizeIndexBinding: Binding<Double> {
        Binding {
            Double(nearestBubbleSizeIndex)
        } set: { newValue in
            let index = min(max(Int(newValue.rounded()), 0), bubbleSizeOptions.count - 1)
            model.bubbleSize = bubbleSizeOptions[index]
        }
    }

    private var nearestBubbleSizeIndex: Int {
        bubbleSizeOptions.indices.min {
            abs(bubbleSizeOptions[$0] - model.bubbleSize) < abs(bubbleSizeOptions[$1] - model.bubbleSize)
        } ?? 2
    }

    private var folderSettings: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    model.chooseRoot()
                } label: {
                    Label(model.text(.addFolder), systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                Spacer()
            }
            .padding(.horizontal, 20)
            .frame(height: 54)
            .border(edge: .bottom)

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(model.roots) { root in
                        RootConfigRow(root: root, model: model)
                    }
                }
            }
        }
    }

    private var hiddenFolderSettings: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                if model.hiddenFolderPaths.isEmpty {
                    Text(model.text(.noHiddenFolders))
                        .font(model.font())
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 240)
                } else {
                    ForEach(model.hiddenFolderPaths, id: \.self) { path in
                        HStack(spacing: 10) {
                            Image(systemName: "folder")
                                .foregroundStyle(model.folderColor.color)
                            Text(path)
                                .font(model.font())
                                .lineLimit(1)
                            Spacer()
                            Button(model.text(.restore)) {
                                model.restoreHiddenPath(path)
                            }
                            .buttonStyle(.borderless)
                        }
                        .padding(.horizontal, 20)
                        .frame(height: 48)
                        .border(edge: .bottom)
                    }
                }
            }
        }
    }

    private var footer: some View {
        HStack {
            Spacer()
            Button(model.text(.done)) {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
        }
        .font(model.font())
        .padding(.horizontal, 22)
        .frame(height: 58)
    }
}

private struct SettingsSidebarButton: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let model: FolderNavigatorModel
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 18)
                Text(title)
                    .font(model.font(weight: .semibold))
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 10)
            .frame(height: 36)
            .foregroundStyle(isSelected ? Color.white : Color.primary.opacity(0.82))
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(isSelected ? Color.accentColor : Color.clear)
            )
            .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

private struct SettingsRow<Content: View>: View {
    let title: String
    let model: FolderNavigatorModel
    private let content: Content

    init(title: String, model: FolderNavigatorModel, @ViewBuilder content: () -> Content) {
        self.title = title
        self.model = model
        self.content = content()
    }

    var body: some View {
        HStack(spacing: 16) {
            Text(title)
                .font(model.font(weight: .semibold))
                .foregroundStyle(.primary.opacity(0.9))
            Spacer(minLength: 16)
            content
        }
        .padding(.horizontal, 18)
        .frame(height: 46)
    }
}

private struct SettingsSegmentedControl<Item: Identifiable & Hashable>: View {
    let items: [Item]
    @Binding var selection: Item
    let title: (Item) -> String
    let model: FolderNavigatorModel
    var width: CGFloat = 232

    var body: some View {
        HStack(spacing: 2) {
            ForEach(items) { item in
                Button {
                    selection = item
                } label: {
                    Text(title(item))
                        .font(model.font(-1, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 26)
                        .foregroundStyle(selection == item ? Color.white : Color.primary.opacity(0.82))
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(selection == item ? Color.accentColor : Color.clear)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .frame(width: width, height: 32)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color.primary.opacity(0.08))
        )
    }
}

private struct SettingsSliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let valueText: String
    let model: FolderNavigatorModel
    var width: CGFloat = 232

    var body: some View {
        HStack(spacing: 16) {
            Text(title)
                .font(model.font(weight: .semibold))
                .foregroundStyle(.primary.opacity(0.9))
            Spacer(minLength: 16)
            HStack(spacing: 10) {
                Slider(value: $value, in: range, step: step)
                Text(valueText)
                    .font(model.font(-1, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .frame(width: 40, alignment: .trailing)
            }
            .frame(width: width)
        }
        .padding(.horizontal, 18)
        .frame(height: 46)
    }
}

struct RootConfigRow: View {
    let root: FolderRoot
    @Bindable var model: FolderNavigatorModel
    @State private var depth: Int

    init(root: FolderRoot, model: FolderNavigatorModel) {
        self.root = root
        self.model = model
        _depth = State(initialValue: root.maxDepth)
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "folder")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.blue)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(root.url.lastPathComponent.isEmpty ? root.url.path : root.url.lastPathComponent)
                    .font(model.font(weight: .semibold))
                    .lineLimit(1)
                Text(root.url.path)
                    .font(model.font(-2))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            HStack(spacing: 6) {
                Text(model.text(.depth))
                    .foregroundStyle(.secondary)
                Button {
                    depth = max(depth - 1, 0)
                    model.updateRoot(root, maxDepth: depth)
                } label: {
                    Image(systemName: "minus")
                }
                .buttonStyle(.plain)
                .depthButton()
                .disabled(depth <= 0)

                Text("\(depth)")
                    .font(model.font(weight: .semibold))
                    .frame(width: 18)

                Button {
                    depth = min(depth + 1, 8)
                    model.updateRoot(root, maxDepth: depth)
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(.plain)
                .depthButton()
                .disabled(depth >= 8)
            }
            .font(model.font(-1))
            .frame(width: 112)

            Button {
                model.removeRoot(root)
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
            .help(model.text(.remove))
        }
        .font(model.font())
        .padding(.horizontal, 20)
        .frame(height: 58)
        .border(edge: .bottom)
    }
}

private extension View {
    func border(edge: Edge, color: Color = Color.black.opacity(0.08), lineWidth: CGFloat = 1) -> some View {
        overlay(alignment: edge.alignment) {
            Rectangle()
                .fill(color)
                .frame(
                    width: edge.isVertical ? lineWidth : nil,
                    height: edge.isVertical ? nil : lineWidth
                )
        }
    }

    func depthButton() -> some View {
        self
            .font(.system(size: 10, weight: .bold))
            .frame(width: 20, height: 20)
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(Color.primary.opacity(0.08))
            )
            .contentShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
    }
}

private extension Edge {
    var alignment: Alignment {
        switch self {
        case .top: .top
        case .leading: .leading
        case .bottom: .bottom
        case .trailing: .trailing
        }
    }

    var isVertical: Bool {
        self == .leading || self == .trailing
    }
}
