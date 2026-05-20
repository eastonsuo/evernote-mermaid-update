# evernote-mermaid-patch

把 **印象笔记 Mac 客户端**（Evernote 中国版）打包的 mermaid 8.14.0 替换成 mermaid v11，让 `mindmap` / `timeline` / `architecture-beta` / `quadrantChart` / `sankey` 等新图种能在 markdown 笔记里正常渲染。

> 印象笔记的 markdown bundle 多年没更新（`MARKDOWN_VERSION=V1.0.138` 在最新 9.8.3 和老版本完全一致），自带的 mermaid 8.14.0 不识别 2022 年之后的语法。本仓库通过运行时 hook `codeBlockManager.setReplacer("mermaid", ...)` 接管 mermaid 代码块的渲染，原 bundle 不动。

## 适用环境

- macOS（Apple Silicon / Intel）
- 印象笔记 Mac 客户端（bundle id `com.yinxiang.Mac`），路径必须是 `/Applications/印象笔记.app/`
- macOS 13+ 可能需要给终端开「App 管理」权限才能写入 `.app` 内部；macOS 26 上脚本走 Finder 兜底，无需该权限

## 安装

```bash
git clone https://github.com/<你>/evernote-mermaid-patch.git
cd evernote-mermaid-patch
./install.sh
```

**完全退出印象笔记**（⌘Q + 在活动监视器里确认 `Evernote` / `EvernoteHelper` 进程都不在了）后再重启客户端。打开任意 markdown 笔记，右下角应出现绿色角标 `mermaid v11.x (N cbm)`，表示 patch 已生效。

## 它做了什么

往 `/Applications/印象笔记.app/Contents/Resources/common-markdown-mac/` 加 3 个东西：

| 文件 | 作用 |
|---|---|
| `mermaid.min.js` | mermaid v11 UMD，仓库里自带，3.3 MB |
| `mermaid-patch.js` | hook 脚本，等 `window.EN` 与 `window.mermaid` 就绪后，monkey-patch `codeBlockManager.setReplacer("mermaid", ...)` 永远走 v11 |
| `index.html` / `index_darkmode.html` | 加 3 个 `<script>` 标签，在 `main.min.js` 之前加载 mermaid v11，之后加载 patch 脚本 |

原 HTML 备份为 `index.html.bak` / `index_darkmode.html.bak`。原 bundle `main.min.js` 完全没动。

## 卸载

```bash
./uninstall.sh           # 恢复 index.html 到原版，删掉注入的 mermaid v11 与 patch；保留 .bak
./uninstall.sh --purge   # 同上，并连 .bak 也删掉
```

## 客户端升级之后

印象笔记整包升级会把整个 `common-markdown-mac/` 目录覆盖，patch 会丢。重跑 `./install.sh` 即可。

## 诊断

`mermaid-patch.js` 右下角永远有一个状态角标，**点击它**会弹出黑底绿字的诊断面板：

| 角标 | 含义 |
|---|---|
| 绿 `mermaid v11.x (N cbm)` | 成功，N 是命中的 codeBlockManager 数 |
| 灰 `waiting for mermaid lib` | mermaid.min.js 没加载，多半是 HTML 没改对 |
| 灰 `waiting for codeBlockManager` | 没找到 Toast UI Editor 的 codeBlockManager（客户端结构可能变了）|
| 红 `mermaid.initialize threw` | mermaid v11 初始化抛错 |
| 红 `gave up after 15s` | 15 秒内 `window.EN` / `window.mermaid` 都没就绪 |

点开面板能看到 `window.EN` 当前的结构（构造器、own keys、`.editor` 是什么等），方便客户端结构改了之后定位新路径。

## macOS 26（Tahoe）相关

macOS 26 的「App 管理」保护对 `/Applications/印象笔记.app/` 即使用 `sudo` 也会报 `Operation not permitted`。`install.sh` 检测到普通 `cp` 写失败时会自动改走 Finder（osascript），系统级 Finder 有 `.app` 写权限，因此无需任何手动权限配置。

## License

MIT
