import AppKit
import Foundation
import Observation

struct FolderRoot: Identifiable, Codable, Hashable {
    var id: UUID
    var url: URL
    var maxDepth: Int

    init(id: UUID = UUID(), url: URL, maxDepth: Int = 4) {
        self.id = id
        self.url = url
        self.maxDepth = max(0, min(maxDepth, 8))
    }
}

struct FolderNode: Identifiable, Hashable {
    let id: URL
    let url: URL
    let name: String
    let depth: Int
    let path: String
    let children: [FolderNode]

    var hasChildren: Bool {
        !children.isEmpty
    }
}

struct FolderTreeItem: Identifiable, Hashable {
    let id: URL
    let node: FolderNode
    let displayDepth: Int
    let path: String
}

@Observable
@MainActor
final class FolderNavigatorModel {
    var roots: [FolderRoot] = []
    var rootNodes: [FolderNode] = []
    var visibleItems: [FolderTreeItem] = []
    var selectedURL: URL?
    var searchText = ""
    var isExpanded = false
    var showingSettings = false

    private let defaultsKey = "folder-roots-v1"
    private let fileManager = FileManager.default

    init() {
        loadConfiguration()
        reload()
    }

    func toggleExpanded() {
        isExpanded.toggle()
        if isExpanded {
            reload()
        }
    }

    func reload() {
        rootNodes = roots.map { root in
            makeNode(url: root.url, depth: 0, maxDepth: root.maxDepth)
        }
        visibleItems = flatten(rootNodes)
        selectedURL = nil
    }

    func select(_ node: FolderNode) {
        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: node.url.path)
        selectedURL = node.url
    }

    func addRoot(_ url: URL, maxDepth: Int) {
        guard !roots.contains(where: { $0.url.standardizedFileURL == url.standardizedFileURL }) else {
            return
        }
        roots.append(FolderRoot(url: url, maxDepth: maxDepth))
        saveConfiguration()
        reload()
    }

    func updateRoot(_ root: FolderRoot, maxDepth: Int) {
        guard let index = roots.firstIndex(where: { $0.id == root.id }) else { return }
        roots[index].maxDepth = max(0, min(maxDepth, 8))
        saveConfiguration()
        reload()
    }

    func removeRoot(_ root: FolderRoot) {
        roots.removeAll { $0.id == root.id }
        saveConfiguration()
        reload()
    }

    func chooseRoot() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "添加"
        if panel.runModal() == .OK, let url = panel.url {
            addRoot(url, maxDepth: 4)
        }
    }

    var displayedItems: [FolderTreeItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return visibleItems }

        return visibleItems.filter {
            $0.node.name.localizedStandardContains(query)
                || $0.path.localizedStandardContains(query)
        }
        .map {
            FolderTreeItem(id: $0.id, node: $0.node, displayDepth: 0, path: $0.path)
        }
    }

    var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var selectedPath: String {
        selectedURL?.path ?? "已扫描 \(visibleItems.count) 个文件夹"
    }

    func isSelected(_ item: FolderTreeItem) -> Bool {
        selectedURL == item.node.url
    }

    private func loadConfiguration() {
        guard let data = UserDefaults.standard.data(forKey: defaultsKey),
              let saved = try? JSONDecoder().decode([FolderRoot].self, from: data)
        else {
            roots = [
                FolderRoot(url: fileManager.homeDirectoryForCurrentUser.appendingPathComponent("Desktop"), maxDepth: 4)
            ]
            return
        }
        roots = saved
    }

    private func saveConfiguration() {
        guard let data = try? JSONEncoder().encode(roots) else { return }
        UserDefaults.standard.set(data, forKey: defaultsKey)
    }

    private func flatten(_ nodes: [FolderNode]) -> [FolderTreeItem] {
        var items: [FolderTreeItem] = []
        for node in nodes {
            append(node, displayDepth: 0, into: &items)
        }
        return items
    }

    private func append(_ node: FolderNode, displayDepth: Int, into items: inout [FolderTreeItem]) {
        items.append(FolderTreeItem(id: node.url.standardizedFileURL, node: node, displayDepth: displayDepth, path: node.path))
        for child in node.children {
            append(child, displayDepth: displayDepth + 1, into: &items)
        }
    }

    private func makeNode(url: URL, depth: Int, maxDepth: Int) -> FolderNode {
        let children = depth < maxDepth ? childFolders(at: url).map {
            makeNode(url: $0, depth: depth + 1, maxDepth: maxDepth)
        } : []

        return FolderNode(
            id: url.standardizedFileURL,
            url: url,
            name: displayName(for: url),
            depth: depth,
            path: url.path,
            children: children
        )
    }

    private func childFolders(at url: URL) -> [URL] {
        let keys: Set<URLResourceKey> = [.isDirectoryKey, .isHiddenKey, .isPackageKey, .localizedNameKey]
        guard let urls = try? fileManager.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: Array(keys),
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else {
            return []
        }

        return urls.filter { child in
            guard let values = try? child.resourceValues(forKeys: keys) else { return false }
            return values.isDirectory == true && values.isHidden != true && values.isPackage != true
        }
        .sorted {
            displayName(for: $0).localizedStandardCompare(displayName(for: $1)) == .orderedAscending
        }
    }

    private func displayName(for url: URL) -> String {
        let name = (try? url.resourceValues(forKeys: [.localizedNameKey]).localizedName) ?? url.lastPathComponent
        return name.isEmpty ? url.path : name
    }
}
