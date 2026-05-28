import SwiftUI

struct ExpandedNavigator: View {
    @Bindable var model: FolderNavigatorModel

    private let columns = [
        GridItem(.adaptive(minimum: 148), spacing: 10)
    ]

    var body: some View {
        VStack(spacing: 12) {
            toolbar
            statusBar
            gridContent
        }
        .padding(.top, 16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.white.opacity(0.55), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.16), radius: 18, y: 12)
        )
    }

    private var toolbar: some View {
        HStack(spacing: 12) {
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
                Label(model.scopeTitle, systemImage: "square.grid.2x2")
                    .lineLimit(1)
            }
            .menuStyle(.borderlessButton)
            .frame(minWidth: 140, maxWidth: 220, alignment: .leading)

            Picker(model.text(.sort), selection: $model.sortMode) {
                ForEach(FolderSortMode.allCases) { mode in
                    Text(mode.title(language: model.language)).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField(model.text(.searchPlaceholder), text: $model.searchText)
                    .textFieldStyle(.plain)
            }
            .font(model.font())
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 34)
            .background(
                Capsule()
                    .fill(Color.white.opacity(0.34))
                    .overlay(Capsule().stroke(Color.white.opacity(0.42), lineWidth: 1))
            )

            Button {
                model.reload()
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.plain)
            .controlButton(model.text(.refresh), font: model.font(1, weight: .semibold))

            Button {
                model.showingSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
            }
            .buttonStyle(.plain)
            .controlButton(model.text(.settings), font: model.font(1, weight: .semibold))
        }
        .padding(.horizontal, 18)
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

                Text("\(group.items.count) \(model.text(.folders))")
                    .font(model.font(-2, weight: .semibold))
                    .foregroundStyle(.secondary)

                Text(group.rootPath)
                    .font(model.font(-2))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    model.openRoot(group)
                } label: {
                    Image(systemName: "arrow.up.forward.app")
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help(model.text(.openRoot))
            }
            .padding(.horizontal, 2)

            LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
                ForEach(group.items) { item in
                    FolderGridTile(
                        item: item,
                        parentPath: model.parentRelativePath(for: item),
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
    let parentPath: String
    @Bindable var model: FolderNavigatorModel
    let hoverAction: (Bool) -> Void

    private var usage: FolderUsage {
        model.usage(for: item)
    }

    private var selected: Bool {
        model.isSelected(item)
    }

    var body: some View {
        Button {
            withAnimation(.easeOut(duration: 0.14)) {
                model.select(item.node)
            }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: usage.isPinned ? "folder.fill.badge.star" : "folder.fill")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(selected ? Color.blue : Color(red: 0.20, green: 0.46, blue: 0.76))

                    Spacer()

                    if item.node.hasChildren {
                        CountBadge(value: item.node.children.count, selected: selected)
                    }
                }

                Text(item.node.name)
                    .font(model.font(1, weight: .semibold))
                    .foregroundStyle(selected ? Color.blue : Color.primary.opacity(0.86))
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .topLeading)

                Text(parentPath)
                    .font(model.font(-2))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                HStack(spacing: 6) {
                    if usage.openCount > 0 {
                        Label("\(usage.openCount)", systemImage: "arrow.up.forward.app")
                            .labelStyle(.titleAndIcon)
                    }
                    if usage.isPinned {
                        Label(model.text(.pinned), systemImage: "pin.fill")
                            .labelStyle(.titleAndIcon)
                    }
                    Spacer()
                }
                .font(model.font(-3, weight: .semibold))
                .foregroundStyle(selected ? Color.blue : Color.secondary)
                .frame(height: 14)
            }
            .padding(12)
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
    func controlButton(_ help: String, font: Font) -> some View {
        self
            .font(font)
            .foregroundStyle(.primary.opacity(0.72))
            .frame(width: 34, height: 34)
            .background(
                Circle()
                    .fill(Color.white.opacity(0.34))
                    .overlay(Circle().stroke(Color.white.opacity(0.42), lineWidth: 1))
            )
            .help(help)
    }
}
