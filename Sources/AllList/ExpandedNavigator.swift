import SwiftUI

struct ExpandedNavigator: View {
    @Bindable var model: FolderNavigatorModel

    var body: some View {
        VStack(spacing: 12) {
            toolbar
            statusBar
            treeList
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
            Image(systemName: "house")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.secondary)

            Text(pathText)
                .lineLimit(1)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.primary.opacity(0.78))
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("搜索文件夹或路径", text: $model.searchText)
                    .textFieldStyle(.plain)
            }
            .font(.system(size: 13))
            .padding(.horizontal, 12)
            .frame(width: 260, height: 34)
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
            Label(model.isSearching ? "搜索结果 \(model.displayedItems.count)" : "自动展开 \(model.visibleItems.count)", systemImage: model.isSearching ? "line.3.horizontal.decrease.circle" : "list.bullet.indent")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)

            Spacer()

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

    private var treeList: some View {
        ScrollView(.vertical, showsIndicators: true) {
            LazyVStack(spacing: 6) {
                ForEach(model.displayedItems) { item in
                    FolderTreeRow(
                        item: item,
                        searching: model.isSearching,
                        selected: model.isSelected(item)
                    ) {
                        withAnimation(.easeOut(duration: 0.16)) {
                            model.select(item.node)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
    }

    private var pathText: String {
        model.selectedPath
    }
}

struct FolderTreeRow: View {
    let item: FolderTreeItem
    let searching: Bool
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Spacer()
                    .frame(width: searching ? 0 : CGFloat(item.displayDepth) * 18)

                Image(systemName: "folder")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(selected ? Color.blue : Color.secondary)
                    .frame(width: 18)

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.node.name)
                        .font(.system(size: 13, weight: selected ? .semibold : .medium))
                        .foregroundStyle(selected ? Color.blue : Color.primary.opacity(0.84))
                        .lineLimit(1)

                    if searching {
                        Text(item.path)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if item.node.hasChildren && !searching {
                    Text("\(item.node.children.count)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(selected ? Color.blue : Color.secondary)
                        .padding(.horizontal, 7)
                        .frame(height: 20)
                        .background(
                            Capsule()
                                .fill(Color.white.opacity(selected ? 0.78 : 0.36))
                        )
                }
            }
            .padding(.horizontal, 10)
            .frame(height: searching ? 44 : 34)
            .background(rowBackground)
        }
        .buttonStyle(.plain)
        .help(item.path)
    }

    @ViewBuilder
    private var rowBackground: some View {
        if selected {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(0.72))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color.blue.opacity(0.35), lineWidth: 1)
                )
                .shadow(color: Color.blue.opacity(0.16), radius: 8)
        } else {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.clear)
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
