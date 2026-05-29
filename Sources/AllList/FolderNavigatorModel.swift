import AppKit
import Foundation
import Observation
import SwiftUI
import UniformTypeIdentifiers

struct FolderRoot: Identifiable, Codable, Hashable {
    var id: UUID
    var url: URL
    var maxDepth: Int

    init(id: UUID = UUID(), url: URL, maxDepth: Int = 1) {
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
    var folderColor: FolderColorChoice?
    var iconPath: String?

    static let empty = FolderUsage(openCount: 0, lastOpened: nil, isPinned: false, folderColor: nil, iconPath: nil)
}

enum FolderSortMode: String, CaseIterable, Identifiable {
    case smart
    case recent
    case name

    var id: String { rawValue }

    func title(language: AppLanguage) -> String {
        switch self {
        case .smart: language == .english ? "Frequent" : "常用"
        case .recent: language == .english ? "Recent" : "最近"
        case .name: language == .english ? "Name" : "名称"
        }
    }
}

enum AppLanguage: String, CaseIterable, Identifiable, Codable {
    case chinese
    case english

    var id: String { rawValue }

    var title: String {
        switch self {
        case .chinese: "中文"
        case .english: "English"
        }
    }
}

enum AppAppearance: String, CaseIterable, Identifiable, Codable {
    case system
    case light
    case dark

    var id: String { rawValue }

    func title(language: AppLanguage) -> String {
        switch self {
        case .system: language == .english ? "System" : "跟随系统"
        case .light: language == .english ? "Light" : "亮色"
        case .dark: language == .english ? "Dark" : "暗色"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    @MainActor
    func apply() {
        switch self {
        case .system:
            NSApp.appearance = nil
        case .light:
            NSApp.appearance = NSAppearance(named: .aqua)
        case .dark:
            NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }
}

enum AppFontFamily: String, CaseIterable, Identifiable, Codable {
    case system
    case rounded
    case serif
    case monospaced

    var id: String { rawValue }

    func title(language: AppLanguage) -> String {
        switch self {
        case .system: language == .english ? "System" : "系统"
        case .rounded: language == .english ? "Rounded" : "圆体"
        case .serif: language == .english ? "Serif" : "衬线"
        case .monospaced: language == .english ? "Mono" : "等宽"
        }
    }

    var design: Font.Design {
        switch self {
        case .system: .default
        case .rounded: .rounded
        case .serif: .serif
        case .monospaced: .monospaced
        }
    }
}

enum FolderColorChoice: String, CaseIterable, Identifiable, Codable {
    case blue
    case orange
    case green
    case purple
    case pink
    case gray

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .blue: Color(red: 0.20, green: 0.46, blue: 0.76)
        case .orange: Color(red: 0.86, green: 0.45, blue: 0.18)
        case .green: Color(red: 0.23, green: 0.56, blue: 0.35)
        case .purple: Color(red: 0.47, green: 0.35, blue: 0.78)
        case .pink: Color(red: 0.78, green: 0.32, blue: 0.55)
        case .gray: Color(red: 0.42, green: 0.46, blue: 0.50)
        }
    }

    func title(language: AppLanguage) -> String {
        switch self {
        case .blue: language == .english ? "Blue" : "蓝色"
        case .orange: language == .english ? "Orange" : "橙色"
        case .green: language == .english ? "Green" : "绿色"
        case .purple: language == .english ? "Purple" : "紫色"
        case .pink: language == .english ? "Pink" : "粉色"
        case .gray: language == .english ? "Gray" : "灰色"
        }
    }
}

enum AppTextKey {
    case allWorkspaces
    case searchPlaceholder
    case refresh
    case settings
    case sort
    case clearSearch
    case openRoot
    case rootDirectory
    case noMatchingFolders
    case pin
    case unpin
    case hide
    case restore
    case openInFinder
    case pinned
    case quit
    case folders
    case groups
    case results
    case scanned
    case folderSettings
    case preferences
    case language
    case appearance
    case font
    case fontSize
    case folderColor
    case folderIcon
    case defaultColor
    case chooseIcon
    case resetIcon
    case bubbleImage
    case bubbleSize
    case chooseImage
    case resetImage
    case hiddenFolders
    case noHiddenFolders
    case addFolder
    case done
    case close
    case expand
    case collapse
    case remove
    case depth
}

@Observable
@MainActor
final class FolderNavigatorModel {
    var roots: [FolderRoot] = []
    var rootNodes: [FolderNode] = []
    var visibleItems: [FolderTreeItem] = []
    var usageByPath: [String: FolderUsage] = [:]
    var hiddenPaths: Set<String> = []
    var selectedURL: URL?
    var hoveredURL: URL?
    var selectedRootID: UUID?
    var searchText = ""
    var sortMode: FolderSortMode = .smart {
        didSet { saveSortMode() }
    }
    var language: AppLanguage = .chinese {
        didSet { savePreferences() }
    }
    var appearance: AppAppearance = .system {
        didSet {
            savePreferences()
            appearance.apply()
        }
    }
    var fontFamily: AppFontFamily = .system {
        didSet { savePreferences() }
    }
    var fontName: String = "System" {
        didSet { savePreferences() }
    }
    var folderColor: FolderColorChoice = .blue {
        didSet { savePreferences() }
    }
    var bubbleImagePath: String = "" {
        didSet { savePreferences() }
    }
    var bubbleSize: Double = 32 {
        didSet { savePreferences() }
    }
    var fontSize: Double = 13 {
        didSet {
            savePreferences()
        }
    }
    var isExpanded = false
    var showingSettings = false

