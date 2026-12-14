<p align="center">
  <img src="docs/orbit.png" width="104" alt="">
</p>

<h1 align="center">Orbit</h1>

<p align="center">一张旭日图，看清 Mac 上的空间都去哪了。</p>

<p align="center">
  <a href="docs/Orbit.zip?raw=true"><strong>下载 Mac 版 ↓</strong></a>　·　
  <a href="#快速上手">快速上手</a>　·　
  <a href="#从源码构建">从源码构建</a>　·　
  <a href="README.en.md">English</a>
</p>

![Orbit 暖铜主题，左侧是磁盘占用旭日图，右侧按大小排列文件和文件夹](Preview/A-Copper.png)

<p align="center">
  <a href="Preview/A-Copper.png">暖铜</a>　·　
  <a href="Preview/A-Studio.png">Studio</a>　·　
  <a href="Preview/Website.png">网页预览</a>
</p>

## 能做什么

**沿着扇区找大文件。** 每一圈代表一层目录，扇区越宽，占用空间越多。悬停查看路径和大小，点击进入下一层。图表和右侧列表会同步高亮。

**跨文件夹筛选。** 切换到「所有文件」，把子目录里的文件放在一起，按占用从大到小排列。名称、修改日期和文件类型可以组合使用。

**先核对，再清理。** 用加号将项目加入清单，逐项检查完整路径。确认后，Orbit 会再次检查文件身份和目录内容，再将项目移入系统废纸篓。

## 快速上手

支持 **macOS 11 及以上**，适用于 Apple Silicon 和 Intel Mac。下载包采用本地签名，未经 Apple 公证。也可以[从源码构建](#从源码构建)。

| 选择扫描范围 | 查看扫描进度 |
| :--- | :--- |
| ![启动磁盘、主目录、应用程序和自定义文件夹四个入口](Preview/Start.png) | ![扫描进度、当前路径、文件及文件夹计数](Preview/Scan.png) |

第一次使用，可以从「下载」文件夹开始。比如，你想找出超过一年未修改的大视频。

1. 把「下载」文件夹拖入 Orbit，扫描完成后选择「所有文件」。
2. 按 <kbd>⌘</kbd> <kbd>F</kbd>，将类型设为「视频」，修改日期设为「超过 1 年」。
3. 点击文件，在访达中确认内容。把不再需要的文件加入「待清理」，再点「查看并清理」。

> [!NOTE]
> 日期筛选依据文件的修改时间。筛选只改变列表，旭日图仍展示当前目录的完整扫描结果。

### 常用快捷键

| 快捷键 | 操作 |
| :--- | :--- |
| <kbd>⌘</kbd> <kbd>O</kbd> | 选择扫描位置 |
| <kbd>⌘</kbd> <kbd>F</kbd> | 展开或收起搜索与筛选 |
| <kbd>⌘</kbd> <kbd>←</kbd> | 返回上一级，也可以点击圆心 |
| <kbd>⌘</kbd> <kbd>R</kbd> | 重新扫描并清空待清理清单 |
| <kbd>Esc</kbd> | 停止扫描 |
| <kbd>⌘</kbd> <kbd>,</kbd> | 在设置中切换暖铜与 Studio 主题 |

## 扫描与清理

<details>
<summary><strong>需要完全磁盘访问权限吗？</strong></summary>

扫描在本机完成。普通文件夹可以直接扫描。需要查看受保护的位置时，可从首页打开「完全磁盘访问权限」说明，自行决定是否授权。扫描结果会显示跳过的项目数量。

</details>

<details>
<summary><strong>为什么统计数字和系统显示的不同？</strong></summary>

Orbit 按文件实际分配的磁盘块统计，硬链接只计一次，跳过符号链接和无法读取的项目。APFS 共享块和快照也会影响实际可释放的空间。扫描百分比按目录分支计算，所以进度有时快、有时慢。

</details>

<details>
<summary><strong>清理时会发生什么？</strong></summary>

选中的文件夹会整体移入废纸篓。Orbit 会先检查整批项目，再逐项复核。发现文件被替换、目录内容发生变化或无法完整核验时，操作会停止。已经移入废纸篓的项目不会自动还原。请避免清理其他程序正在写入的目录。

Orbit 不会清空废纸篓。

</details>

## 从源码构建

在安装了 Xcode 26 或更新版本的 Mac 上，在项目根目录运行以下命令。

```sh
sh build.sh test
open Orbit.app
```

脚本使用临时样本运行测试，随后构建双架构应用并验证本地签名。

[界面](App) · [扫描引擎](Core) · [测试](Tests) · [图标源文件](Design/Icon/orbit.icon) · [交互网页](docs)

---

欢迎提交 Issue 或 Pull Request。分享截图前，请隐藏用户名和私人文件路径。

[LICENSE](LICENSE) · © 2026 richardjorne
