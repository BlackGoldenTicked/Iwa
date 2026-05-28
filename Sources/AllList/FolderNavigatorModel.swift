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

struct FolderItemGroup: Identifiable, Hashable {
    let id: UUID
    let title: String
    let rootPath: String
    let rootItem: FolderTreeItem?
    let items: [FolderTreeItem]
}

struct FolderUsage: Codable, Hashable {
    var openCount: Int
    var lastOpened: Date?
    var isPinned: Bool

    static let empty = FolderUsage(openCount: 0, lastOpened: nil, isPinned: false)
}

enum FolderSortMode: String, CaseIterable, Identifiable {
    case smart
    case recent
    case name
    case depth

    var id: String { rawValue }

    var title: String {
        switch self {
        case .smart: "常用"
        case .recent: "最近"
        case .name: "名称"
        case .depth: "层级"
        }
    }
}

@Observable
@MainActor
final class FolderNavigatorModel {
    var roots: [FolderRoot] = []
    var rootNodes: [FolderNode] = []
    var visibleItems: [FolderTreeItem] = []
    var usageByPath: [String: FolderUsage] = [:]
    var selectedURL: URL?
    var hoveredURL: URL?
    var selectedRootID: UUID?
    var searchText = ""
    var sortMode: FolderSortMode = .smart {
        didSet { saveSortMode() }
    }
    var isExpanded = false
    var showingSettings = false

    private let defaultsKey = "folder-roots-v1"
    private let usageDefaultsKey = "folder-usage-v1"
    private let sortModeDefaultsKey = "folder-sort-mode-v1"
    private let fileManager = FileManager.default

    init() {
        loadConfiguration()
        loadUsage()
        loadSortMode()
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
        if let selectedRootID, !roots.contains(where: { $0.id == selectedRootID }) {
            self.selectedRootID = nil
        }
        selectedURL = nil
    }