    private let defaultsKey = "folder-roots-v1"
    private let usageDefaultsKey = "folder-usage-v1"
    private let hiddenPathsDefaultsKey = "hidden-folder-paths-v1"
    private let sortModeDefaultsKey = "folder-sort-mode-v1"
    private let languageDefaultsKey = "app-language-v1"
    private let appearanceDefaultsKey = "app-appearance-v1"
    private let fontFamilyDefaultsKey = "app-font-family-v1"
    private let fontNameDefaultsKey = "app-font-name-v1"
    private let folderColorDefaultsKey = "folder-color-v1"
    private let bubbleImageDefaultsKey = "bubble-image-path-v1"
    private let bubbleSizeDefaultsKey = "bubble-size-v1"
    private let fontSizeDefaultsKey = "app-font-size-v1"
    private let fileManager = FileManager.default

    init() {
        loadConfiguration()
        loadUsage()
        loadHiddenPaths()
        loadSortMode()
        loadPreferences()
        appearance.apply()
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

    func setFolderColor(_ item: FolderTreeItem, color: FolderColorChoice?) {
        let path = item.node.url.path
        var usage = usageByPath[path, default: .empty]
        usage.folderColor = color
        usageByPath[path] = usage
        saveUsage()
    }

    func effectiveFolderColor(for item: FolderTreeItem) -> FolderColorChoice {
        usage(for: item).folderColor ?? folderColor
    }

    func chooseFolderIcon(_ item: FolderTreeItem) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = folderIconContentTypes
        panel.prompt = text(.chooseIcon)
        if panel.runModal() == .OK, let url = panel.url {
            let path = item.node.url.path
            var usage = usageByPath[path, default: .empty]
            usage.iconPath = url.path
            usageByPath[path] = usage
            saveUsage()
        }
    }

    func resetFolderIcon(_ item: FolderTreeItem) {
        let path = item.node.url.path
        var usage = usageByPath[path, default: .empty]
        usage.iconPath = nil
        usageByPath[path] = usage
        saveUsage()
    }

    func hide(_ item: FolderTreeItem) {
        hiddenPaths.insert(item.node.url.path)
        saveHiddenPaths()
    }

    func restoreHiddenPath(_ path: String) {
        hiddenPaths.remove(path)
        saveHiddenPaths()
    }

    func chooseRoot() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = text(.addFolder)
        if panel.runModal() == .OK, let url = panel.url {
            addRoot(url, maxDepth: 1)
        }
    }

    func chooseBubbleImage() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = bubbleMediaContentTypes
        panel.prompt = text(.chooseImage)
        if panel.runModal() == .OK, let url = panel.url {
            bubbleImagePath = url.path
        }
    }

    func resetBubbleImage() {
        bubbleImagePath = ""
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
        return focused?.path ?? "\(text(.scanned)) \(scopedItems.count) \(text(.folders))"
    }

    var scopeTitle: String {
        guard let selectedRootID,
              let root = roots.first(where: { $0.id == selectedRootID })
        else {
            return text(.allWorkspaces)
        }
        return root.url.lastPathComponent.isEmpty ? root.url.path : root.url.lastPathComponent
    }

    var baseFontSize: CGFloat {
        CGFloat(fontSize)
    }

    func font(_ sizeOffset: CGFloat = 0, weight: Font.Weight = .regular) -> Font {
        let size = baseFontSize + sizeOffset
        if fontName == "System" {
            return .system(size: size, weight: weight)
        }
        return .custom(fontName, size: size).weight(weight)
    }

    var availableFontNames: [String] {
        ["System"] + NSFontManager.shared.availableFontFamilies.sorted {
            $0.localizedStandardCompare($1) == .orderedAscending
        }
    }

