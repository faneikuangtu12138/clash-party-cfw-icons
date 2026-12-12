# Clash Party

基于 [Clash Party v2.0.5](https://github.com/mihomo-party-org/clash-party/tree/v2.0.5) 的个人定制版本。

![图标预览](images/classic-cfw-preview.png)

| 状态                                 | 图标       |
| ------------------------------------ | ---------- |
| 程序、桌面快捷方式、任务栏、代理关闭 | 原版深蓝色 |
| 规则代理、直连，仅系统代理开启       | 绿色       |
| 全局代理、TUN、系统代理与 TUN 双开   | 橙色       |

图标全部使用透明背景，保留原版小猫的光感、渐变、轮廓和白色五官。界面左上角为 32×32 像素，程序及托盘图标裁掉多余留白，并提供多种 ICO 尺寸。TUN 的橙色优先于规则和直连模式。关闭状态按系统代理与 TUN 开关判断，不代表节点连通性。

## 在另一台电脑上使用

打开本仓库的 [Releases](https://github.com/faneikuangtu12138/clash-party-cfw-icons/releases/latest)，下载 Windows x64 的 `setup.exe` 安装包或 `portable.7z` 便携包。安装版升级时，退出旧版后运行新版安装器并选择原来的安装目录。便携版用户可解压新版到新目录，再将旧版的 `data` 目录复制过去。图标和配色已编入程序，无需另外修改 EXE 或 app.asar。

仓库保存的是图标和软件默认行为。个人订阅、节点、密码和代理配置仍由用户自行导入；软件内可用原有导出、导入或备份功能迁移。

## Arch Linux x86_64

在 Releases 下载 `clash-party-cfw-icons-bin-*.pkg.tar.zst`，然后安装预编译包：

```bash
sudo pacman -U ./clash-party-cfw-icons-bin-*.pkg.tar.zst
```

也可使用 `yay -U ./clash-party-cfw-icons-bin-*.pkg.tar.zst`。新版沿用旧版定制包的包名，可以直接升级。

也可以下载同一 Release 的 `clash-party-cfw-icons-bin-PKGBUILD.tar.gz`，解压后运行：

```bash
mkdir -p pkgbuild
tar -xzf clash-party-cfw-icons-bin-PKGBUILD.tar.gz -C ./pkgbuild
yay -Bi ./pkgbuild
```

`PKGBUILD` 下载已编译程序并验证 SHA-256，只在本机封包，不需要编译 Electron 或安装 Node.js。启动命令为 `clash-party`，桌面菜单名称为 Clash Party。包声明了与原版 Clash Party / Mihomo Party 的冲突，由 pacman 提示处理替换。

本定制包尚未发布到 AUR，因此 `yay -S clash-party-cfw-icons-bin` 暂不可用；发布到 AUR 需要单独的 AUR 账号和 SSH 密钥，GitHub 账号不能代替。Linux 的更新由 pacman / PKGBUILD 管理。

### Arch 更新与虚拟网卡

本版在 pacman 替换或移除 TUN 模块前，检查并尝试加载当前内核的 `tun` 驱动。已加载时直接跳过，遵循模块黑名单。失败不会中止系统更新。它不会自动打开代理、修改 GNOME 网络配置或启用 TUN。卸载包时会一并移除钩子。

如果安装本版前已经更新过 Linux 内核，旧模块可能已被移除。请重启进入新内核再打开虚拟网卡。以后升级内核后也建议重启。若仍报错，请保留提示中的原始错误，并在终端查看以下信息。

```sh
uname -r
ls -ld "/usr/lib/modules/$(uname -r)/kernel" /sys/class/misc/tun /dev/net/tun
pacman -Qkk clash-party-cfw-icons-bin
findmnt -no OPTIONS -T /opt/clash-party
```

[本次版本差异与 TUN 交叉测试](docs/arch-tun-2.0.5.md)

## Fedora Linux x86_64

当前更新提供 Windows 和 Arch Linux 安装包。Fedora 可从 [v2.0.3-cfw.1](https://github.com/faneikuangtu12138/clash-party-cfw-icons/releases/tag/v2.0.3-cfw.1) 下载已验证的 RPM，在文件所在目录打开终端：

```bash
sudo dnf install ./clash-party-linux-2.0.3-cfw.1-x86_64.rpm
```

DNF 会从已配置的 Fedora 软件源自动安装所需依赖。安装后在应用菜单打开 **Clash Party**，或运行 `clash-party`。软件包名为 `clash-party-cfw-icons-bin`，与原版 Clash Party / Mihomo Party 冲突；如已安装原版，需要先通过包管理器处理替换。个人订阅和配置通过软件导入。

下载同名 `.rpm.sha256` 文件可在安装前校验：

```bash
sha256sum -c clash-party-linux-2.0.3-cfw.1-x86_64.rpm.sha256
```

后续版本下载新 RPM 后再次运行 `sudo dnf install ./新文件名.rpm`。卸载程序使用 `sudo dnf remove clash-party-cfw-icons-bin`。此安装方式适用于 Fedora Workstation / KDE 等使用 DNF 的常规 Fedora 系统。

RPM 由 Fedora RPM CFW build 流程生成，在 Fedora 44 容器中验证依赖安装、图标、动态库、程序与内核启动以及卸载。容器验证不包含完整桌面环境的托盘交互。

## 从源码构建

需要 Git、Node.js 22+ 和 package.json 指定版本的 pnpm，在 Windows PowerShell 中执行：

```powershell
git clone https://github.com/faneikuangtu12138/clash-party-cfw-icons.git
cd clash-party-cfw-icons
pnpm install --frozen-lockfile
pnpm run review
pnpm test
pnpm build:win --x64
node scripts/cfw-release.mjs
```

安装与构建过程中会从上游下载 Electron、Mihomo 内核、Geo 数据、Sub-Store 和 Windows 辅助工具。安装包和便携包生成在 `dist` 中，附带 SHA-256 校验文件。

## 自动构建与更新

推送 `v*-cfw.*` 标签会通过 GitHub Actions 校验代码、构建 Windows x64 安装包与便携包，并发布 Release。也可以在 Actions 页面手动运行 Windows CFW build 流程；手动构建提供构建产物下载。

Arch Linux CFW build 流程同时响应这些标签，在 Linux 上构建 x64 程序，再在 Arch Linux 容器中使用 makepkg 生成 `.pkg.tar.zst`，验证包安装、动态库和程序启动，并上传二进制包及带校验值的 PKGBUILD。手动运行时勾选 publish，可以向 package.json 对应的 Release 添加 Arch 产物。

Fedora RPM CFW build 流程也响应相同标签，构建并验证 x86_64 RPM 后添加到 Release；手动运行时同样可以勾选 publish。

本定制版的软件更新源指向本仓库，避免更新回官方版本后丢失图标。未来更新时，先合并上游源码，保留本版图标及状态映射，再修改 package.json 的版本并发布新标签。

## 来源

保留 Clash Party 的 GPL-3.0 许可证及上游版权说明。原始 CFW 小猫图片来自 [lantongxue/clash_for_windows_pkg](https://github.com/lantongxue/clash_for_windows_pkg/blob/main/clash_for_windows/opt/clash_for_windows/icon_256.png)。本次颜色变体通过 SVG 色彩矩阵保留原图的明暗层次，SVG 源文件位于 `images/classic-cfw-*.svg`。
