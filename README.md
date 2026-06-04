# evernote-mermaid-update

印象笔记（Evernote 中国版）Mac 客户端的 markdown 渲染补丁集。

每个子目录是一个**独立功能补丁**，自带 `install.sh` / `uninstall.sh` / README。两个补丁互不依赖，可以任选安装、任选卸载。

## 适用环境

- macOS（Apple Silicon / Intel）
- 印象笔记 Mac 客户端（bundle id `com.yinxiang.Mac`），路径必须是 `/Applications/印象笔记.app/`
- macOS 13+ 需要给终端（iTerm / Terminal / 等）开「应用程序管理」权限才能写入 `.app` 内部。脚本检测到普通 `cp` 失败时会自动回退到 Finder（osascript），无需 sudo

## 包含哪些补丁

| 目录 | 一句话 |
|---|---|
| [`mermaid-core-update/`](./mermaid-core-update/) | 把客户端打包的 mermaid 8.14.0 换成 mermaid v11，让 mindmap / timeline / architecture-beta 等新图种能用 |
| [`md-toc-link-bug-fix/`](./md-toc-link-bug-fix/) | 修 `[toc]` 标题点击弹「未设定用来打开 URL 的应用程序」对话框的 bug |

各补丁的工作原理、改了哪些文件、诊断角标怎么读，详见子目录的 README。

## 快速上手

```bash
git clone https://github.com/eastonsuo/evernote-mermaid-update.git
cd evernote-mermaid-update

# 想装哪个就 cd 进去跑
cd mermaid-core-update    && ./install.sh && cd ..
cd md-toc-link-bug-fix    && ./install.sh && cd ..

# 安装完一定 ⌘Q 印象笔记并在活动监视器里确认进程没了，再重启
```

## 卸载

```bash
cd mermaid-core-update && ./uninstall.sh && cd ..
cd md-toc-link-bug-fix && ./uninstall.sh && cd ..

# 想彻底清掉（含 .bak），最后一个卸载的补丁加 --purge：
cd md-toc-link-bug-fix && ./uninstall.sh --purge && cd ..
```

`.bak` 是公用的（`index.html.bak` / `index_darkmode.html.bak`），两个补丁共享。`--purge` 只在所有补丁都卸完之后再用，否则会让剩下的补丁失去回退底版。

## 客户端升级之后

印象笔记整包升级会把 `Resources/common-markdown-mac/` 目录覆盖，所有补丁文件都会丢。重跑你装过的那几个 `install.sh` 就行。

## macOS 26（Tahoe）说明

macOS 26 给整个 `.app` 加了 `com.apple.provenance` 标记，写入会被 App Management 防护拦住，即使 `sudo` 也是 `Operation not permitted`。需要在「**系统设置 → 隐私与安全性 → 应用程序管理**」里把你正在用的终端 app（如 iTerm）加入并打开开关。第一次开了之后下次客户端再升级不用再动。

## License

MIT
