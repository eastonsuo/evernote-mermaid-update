# mermaid-core-update

把印象笔记 Mac 客户端打包的 **mermaid 8.14.0** 替换为 **mermaid v11**。

让 `mindmap` / `timeline` / `architecture-beta` / `quadrantChart` / `sankey` / `xychart` / `packet-beta` / `block-beta` 等新图种能在 markdown 笔记的 ` ```mermaid ` 代码块里渲染出来。

## 为什么需要

印象笔记的 markdown bundle 多年没动，`MARKDOWN_VERSION=V1.0.138` 在最新 9.8.3 与几年前的版本里完全一致，自带的 mermaid 8.14.0 (~2021 年) 不识别后来加入的图种，写新语法会渲染成「Syntax error in graph」。

## 做了什么

不动客户端原 bundle `main.min.js`，往 `/Applications/印象笔记.app/Contents/Resources/common-markdown-mac/` 加 2 个文件并改 2 个 HTML：

| 文件 | 作用 |
|---|---|
| `mermaid.min.js` | mermaid v11 UMD，3.3 MB |
| `mermaid-patch.js` | hook 脚本：等 `window.EN` 与 `window.mermaid` 就绪，monkey-patch `codeBlockManager.setReplacer("mermaid", ...)`，强制 mermaid 代码块走 v11 渲染 |
| `index.html` / `index_darkmode.html`（改） | 在 `main.min.js` 之前加 `<script src="./mermaid.min.js">`，之后加 `<script src="./mermaid-patch.js">` |

原 HTML 备份为 `index.html.bak` / `index_darkmode.html.bak`。

## 安装 / 卸载

```bash
./install.sh             # 安装或重新打 patch
./uninstall.sh           # 卸载，保留 .bak
./uninstall.sh --purge   # 卸载，同时删除 .bak（注意：其他 patch 也可能依赖这些 .bak）
```

安装完**完全退出印象笔记**（⌘Q + 活动监视器确认无残留），再启动。打开任意 markdown 笔记，右下角应出现**绿色角标** `mermaid v11.x (N cbm)`。

## 诊断角标

`mermaid-patch.js` 在右下角维护一个状态角标，点击它能弹出黑底绿字诊断面板：

| 角标 | 含义 |
|---|---|
| 绿 `mermaid v11.x (N cbm)` | 成功，N 是命中的 codeBlockManager 数 |
| 灰 `waiting for mermaid lib` | mermaid.min.js 没加载，多半是 HTML 没改对 |
| 灰 `waiting for codeBlockManager` | 没找到 Toast UI Editor 的 codeBlockManager（客户端结构可能变了） |
| 红 `mermaid.initialize threw` | mermaid v11 初始化抛错 |
| 红 `gave up after 15s` | 15 秒内 `window.EN` / `window.mermaid` 都没就绪 |

点开面板能看到 `window.EN` 当前的结构（构造器、own keys、`.editor` 是什么等），方便客户端结构改了之后定位新路径。

## 客户端升级之后

印象笔记整包升级会把 `common-markdown-mac/` 整个目录覆盖，patch 会丢。重跑 `./install.sh` 即可。
