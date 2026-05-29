<p align="center">
  <img src="Resources/logo.png" alt="Iwa" width="160" />
</p>

<h1 align="center">Iwa</h1>

<p align="center">
  一个常驻在屏幕角落的 macOS 悬浮球文件夹启动器。<br/>
  A floating-bubble folder launcher for macOS.
</p>

---

## 简介 / Overview

**Iwa** 是一个轻量的 macOS 菜单栏（无 Dock 图标）小工具：屏幕上始终有一个悬浮球，点击即可展开一个磨砂玻璃面板，把你常用的文件夹以卡片网格的形式快速呈现，点一下就在 Finder 中打开。面板会**根据文件夹数量自适应大小**，并支持搜索、排序、置顶、隐藏、自定义颜色与图标。

## ✨ 功能 / Features

- 🫧 **悬浮球** — 常驻屏幕、可拖动；默认使用 App Logo，外圈带流光动效；也可换成自定义图片或视频。
- 🗂 **文件夹网格** — 按根目录分组，磨砂玻璃磁贴 + 渐变色图标芯片，悬停抬升、同色辉光。
- 📐 **自适应窗口** — 面板宽高随展示的文件夹数量自动计算，内容变化时平滑缩放。
- 🔍 **搜索** — 按名称或路径实时过滤。
- ↕️ **排序** — 常用 / 最近 / 名称三种模式。
- 📌 **置顶 & 隐藏** — 右键置顶常用文件夹，或隐藏不想看到的目录。
- 🎨 **个性化** — 自定义文件夹颜色与图标、悬浮球大小、媒体素材。
- ⚙️ **通用设置** — 分组卡片式设置页：语言、外观（跟随系统 / 亮 / 暗）、字体与字号。
- 🌐 **双语** — 中文 / English 一键切换。

## 🖥 环境要求 / Requirements

- macOS 14 (Sonoma) 及以上
- Swift 6 / Xcode 16 工具链

## 🚀 构建与运行 / Build & Run

开发调试：

```bash
swift run
```

打包成 `.app`（输出到 `dist/Iwa.app`）：

```bash
./Scripts/package-app.sh
open dist/Iwa.app
```

## 🎮 使用 / Usage

1. 启动后屏幕左上角出现悬浮球。
2. **单击**悬浮球展开 / 收起启动器面板。
3. **单击文件夹卡片**在 Finder 中打开该目录。
4. **右键卡片**可置顶、隐藏、设置颜色 / 图标。
5. 点击工具栏的 ⚙️ 进入设置，可添加根目录、调整深度、个性化外观。
6. **右键悬浮球**可退出 App。

## 📁 项目结构 / Project Structure

```
Sources/AllList/
├── main.swift                 # 入口、NSPanel 悬浮窗
├── RootView.swift             # 悬浮球 + 展开容器、窗口尺寸控制
├── ExpandedNavigator.swift    # 启动器面板、文件夹网格、自适应布局
├── FolderNavigatorModel.swift # 数据模型、扫描、持久化、本地化
└── SettingsView.swift         # 设置页（通用 / 文件夹 / 隐藏）
Resources/                     # logo 等资源
Scripts/package-app.sh         # 打包脚本
```

## 📄 许可 / License

MIT
