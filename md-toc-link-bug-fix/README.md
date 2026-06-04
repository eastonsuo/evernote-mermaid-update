# md-toc-link-bug-fix

修印象笔记 Mac 客户端 `[toc]` 链接点击时弹「未设定用来打开 URL 的应用程序」对话框的 bug。

## 现象

在 markdown 笔记里写 `[toc]`，渲染出来的目录每条标题是可点击的。点击后印象笔记弹出一个 Finder 风格的对话框：

> 未设定用来打开 URL `javascript:%20document.getElementById('nanoagent-%2525E8%2525AE%2525BE%2525E8%2525AE%2525A1...').scrollIntoView();` 的应用程序。
>
> 在 App Store 搜索可以打开此文稿的应用程序，或者选取电脑上的现有应用程序。

## 根因

两个 bug 叠在一起：

1. **印象笔记的 TOC 实现用 `javascript:` 链接**：每条 TOC 项的 `href` 是 `javascript:document.getElementById('...').scrollIntoView();`。
2. **WKWebView 把 `javascript:` URL 抛给 NSWorkspace 当外部 URL 处理**：webview 不在 inline 上下文里执行那段 JS，而是把它当一个普通 URL 交给系统询问"用什么 app 打开"。系统不认 `javascript:` scheme，就弹了那个搜 App Store 对话框。
3. **ID 还被多重 URL 编码**：链接里的目标 ID（比如 `nanoagent-设计文档`）经过了 3 次 URL 编码（每次 `%` 都被再编码成 `%25`），变成 `nanoagent-%2525E8%2525AE%2525BE...`。就算 JS 真执行了，`getElementById` 也找不到对应的 DOM 元素。

## 做了什么

只加 1 个文件，改 2 个 HTML：

| 文件 | 作用 |
|---|---|
| `toc-patch.js` | 在 `document` 上 capture 阶段挂 click 监听：识别 `<a href="javascript:...">` 点击 → `preventDefault` 阻止 WKWebView 走 NSWorkspace → 从 href 抠出 `getElementById('X').scrollIntoView()` 模式 → 对 X 多轮 `decodeURIComponent` 直到能命中 DOM 节点 → 手动 `scrollIntoView` |
| `index.html` / `index_darkmode.html`（改） | 加 1 个 `<script src="./toc-patch.js">`，紧跟在 `main.min.js`（或 `mermaid-patch.js`，如果两个 patch 都装）之后 |

原 HTML 备份为 `index.html.bak` / `index_darkmode.html.bak`。原 bundle `main.min.js` 完全没动。

跟 [mermaid-core-update](../mermaid-core-update/) **完全独立**，两个 patch 可以任意单独安装、单独卸载，install 脚本会检测对方的存在自动放对位置。

## 安装 / 卸载

```bash
./install.sh             # 安装
./uninstall.sh           # 卸载，保留 .bak
./uninstall.sh --purge   # 卸载，同时删除 .bak（注意：其他 patch 也可能依赖这些 .bak）
```

安装完**完全退出印象笔记**（⌘Q + 活动监视器确认无残留），再启动。打开任意有 `[toc]` 的笔记，点 TOC 里的标题，应该直接平滑滚动到对应小节，不再弹对话框。

## 客户端升级之后

印象笔记整包升级会把 `common-markdown-mac/` 整个目录覆盖，patch 会丢。重跑 `./install.sh` 即可。
