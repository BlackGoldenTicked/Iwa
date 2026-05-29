import SwiftUI

enum ExpandedLayout {
    static let tileMinWidth: CGFloat = 168
    static let tileHeight: CGFloat = 64
    static let gridSpacing: CGFloat = 12
    static let gridHorizontalPadding: CGFloat = 16

    static let groupTitleHeight: CGFloat = 26
    static let groupTitleSpacing: CGFloat = 12
    static let groupSpacing: CGFloat = 16

    static let topPadding: CGFloat = 16
    static let toolbarHeight: CGFloat = 36
    static let statusHeight: CGFloat = 22
    static let sectionSpacing: CGFloat = 12
    static let bottomPadding: CGFloat = 18
    static let emptyStateHeight: CGFloat = 320

    static let minWidth: CGFloat = 560
    static let minHeight: CGFloat = 248
    static let columnCap = 6
    static let screenInset: CGFloat = 80

    /// Width that lays out exactly `columns` adaptive tiles inside the grid padding.
    private static func width(forColumns columns: Int) -> CGFloat {
        CGFloat(columns) * (tileMinWidth + gridSpacing) - gridSpacing + gridHorizontalPadding * 2
    }

    /// Columns the adaptive grid produces at a given panel width.
    private static func columns(fittingWidth width: CGFloat) -> Int {
        let available = width - gridHorizontalPadding * 2
        return max(1, Int((available + gridSpacing) / (tileMinWidth + gridSpacing)))
    }

    /// Content-fit panel size for the currently displayed groups.
    static func size(for groups: [FolderItemGroup], in screen: CGSize) -> CGSize {
        let maxWidth = max(minWidth, screen.width - screenInset)
        let maxHeight = max(minHeight, screen.height - screenInset)

        let maxColumnsByScreen = columns(fittingWidth: maxWidth)
        let widestGroup = groups.map(\.items.count).max() ?? 0
        let desiredColumns = max(1, min(min(maxColumnsByScreen, columnCap), max(1, widestGroup)))

        let panelWidth = min(max(width(forColumns: desiredColumns), minWidth), maxWidth)
        let actualColumns = columns(fittingWidth: panelWidth)

        let chrome = topPadding + toolbarHeight + sectionSpacing + statusHeight + sectionSpacing + bottomPadding

        let gridHeight: CGFloat
        if groups.isEmpty {
            gridHeight = emptyStateHeight
        } else {
            gridHeight = groups.enumerated().reduce(CGFloat.zero) { partial, entry in
                let (index, group) = entry
                let rows = max(1, Int(ceil(Double(group.items.count) / Double(actualColumns))))
                let groupHeight = groupTitleHeight + groupTitleSpacing
                    + CGFloat(rows) * tileHeight + CGFloat(rows - 1) * gridSpacing
                let gap = index < groups.count - 1 ? groupSpacing : 0
                return partial + groupHeight + gap
            }
        }

        let panelHeight = min(max(chrome + gridHeight, minHeight), maxHeight)
        return CGSize(width: panelWidth, height: panelHeight)
    }
}

struct ExpandedNavigator: View {
    @Bindable var model: FolderNavigatorModel

    private let columns = [
        GridItem(.adaptive(minimum: ExpandedLayout.tileMinWidth), spacing: ExpandedLayout.gridSpacing)
    ]

    var body: some View {
        ZStack(alignment: .topLeading) {
            panelBackground
                .onTapGesture {
                    model.isExpanded = false
                }

            VStack(spacing: 12) {
                toolbar
                statusBar
                gridContent
            }
            .padding(.top, 16)
        }
    }