    func text(_ key: AppTextKey) -> String {
        switch (language, key) {
        case (.chinese, .allWorkspaces): "全部工作空间"
        case (.english, .allWorkspaces): "All Workspaces"
        case (.chinese, .searchPlaceholder): "搜索名称或路径"
        case (.english, .searchPlaceholder): "Search name or path"
        case (.chinese, .refresh): "刷新"
        case (.english, .refresh): "Refresh"
        case (.chinese, .settings): "配置"
        case (.english, .settings): "Settings"
        case (.chinese, .sort): "排序"
        case (.english, .sort): "Sort"
        case (.chinese, .clearSearch): "清空搜索"
        case (.english, .clearSearch): "Clear Search"
        case (.chinese, .openRoot): "打开根目录"
        case (.english, .openRoot): "Open Root"
        case (.chinese, .rootDirectory): "根目录"
        case (.english, .rootDirectory): "Root"
        case (.chinese, .noMatchingFolders): "没有匹配的文件夹"
        case (.english, .noMatchingFolders): "No matching folders"
        case (.chinese, .pin): "置顶"
        case (.english, .pin): "Pin"
        case (.chinese, .unpin): "取消置顶"
        case (.english, .unpin): "Unpin"
        case (.chinese, .hide): "隐藏"
        case (.english, .hide): "Hide"
        case (.chinese, .restore): "恢复"
        case (.english, .restore): "Restore"
        case (.chinese, .openInFinder): "Finder 打开"
        case (.english, .openInFinder): "Open in Finder"
        case (.chinese, .pinned): "置顶"
        case (.english, .pinned): "Pinned"
        case (.chinese, .quit): "退出"
        case (.english, .quit): "Quit"
        case (.chinese, .folders): "文件夹"
        case (.english, .folders): "folders"
        case (.chinese, .groups): "组"
        case (.english, .groups): "groups"
        case (.chinese, .results): "结果"
        case (.english, .results): "results"
        case (.chinese, .scanned): "已扫描"
        case (.english, .scanned): "Scanned"
        case (.chinese, .folderSettings): "文件夹"
        case (.english, .folderSettings): "Folders"
        case (.chinese, .preferences): "通用"
        case (.english, .preferences): "General"
        case (.chinese, .language): "语言"
        case (.english, .language): "Language"
        case (.chinese, .appearance): "外观"
        case (.english, .appearance): "Appearance"
        case (.chinese, .font): "字体"
        case (.english, .font): "Font"
        case (.chinese, .fontSize): "字号"
        case (.english, .fontSize): "Size"
        case (.chinese, .folderColor): "文件夹颜色"
        case (.english, .folderColor): "Folder Color"
        case (.chinese, .folderIcon): "文件夹图标"
        case (.english, .folderIcon): "Folder Icon"
        case (.chinese, .defaultColor): "默认颜色"
        case (.english, .defaultColor): "Default Color"
        case (.chinese, .chooseIcon): "选择图标"
        case (.english, .chooseIcon): "Choose Icon"
        case (.chinese, .resetIcon): "恢复图标"
        case (.english, .resetIcon): "Reset Icon"
        case (.chinese, .bubbleImage): "悬浮球媒体"
        case (.english, .bubbleImage): "Bubble Media"
        case (.chinese, .bubbleSize): "悬浮球大小"
        case (.english, .bubbleSize): "Bubble Size"
        case (.chinese, .chooseImage): "选择媒体"
        case (.english, .chooseImage): "Choose Media"
        case (.chinese, .resetImage): "恢复默认"
        case (.english, .resetImage): "Reset"
        case (.chinese, .hiddenFolders): "隐藏的文件夹"
        case (.english, .hiddenFolders): "Hidden"
        case (.chinese, .noHiddenFolders): "没有隐藏的文件夹"
        case (.english, .noHiddenFolders): "No hidden folders"
        case (.chinese, .addFolder): "添加文件夹"
        case (.english, .addFolder): "Add Folder"
        case (.chinese, .done): "完成"
        case (.english, .done): "Done"
        case (.chinese, .close): "关闭"
        case (.english, .close): "Close"
        case (.chinese, .expand): "展开文件夹"
        case (.english, .expand): "Expand"
        case (.chinese, .collapse): "收起"
        case (.english, .collapse): "Collapse"
        case (.chinese, .remove): "移除"
        case (.english, .remove): "Remove"
        case (.chinese, .depth): "深度"
        case (.english, .depth): "Depth"
        }
    }

    func isSelected(_ item: FolderTreeItem) -> Bool {
        selectedURL == item.node.url
    }

