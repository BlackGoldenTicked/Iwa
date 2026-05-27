import SwiftUI

struct SettingsView: View {
    @Bindable var model: FolderNavigatorModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            content
            Divider()
            footer
        }
        .background(.regularMaterial)
    }

    private var header: some View {
        HStack {
            Text("文件夹配置")
                .font(.system(size: 16, weight: .bold))
            Spacer()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
            }
            .buttonStyle(.plain)
            .help("关闭")
        }
        .padding(18)
    }

    private var content: some View {
        List {
            ForEach(model.roots) { root in
                RootConfigRow(root: root, model: model)
            }
        }
        .listStyle(.inset)
    }

    private var footer: some View {
        HStack {
            Button {
                model.chooseRoot()
            } label: {
                Label("添加文件夹", systemImage: "plus")
            }

            Spacer()

            Button("完成") {
                dismiss()
            }
            .keyboardShortcut(.defaultAction)
        }
        .padding(18)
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
                .foregroundStyle(.blue)
            VStack(alignment: .leading, spacing: 3) {
                Text(root.url.lastPathComponent.isEmpty ? root.url.path : root.url.lastPathComponent)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                Text(root.url.path)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()

            Stepper("深度 \(depth)", value: $depth, in: 0...8)
                .frame(width: 116)
                .onChange(of: depth) { _, newValue in
                    model.updateRoot(root, maxDepth: newValue)
                }

            Button {
                model.removeRoot(root)
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
            .help("移除")
        }
        .padding(.vertical, 5)
    }
}

