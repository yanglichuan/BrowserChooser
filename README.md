# 浏览器切换 · BrowserChooser

在一个小窗口里查看和更改 Mac 的默认浏览器。选中目标浏览器，点击 **设为默认浏览器**，按 macOS 提示确认即可。关闭窗口后应用会退出，设置仍然生效。

## 界面预览

| 浅色模式 | 深色模式 |
| :---: | :---: |
| ![浅色模式下的默认浏览器选择窗口](docs/light.png) | ![深色模式下的默认浏览器选择窗口](docs/dark.png) |

## 从源码安装

需要 macOS 14 或更高版本，以及 Xcode 或 Xcode 命令行工具。可用 `xcode-select --install` 安装命令行工具。项目使用 Swift 和 AppKit，无第三方依赖。

```bash
git clone https://github.com/yanglichuan/BrowserChooser.git
cd BrowserChooser
./scripts/build.sh
open "build/浏览器切换.app"
```

要长期使用，在 Finder 中打开 `build` 文件夹，将「浏览器切换.app」拖到「应用程序」。脚本为当前 Mac 的处理器架构编译应用，并在本机签名。

## 如何切换

1. 查看窗口顶部的当前浏览器。如果 HTTP 和 HTTPS 的默认应用不同，窗口会分别显示两项。
2. 从下拉列表选择浏览器。如果列表里没有它，点击 **选择其他应用…**，选择已安装的浏览器。
3. 点击 **设为默认浏览器**，按系统提示确认。应用会重新读取两项设置，只有两项都匹配才会显示成功。

要切回原来的浏览器，重复以上步骤即可。更改仅涉及 HTTP 和 HTTPS 链接，不修改本地 HTML 文件的打开方式。

## 常见问题

**为什么按钮是灰色的？** 如果选中的浏览器已负责两种链接，无需再次设置。等待系统确认时按钮也会暂时停用。

**为什么找不到某个浏览器？** 应用会按名称筛选常见浏览器。手动选择时，目标应用需要向 macOS 注册 HTTP 和 HTTPS 两种链接。新安装的浏览器可以先打开一次，再重启本工具。

**提示切换未完成怎么办？** 查看窗口顶部的实际设置。若只完成了一项，可再次选择同一个浏览器重试，或在「系统设置」中搜索「默认网页浏览器」。

## 开发与验证

```bash
# 构建后只读检查。依次输出候选列表以及 HTTPS、HTTP 的默认应用
"build/浏览器切换.app/Contents/MacOS/BrowserChooser" --check

# 从原生窗口视图生成两种外观的 PNG，写入 docs/
./scripts/build.sh --screenshots
```

浏览器识别与切换逻辑见 [Sources/main.swift](Sources/main.swift)。应用通过系统 NSWorkspace 接口查询链接关联，无需访问示例网址，也不读取浏览历史。截图会显示本机浏览器名称，提交前请检查。