    func usage(for item: FolderTreeItem) -> FolderUsage {
        usageByPath[item.node.url.path, default: .empty]
    }

    var hiddenFolderPaths: [String] {
        hiddenPaths.sorted {
            $0.localizedStandardCompare($1) == .orderedAscending
        }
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
                FolderRoot(url: fileManager.homeDirectoryForCurrentUser.appendingPathComponent("Desktop"), maxDepth: 1)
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

    private func loadHiddenPaths() {
        let saved = UserDefaults.standard.stringArray(forKey: hiddenPathsDefaultsKey) ?? []
        hiddenPaths = Set(saved)
    }

    private func saveHiddenPaths() {
        UserDefaults.standard.set(Array(hiddenPaths).sorted(), forKey: hiddenPathsDefaultsKey)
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

    private func loadPreferences() {
        if let rawLanguage = UserDefaults.standard.string(forKey: languageDefaultsKey),
           let savedLanguage = AppLanguage(rawValue: rawLanguage) {
            language = savedLanguage
        }
        if let rawAppearance = UserDefaults.standard.string(forKey: appearanceDefaultsKey),
           let savedAppearance = AppAppearance(rawValue: rawAppearance) {
            appearance = savedAppearance
        }
        if let rawFontFamily = UserDefaults.standard.string(forKey: fontFamilyDefaultsKey),
           let savedFontFamily = AppFontFamily(rawValue: rawFontFamily) {
            fontFamily = savedFontFamily
        }
        if let savedFontName = UserDefaults.standard.string(forKey: fontNameDefaultsKey),
           availableFontNames.contains(savedFontName) {
            fontName = savedFontName
        }
        if let rawFolderColor = UserDefaults.standard.string(forKey: folderColorDefaultsKey),
           let savedFolderColor = FolderColorChoice(rawValue: rawFolderColor) {
            folderColor = savedFolderColor
        }
        bubbleImagePath = UserDefaults.standard.string(forKey: bubbleImageDefaultsKey) ?? ""

        let savedBubbleSize = UserDefaults.standard.double(forKey: bubbleSizeDefaultsKey)
        if savedBubbleSize > 0 {
            bubbleSize = nearestBubbleSize(to: savedBubbleSize)
        }

        let savedFontSize = UserDefaults.standard.double(forKey: fontSizeDefaultsKey)
        if savedFontSize > 0 {
            fontSize = min(max(savedFontSize, 12), 16)
        }
    }

    private func savePreferences() {
        UserDefaults.standard.set(language.rawValue, forKey: languageDefaultsKey)
        UserDefaults.standard.set(appearance.rawValue, forKey: appearanceDefaultsKey)
        UserDefaults.standard.set(fontFamily.rawValue, forKey: fontFamilyDefaultsKey)
        UserDefaults.standard.set(fontName, forKey: fontNameDefaultsKey)
        UserDefaults.standard.set(folderColor.rawValue, forKey: folderColorDefaultsKey)
        UserDefaults.standard.set(bubbleImagePath, forKey: bubbleImageDefaultsKey)
        UserDefaults.standard.set(bubbleSize, forKey: bubbleSizeDefaultsKey)
        UserDefaults.standard.set(fontSize, forKey: fontSizeDefaultsKey)
    }

    private var bubbleMediaContentTypes: [UTType] {
        var types: [UTType] = [.image, .movie]
        if let iconType = UTType(filenameExtension: "icns") {
            types.append(iconType)
        }
        return types
    }

    private var folderIconContentTypes: [UTType] {
        var types: [UTType] = [.image]
        if let iconType = UTType(filenameExtension: "icns") {
            types.append(iconType)
        }
        return types
    }

    private func nearestBubbleSize(to value: Double) -> Double {
        [16.0, 24.0, 32.0, 48.0, 96.0].min {
            abs($0 - value) < abs($1 - value)
        } ?? 32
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
            return visibleItems.filter { !isHidden($0.node.url) }
        }
        return visibleItems.filter { contains(url: $0.node.url, in: root.url) && !isHidden($0.node.url) }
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

    private func isHidden(_ url: URL) -> Bool {
        hiddenPaths.contains { hiddenPath in
            let path = url.standardizedFileURL.path
            return path == hiddenPath || path.hasPrefix(hiddenPath + "/")
        }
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
        .prefix(50)
        .map { $0 }
    }

    private func displayName(for url: URL) -> String {
        let name = (try? url.resourceValues(forKeys: [.localizedNameKey]).localizedName) ?? url.lastPathComponent
        return name.isEmpty ? url.path : name
    }
}
