import SwiftUI

struct ExpandedNavigator: View {
    @Bindable var model: FolderNavigatorModel

    private let columns = [
        GridItem(.adaptive(minimum: 148), spacing: 10)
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

            LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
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

    private var usage: FolderUsage {
        model.usage(for: item)
    }

    private var selected: Bool {
        model.isSelected(item)
    }

    private var tileColor: Color {
        selected ? Color.blue : model.effectiveFolderColor(for: item).color
    }

    var body: some View {
        Button {
            withAnimation(.easeOut(duration: 0.14)) {
                model.select(item.node)
            }
        } label: {
            HStack(spacing: 10) {
                FolderTileIcon(
                    usage: usage,
                    color: tileColor
                )
                .frame(width: 28, height: 28, alignment: .leading)

                Text(item.node.name)
                    .font(model.font(1, weight: .semibold))
                    .foregroundStyle(selected ? Color.blue : Color.primary.opacity(0.86))
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 12)
            .frame(height: 56)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(tileBackground)
        }
        .buttonStyle(.plain)
        .help(item.path)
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
        .onHover(perform: hoverAction)
    }

    @ViewBuilder
    private var tileBackground: some View {
        if selected {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.82))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.blue.opacity(0.48), lineWidth: 1)
                )
                .shadow(color: Color.blue.opacity(0.16), radius: 10, y: 4)
        } else {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.38))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.white.opacity(0.44), lineWidth: 1)
                )
        }
    }
}

private struct FolderTileIcon: View {
    let usage: FolderUsage
    let color: Color

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            icon

            if usage.isPinned {
                Image(systemName: "star.fill")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.yellow)
                    .background(
                        Circle()
                            .fill(Color.white.opacity(0.92))
                            .frame(width: 13, height: 13)
                    )
                    .offset(x: 1, y: 1)
            }
        }
    }

    @ViewBuilder
    private var icon: some View {
        if let iconPath = usage.iconPath,
           let image = NSImage(contentsOfFile: iconPath) {
            Image(nsImage: image)
                .resizable()
                .scaledToFit()
                .frame(width: 24, height: 24)
                .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        } else {
            Image(systemName: "folder.fill")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(color)
        }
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
