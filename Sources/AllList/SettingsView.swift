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
            Text(model.text(.settings))
                .font(model.font(3, weight: .bold))
            Spacer()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
            }
            .buttonStyle(.plain)
            .help(model.text(.close))
        }
        .padding(18)
    }

    private var content: some View {
        TabView {
            preferences
                .tabItem {
                    Label(model.text(.preferences), systemImage: "textformat.size")
                }

            folderSettings
                .tabItem {
                    Label(model.text(.folderSettings), systemImage: "folder")
                }
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
    }

    private var preferences: some View {
        Form {
            Picker(model.text(.language), selection: $model.language) {
                ForEach(AppLanguage.allCases) { language in
                    Text(language.title).tag(language)
                }
            }
            .pickerStyle(.segmented)

            Picker(model.text(.appearance), selection: $model.appearance) {
                ForEach(AppAppearance.allCases) { appearance in
                    Text(appearance.title(language: model.language)).tag(appearance)
                }
            }
            .pickerStyle(.segmented)

            Picker(model.text(.font), selection: $model.fontFamily) {
                ForEach(AppFontFamily.allCases) { family in
                    Text(family.title(language: model.language)).tag(family)
                }
            }
            .pickerStyle(.segmented)

            HStack(spacing: 12) {
                Text(model.text(.fontSize))
                Slider(value: $model.fontSize, in: 12...16, step: 1)
                Text("\(Int(model.fontSize))px")
                    .font(model.font(weight: .semibold))
                    .frame(width: 44, alignment: .trailing)
            }

            Text("Aa 字体预览 / Font Preview")
                .font(model.font(2, weight: .semibold))
                .padding(.top, 8)
        }
        .formStyle(.grouped)
    }

    private var folderSettings: some View {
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
                Label(model.text(.addFolder), systemImage: "plus")
            }

            Spacer()

            Button(model.text(.done)) {
                dismiss()
            }
            .keyboardShortcut(.defaultAction)
        }
        .font(model.font())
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
                    .font(model.font(weight: .semibold))
                    .lineLimit(1)
                Text(root.url.path)
                    .font(model.font(-2))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()

            Stepper("\(model.text(.depth)) \(depth)", value: $depth, in: 0...8)
                .frame(minWidth: 116)
                .onChange(of: depth) { _, newValue in
                    model.updateRoot(root, maxDepth: newValue)
                }

            Button {
                model.removeRoot(root)
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
            .help(model.text(.remove))
        }
        .font(model.font())
        .padding(.vertical, 5)
    }
}
