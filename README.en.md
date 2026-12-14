<p align="center">
  <img src="docs/orbit.png" width="104" alt="">
</p>

<h1 align="center">Orbit</h1>

<p align="center">See what takes up space on your Mac, one ring at a time.</p>

<p align="center">
  <a href="docs/Orbit.zip?raw=true"><strong>Download for Mac ↓</strong></a>　·　
  <a href="#quick-start">Quick start</a>　·　
  <a href="#build-from-source">Build from source</a>　·　
  <a href="README.md">简体中文</a>
</p>

![Orbit in Studio, with a sunburst chart and a list of folders ranked by disk usage](Preview/A-Studio.png)

<p align="center">
  <a href="Preview/A-Copper.png">Copper</a>　·　
  <a href="Preview/A-Studio.png">Studio</a>　·　
  <a href="Preview/Website.png">Website preview</a>
</p>

## What you can do

**Follow the biggest segments.** Each ring represents another level of folders. Wider segments take up more space. Hover to see a path and size, then click to go deeper. The chart and the list highlight matching items together.

**Find files across folders.** Switch to All Files to see everything beneath the current folder, largest first. Combine a name search with filters for file type and modification date.

**Review before you remove.** Add items to a list with the plus button. Check their full paths, then confirm. Orbit rechecks file identities and folder contents before moving items to the Mac Trash.

## Quick start

Orbit runs on **macOS 11 or later** on Apple Silicon and Intel Macs. The interface is in Simplified Chinese. The download is ad hoc signed and has not been notarized by Apple. You can also [build from source](#build-from-source).

| Choose a location | Follow the scan |
| :--- | :--- |
| ![Scan the startup disk, home folder, Applications or a custom folder](Preview/Start.png) | ![Scan progress, current path and file and folder counts](Preview/Scan.png) |

Try finding the largest videos in Downloads that you haven't edited in over a year.

1. Drag Downloads into Orbit. When the scan finishes, choose **所有文件** (All Files).
2. Press <kbd>⌘</kbd> <kbd>F</kbd>. Select **视频** (Video) and **超过 1 年** (Older than a year).
3. Click a file to reveal it in Finder. Add unwanted files with **+**, then choose **查看并清理** (Review and Clean Up).

> [!NOTE]
> Date filters use the last modification time. Filters change the list while the chart keeps the whole folder in view.

### Keyboard shortcuts

| Shortcut | Action |
| :--- | :--- |
| <kbd>⌘</kbd> <kbd>O</kbd> | Choose a location |
| <kbd>⌘</kbd> <kbd>F</kbd> | Show or hide search and filters |
| <kbd>⌘</kbd> <kbd>←</kbd> | Go up one level, just like clicking the center of the chart |
| <kbd>⌘</kbd> <kbd>R</kbd> | Rescan and clear the cleanup list |
| <kbd>Esc</kbd> | Stop scanning |
| <kbd>⌘</kbd> <kbd>,</kbd> | Open Settings to switch between Copper and Studio |

## Scanning and cleanup

<details>
<summary><strong>Does Orbit need Full Disk Access?</strong></summary>

Scans run locally. You can scan folders you already have permission to read. If you need to include protected locations, the start screen explains how to grant Full Disk Access. The results show how many items Orbit skipped.

</details>

<details>
<summary><strong>Why might the totals differ from macOS?</strong></summary>

Orbit counts allocated disk blocks, counts hard links once, and skips symbolic links and unreadable items. APFS snapshots and shared blocks can change how much space you actually recover. Progress tracks completed directory branches, so it may advance unevenly.

</details>

<details>
<summary><strong>What happens when I confirm cleanup?</strong></summary>

Selected folders move to the Trash with their contents. Orbit checks the whole batch, then rechecks each item before moving it. If a file was replaced, a folder changed or an item cannot be verified, cleanup stops. Earlier moves are not rolled back. Avoid cleaning folders that other apps are writing to.

Orbit never empties the Trash.

</details>

## Build from source

On a Mac with Xcode 26 or later, run these commands from the repository root.

```sh
sh build.sh test
open Orbit.app
```

The script runs checks on temporary files, builds a universal app and verifies its local signature.

[Interface](App) · [Scanner](Core) · [Tests](Tests) · [Icon source](Design/Icon/orbit.icon) · [Interactive website](docs)

---

Issues and pull requests are welcome. Please hide usernames and private paths in screenshots.

[LICENSE](LICENSE) · © 2026 richardjorne