    func select(_ node: FolderNode) {
        recordOpen(node.url)
        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: node.url.path)
        selectedURL = node.url
        hoveredURL = nil
        isExpanded = false
    }

    func setHovered(_ item: FolderTreeItem?) {
        hoveredURL = item?.node.url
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

    func togglePinned(_ item: FolderTreeItem) {
        let path = item.node.url.path
        var usage = usageByPath[path, default: .empty]
        usage.isPinned.toggle()
        usageByPath[path] = usage
        saveUsage()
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
        let items = scopedItems
        guard !query.isEmpty else { return sorted(items) }

        let matches = items.filter {
            $0.node.name.localizedStandardContains(query)
                || $0.path.localizedStandardContains(query)
        }
        .map {
            FolderTreeItem(id: $0.id, node: $0.node, displayDepth: 0, path: $0.path)
        }
        return sortedSearchResults(matches, query: query)
    }

    var displayedGroups: [FolderItemGroup] {
        groups(for: displayedItems)
    }

    var displayedItemCount: Int {
        displayedGroups.reduce(0) { $0 + $1.items.count }
    }

    var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var selectedPath: String {
        let focused = selectedURL ?? hoveredURL
        return focused?.path ?? "已扫描 \(scopedItems.count) 个文件夹"
    }

    var scopeTitle: String {
        guard let selectedRootID,
              let root = roots.first(where: { $0.id == selectedRootID })
        else {
            return "全部工作空间"
        }
        return root.url.lastPathComponent.isEmpty ? root.url.path : root.url.lastPathComponent
    }

    func isSelected(_ item: FolderTreeItem) -> Bool {
        selectedURL == item.node.url
    }

    func usage(for item: FolderTreeItem) -> FolderUsage {
        usageByPath[item.node.url.path, default: .empty]
    }

    func relativePath(for item: FolderTreeItem) -> String {
        let path = item.node.url.path
        guard let root = roots.first(where: { contains(url: item.node.url, in: $0.url) }) else {
            return item.path
        }
        let rootPath = root.url.path
        guard path != rootPath else { return root.url.lastPathComponent }
        return String(path.dropFirst(rootPath.count + 1))
    }

    func parentRelativePath(for item: FolderTreeItem) -> String {
        guard let root = roots.first(where: { contains(url: item.node.url, in: $0.url) }) else {
            return item.node.url.deletingLastPathComponent().path
        }

        let parentURL = item.node.url.deletingLastPathComponent().standardizedFileURL
        let rootURL = root.url.standardizedFileURL
        if item.node.url.standardizedFileURL == rootURL {
            return "根目录"
        }
        if parentURL == rootURL {
            return "根目录"
        }

        let parentPath = parentURL.path
        let rootPath = rootURL.path
        guard parentPath.hasPrefix(rootPath + "/") else {
            return parentPath
        }
        return String(parentPath.dropFirst(rootPath.count + 1))
    }

    func openRoot(_ group: FolderItemGroup) {
        guard let rootItem = group.rootItem else { return }
        select(rootItem.node)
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

    private func loadUsage() {
        guard let data = UserDefaults.standard.data(forKey: usageDefaultsKey),
              let saved = try? JSONDecoder().decode([String: FolderUsage].self, from: data)
        else {
            usageByPath = [:]
            return
        }
        usageByPath = saved
    }

    private func saveUsage() {
        guard let data = try? JSONEncoder().encode(usageByPath) else { return }
        UserDefaults.standard.set(data, forKey: usageDefaultsKey)
    }

    private func loadSortMode() {
        guard let rawValue = UserDefaults.standard.string(forKey: sortModeDefaultsKey),
              let mode = FolderSortMode(rawValue: rawValue)
        else {
            sortMode = .smart
            return
        }
        sortMode = mode
    }

    private func saveSortMode() {
        UserDefaults.standard.set(sortMode.rawValue, forKey: sortModeDefaultsKey)
    }

    private func recordOpen(_ url: URL) {
        let path = url.path
        var usage = usageByPath[path, default: .empty]
        usage.openCount += 1
        usage.lastOpened = Date()
        usageByPath[path] = usage
        saveUsage()
    }

    private var scopedItems: [FolderTreeItem] {
        guard let selectedRootID,
              let root = roots.first(where: { $0.id == selectedRootID })
        else {
            return visibleItems
        }
        return visibleItems.filter { contains(url: $0.node.url, in: root.url) }
    }

    private func groups(for items: [FolderTreeItem]) -> [FolderItemGroup] {
        roots.compactMap { root in
            if let selectedRootID, root.id != selectedRootID {
                return nil
            }

            let rootItems = items.filter { contains(url: $0.node.url, in: root.url) }
            let rootURL = root.url.standardizedFileURL
            let rootItem = rootItems.first { $0.node.url.standardizedFileURL == rootURL }
            let childItems = rootItems.filter { $0.node.url.standardizedFileURL != rootURL }

            guard rootItem != nil || !childItems.isEmpty else { return nil }
            return FolderItemGroup(
                id: root.id,
                title: root.url.lastPathComponent.isEmpty ? root.url.path : root.url.lastPathComponent,
                rootPath: root.url.path,
                rootItem: rootItem,
                items: childItems
            )
        }
    }

    private func sorted(_ items: [FolderTreeItem]) -> [FolderTreeItem] {
        items.sorted { lhs, rhs in
            let leftUsage = usage(for: lhs)
            let rightUsage = usage(for: rhs)

            switch sortMode {
            case .smart:
                if leftUsage.isPinned != rightUsage.isPinned { return leftUsage.isPinned }
                if leftUsage.openCount != rightUsage.openCount { return leftUsage.openCount > rightUsage.openCount }
                if lastOpened(leftUsage) != lastOpened(rightUsage) { return lastOpened(leftUsage) > lastOpened(rightUsage) }
                return compareByName(lhs, rhs)
            case .recent:
                if lastOpened(leftUsage) != lastOpened(rightUsage) { return lastOpened(leftUsage) > lastOpened(rightUsage) }
                return compareByName(lhs, rhs)
            case .name:
                return compareByName(lhs, rhs)
            case .depth:
                if lhs.displayDepth != rhs.displayDepth { return lhs.displayDepth < rhs.displayDepth }
                return compareByName(lhs, rhs)
            }
        }
    }

    private func sortedSearchResults(_ items: [FolderTreeItem], query: String) -> [FolderTreeItem] {
        items.sorted { lhs, rhs in
            let leftRank = searchRank(lhs, query: query)
            let rightRank = searchRank(rhs, query: query)
            if leftRank != rightRank { return leftRank < rightRank }

            let leftUsage = usage(for: lhs)
            let rightUsage = usage(for: rhs)
            if leftUsage.isPinned != rightUsage.isPinned { return leftUsage.isPinned }
            if leftUsage.openCount != rightUsage.openCount { return leftUsage.openCount > rightUsage.openCount }
            return compareByName(lhs, rhs)
        }
    }

    private func searchRank(_ item: FolderTreeItem, query: String) -> Int {
        let name = item.node.name.localizedLowercase
        let path = item.path.localizedLowercase
        let needle = query.localizedLowercase
        if name == needle { return 0 }
        if name.hasPrefix(needle) { return 1 }
        if name.contains(needle) { return 2 }
        if path.contains(needle) { return 3 }
        return 4
    }

    private func compareByName(_ lhs: FolderTreeItem, _ rhs: FolderTreeItem) -> Bool {
        lhs.node.name.localizedStandardCompare(rhs.node.name) == .orderedAscending
    }

    private func lastOpened(_ usage: FolderUsage) -> Date {
        usage.lastOpened ?? .distantPast
    }

    private func contains(url: URL, in rootURL: URL) -> Bool {
        let path = url.standardizedFileURL.path
        let rootPath = rootURL.standardizedFileURL.path
        return path == rootPath || path.hasPrefix(rootPath + "/")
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
