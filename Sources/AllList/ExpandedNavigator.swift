import SwiftUI

struct ExpandedNavigator: View {
    @Bindable var model: FolderNavigatorModel

    private let columns = [
        GridItem(.adaptive(minimum: 136, maximum: 170), spacing: 10)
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
                Button("全部工作空间") {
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
            .frame(width: 170, alignment: .leading)

            Picker("排序", selection: $model.sortMode) {
                ForEach(FolderSortMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 220)

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("搜索名称或路径", text: $model.searchText)
                    .textFieldStyle(.plain)
            }
            .font(.system(size: 13))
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
            .controlButton("刷新")

            Button {
                model.showingSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
            }
            .buttonStyle(.plain)
            .controlButton("配置")
        }
        .padding(.horizontal, 18)
    }

    private var statusBar: some View {
        HStack(spacing: 8) {
            Label(statusText, systemImage: model.isSearching ? "line.3.horizontal.decrease.circle" : "bolt.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)

            Text(model.selectedPath)
                .font(.system(size: 12))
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
                .help("清空搜索")
            }
        }
        .padding(.horizontal, 18)
    }

    private var gridContent: some View {
        ScrollView(.vertical, showsIndicators: true) {
            LazyVStack(alignment: .leading, spacing: 16) {
                if model.displayedItems.isEmpty {
                    EmptyGridState()
                        .frame(maxWidth: .infinity, minHeight: 320)
                } else {
                    if !model.isSearching && !model.quickAccessItems.isEmpty {
                        GridSection(
                            title: "常用",
                            items: model.quickAccessItems,
                            columns: columns,
                            model: model
                        )
                    }

                    GridSection(
                        title: model.isSearching ? "搜索结果" : (model.quickAccessItems.isEmpty ? "全部文件夹" : "其他文件夹"),
                        items: secondaryItems,
                        columns: columns,
                        model: model
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 18)
        }
    }

    private var statusText: String {
        if model.isSearching {
            return "\(model.displayedItems.count) 个结果"
        }
        if model.quickAccessItems.isEmpty {
            return "\(model.displayedItems.count) 个文件夹"
        }
        return "\(model.quickAccessItems.count) 个常用，\(model.displayedItems.count) 个文件夹"
    }

    private var secondaryItems: [FolderTreeItem] {
        guard !model.isSearching, !model.quickAccessItems.isEmpty else {
            return model.displayedItems
        }
        let quickIDs = Set(model.quickAccessItems.map(\.id))
        return model.displayedItems.filter { !quickIDs.contains($0.id) }
    }
}

struct GridSection: View {
    let title: String
    let items: [FolderTreeItem]
    let columns: [GridItem]
    @Bindable var model: FolderNavigatorModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.primary.opacity(0.72))
                .padding(.horizontal, 2)

            LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
                ForEach(items) { item in
                    FolderGridTile(
                        item: item,
                        relativePath: model.relativePath(for: item),
                        usage: model.usage(for: item),
                        selected: model.isSelected(item),
                        action: {
                            withAnimation(.easeOut(duration: 0.14)) {
                                model.select(item.node)
                            }
                        },
                        pinAction: {
                            model.togglePinned(item)
                        },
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
    let relativePath: String
    let usage: FolderUsage
    let selected: Bool
    let action: () -> Void
    let pinAction: () -> Void
    let hoverAction: (Bool) -> Void

    var body: some View {
        Button(action: action) {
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
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(selected ? Color.blue : Color.primary.opacity(0.86))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 34, alignment: .topLeading)

                Text(relativePath)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    if usage.openCount > 0 {
                        Label("\(usage.openCount)", systemImage: "arrow.up.forward.app")
                            .labelStyle(.titleAndIcon)
                    }
                    if usage.isPinned {
                        Label("置顶", systemImage: "pin.fill")
                            .labelStyle(.titleAndIcon)
                    }
                    Spacer()
                }
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(selected ? Color.blue : Color.secondary)
                .frame(height: 14)
            }
            .padding(12)
            .frame(height: 132)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(tileBackground)
        }
        .buttonStyle(.plain)
        .help(item.path)
        .contextMenu {
            Button(usage.isPinned ? "取消置顶" : "置顶") {
                pinAction()
            }
            Button("Finder 打开") {
                action()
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
            .font(.system(size: 11, weight: .bold))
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
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "folder.badge.questionmark")
                .font(.system(size: 30, weight: .medium))
                .foregroundStyle(.secondary)
            Text("没有匹配的文件夹")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.primary.opacity(0.72))
        }
    }
}

private extension View {
    func controlButton(_ help: String) -> some View {
        self
            .font(.system(size: 14, weight: .semibold))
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