    private var panelBackground: some View {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(.ultraThinMaterial)
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Color.white.opacity(0.55), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.16), radius: 18, y: 12)
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var toolbar: some View {
        HStack(spacing: 10) {
            Menu {
                Button(model.text(.allWorkspaces)) {
                    model.selectedRootID = nil
                }
                Divider()
                ForEach(model.roots) { root in
                    Button(root.url.lastPathComponent.isEmpty ? root.url.path : root.url.lastPathComponent) {
                        model.selectedRootID = root.id
                    }
                }
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "square.grid.2x2")
                        .font(.system(size: 13, weight: .semibold))
                    Text(model.scopeTitle)
                        .font(model.font(1, weight: .semibold))
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.secondary)
                }
                .foregroundStyle(.primary.opacity(0.84))
                .padding(.horizontal, 11)
                .frame(height: 36)
                .background(toolbarCapsule)
                .contentShape(Capsule())
            }
            .menuStyle(.borderlessButton)
            .frame(minWidth: 154, maxWidth: 230, alignment: .leading)

            Button {
                model.reload()
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.plain)
            .toolbarIconButton(model.text(.refresh), color: Color(red: 0.12, green: 0.45, blue: 0.92))

            Button {
                model.showingSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
            }
            .buttonStyle(.plain)
            .toolbarIconButton(model.text(.settings), color: Color(red: 0.43, green: 0.36, blue: 0.82))

            Spacer(minLength: 20)

            HStack(spacing: 6) {
                ForEach(FolderSortMode.allCases) { mode in
                    Button {
                        model.sortMode = mode
                    } label: {
                        Label(mode.title(language: model.language), systemImage: mode.iconName)
                            .labelStyle(.titleAndIcon)
                    }
                    .buttonStyle(.plain)
                    .sortModeButton(isSelected: model.sortMode == mode, font: model.font(weight: .semibold))
                    .help(mode.title(language: model.language))
                }
            }
        }
        .padding(.horizontal, 18)
    }

    private var toolbarCapsule: some View {
        Capsule()
            .fill(Color.white.opacity(0.42))
            .overlay(Capsule().stroke(Color.white.opacity(0.54), lineWidth: 1))
    }

    private var statusBar: some View {
        HStack(spacing: 8) {
            Label(statusText, systemImage: model.isSearching ? "line.3.horizontal.decrease.circle" : "bolt.fill")
                .font(model.font(-1, weight: .semibold))
                .foregroundStyle(.secondary)

            Text(model.selectedPath)
                .font(model.font(-1))
                .foregroundStyle(.primary.opacity(0.64))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)

            if model.isSearching {
                Button {
                    model.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help(model.text(.clearSearch))
            }
        }
        .padding(.horizontal, 18)
    }

    private var gridContent: some View {
        ScrollView(.vertical, showsIndicators: true) {
            LazyVStack(alignment: .leading, spacing: 16) {
                if model.displayedGroups.isEmpty {
                    EmptyGridState(model: model)
                        .frame(maxWidth: .infinity, minHeight: 320)
                } else {
                    ForEach(model.displayedGroups) { group in
                        GridSection(
                            group: group,
                            columns: columns,
                            model: model
                        )
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 18)
        }
        .background(
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture {
                    model.isExpanded = false
                }
        )
    }

    private var statusText: String {
        if model.isSearching {
            return "\(model.displayedItemCount) \(model.text(.results))"
        }
        return "\(model.displayedGroups.count) \(model.text(.groups)), \(model.displayedItemCount) \(model.text(.folders))"
    }
}

struct GridSection: View {
    let group: FolderItemGroup
    let columns: [GridItem]
    @Bindable var model: FolderNavigatorModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(group.title)
                    .font(model.font(2, weight: .bold))
                    .foregroundStyle(.primary.opacity(0.82))
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 2)

            LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
                ForEach(group.items) { item in
                    FolderGridTile(
                        item: item,
                        model: model,
                        hoverAction: { hovering in
                            model.setHovered(hovering ? item : nil)
                        }
                    )
                }
            }
        }
    }
}

struct FolderGridTile: View {
    let item: FolderTreeItem
    @Bindable var model: FolderNavigatorModel
    let hoverAction: (Bool) -> Void

    @State private var isHovering = false

    private let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)

    private var usage: FolderUsage {
        model.usage(for: item)
    }

    private var selected: Bool {
        model.isSelected(item)
    }

    private var folderColor: Color {
        model.effectiveFolderColor(for: item).color
    }

    var body: some View {
        Button {
            withAnimation(.easeOut(duration: 0.14)) {
                model.select(item.node)
            }
        } label: {
            HStack(spacing: 11) {
                FolderTileIcon(usage: usage, color: folderColor, size: 40)

                Text(item.node.name)
                    .font(model.font(1, weight: .semibold))
                    .foregroundStyle(.primary.opacity(0.92))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 12)
            .frame(height: 64)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardBackground)
            .clipShape(shape)
            .overlay(cardBorder)
            .shadow(
                color: shadowColor,
                radius: (isHovering || selected) ? 13 : 7,
                y: (isHovering || selected) ? 6 : 3
            )
            .scaleEffect(isHovering ? 1.03 : 1)
        }
        .buttonStyle(.plain)
        .help(item.path)
        .animation(.easeOut(duration: 0.16), value: isHovering)
        .animation(.easeOut(duration: 0.16), value: selected)
        .contextMenu {
            Button(usage.isPinned ? model.text(.unpin) : model.text(.pin)) {
                model.togglePinned(item)
            }
            Button(model.text(.openInFinder)) {
                model.select(item.node)
            }
            Menu(model.text(.folderColor)) {
                Button(model.text(.defaultColor)) {
                    model.setFolderColor(item, color: nil)
                }
                Divider()
                ForEach(FolderColorChoice.allCases) { choice in
                    Button {
                        model.setFolderColor(item, color: choice)
                    } label: {
                        Label(
                            choice.title(language: model.language),
                            systemImage: usage.folderColor == choice ? "checkmark.circle.fill" : "circle"
                        )
                    }
                }
            }
            Menu(model.text(.folderIcon)) {
                Button {
                    model.chooseFolderIcon(item)
                } label: {
                    Label(model.text(.chooseIcon), systemImage: "photo.on.rectangle.angled")
                }
                Button {
                    model.resetFolderIcon(item)
                } label: {
                    Label(model.text(.resetIcon), systemImage: "arrow.counterclockwise")
                }
                .disabled(usage.iconPath == nil)
            }
            Button(model.text(.hide)) {
                model.hide(item)
            }
        }
        .onHover { hovering in
            isHovering = hovering
            hoverAction(hovering)
        }
    }

    private var shadowColor: Color {
        if selected { return Color.blue.opacity(0.32) }
        if isHovering { return folderColor.opacity(0.36) }
        return Color.black.opacity(0.14)
    }

    @ViewBuilder
    private var cardBackground: some View {
        ZStack {
            shape.fill(
                LinearGradient(
                    colors: [
                        Color.white.opacity(isHovering ? 0.6 : 0.46),
                        Color.white.opacity(isHovering ? 0.36 : 0.22)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            shape.fill(
                LinearGradient(
                    colors: [folderColor.opacity(0.2), folderColor.opacity(0.05)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        }
    }

    private var cardBorder: some View {
        shape.strokeBorder(
            LinearGradient(
                colors: selected
                    ? [Color.blue.opacity(0.9), Color.blue.opacity(0.4)]
                    : [Color.white.opacity(0.78), Color.white.opacity(0.16)],
                startPoint: .top,
                endPoint: .bottom
            ),
            lineWidth: selected ? 1.6 : 1
        )
    }
}

private struct FolderTileIcon: View {
    let usage: FolderUsage
    let color: Color
    var size: CGFloat = 40

    private var chipShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            chip

            if usage.isPinned {
                Image(systemName: "star.fill")
                    .font(.system(size: size * 0.26, weight: .bold))
                    .foregroundStyle(.yellow)
                    .padding(2)
                    .background(
                        Circle().fill(Color.white)
                            .shadow(color: .black.opacity(0.2), radius: 1)
                    )
                    .offset(x: 3, y: 3)
            }
        }
        .frame(width: size, height: size)
    }

    @ViewBuilder
    private var chip: some View {
        if let iconPath = usage.iconPath,
           let image = NSImage(contentsOfFile: iconPath) {
            Image(nsImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(chipShape)
                .overlay(chipShape.strokeBorder(Color.white.opacity(0.4), lineWidth: 0.8))
                .shadow(color: .black.opacity(0.22), radius: 4, y: 2)
        } else {
            chipShape
                .fill(
                    LinearGradient(
                        colors: [color.lightened(by: 0.28), color],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    chipShape.fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.5), Color.clear],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
                )
                .overlay(
                    Image(systemName: "folder.fill")
                        .font(.system(size: size * 0.44, weight: .semibold))
                        .foregroundStyle(.white)
                        .shadow(color: color.opacity(0.55), radius: 1, y: 1)
                )
                .overlay(chipShape.strokeBorder(Color.white.opacity(0.4), lineWidth: 0.8))
                .shadow(color: color.opacity(0.5), radius: 5, y: 2)
        }
    }
}

private extension Color {
    func lightened(by amount: CGFloat) -> Color {
        let base = NSColor(self)
        guard let blended = base.blended(withFraction: amount, of: .white) else {
            return self
        }
        return Color(nsColor: blended)
    }
}

struct CountBadge: View {
    let value: Int
    let selected: Bool

    var body: some View {
        Text("\(value)")
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .foregroundStyle(selected ? Color.blue : Color.secondary)
            .padding(.horizontal, 7)
            .frame(height: 20)
            .background(
                Capsule()
                    .fill(Color.white.opacity(selected ? 0.78 : 0.46))
            )
    }
}

struct EmptyGridState: View {
    let model: FolderNavigatorModel

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "folder.badge.questionmark")
                .font(.system(size: 30, weight: .medium))
                .foregroundStyle(.secondary)
            Text(model.text(.noMatchingFolders))
                .font(model.font(1, weight: .semibold))
                .foregroundStyle(.primary.opacity(0.72))
        }
    }
}

private extension View {
    func toolbarIconButton(_ help: String, color: Color) -> some View {
        self
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 22, height: 22)
            .background(
                Circle()
                    .fill(color.opacity(0.92))
                    .overlay(Circle().stroke(Color.white.opacity(0.45), lineWidth: 1))
            )
            .contentShape(Circle())
            .shadow(color: color.opacity(0.20), radius: 4, y: 2)
            .help(help)
    }

    func sortModeButton(isSelected: Bool, font: Font) -> some View {
        self
            .font(font)
            .foregroundStyle(isSelected ? Color.white : Color.primary.opacity(0.72))
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(
                Capsule()
                    .fill(isSelected ? Color.accentColor : Color.white.opacity(0.34))
                    .overlay(Capsule().stroke(Color.white.opacity(0.42), lineWidth: 1))
            )
            .contentShape(Capsule())
    }
}

private extension FolderSortMode {
    var iconName: String {
        switch self {
        case .smart: "star.fill"
        case .recent: "clock.arrow.circlepath"
        case .name: "textformat.abc"
        }
    }
}
