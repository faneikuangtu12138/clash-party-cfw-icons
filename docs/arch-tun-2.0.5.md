# Clash Party 2.0.5 的 Arch TUN 升级排查

2026-12-12。用户报告在 Arch GNOME 上运行 `pacman -Syu` 后，主界面的“虚拟网卡”开关报错。尚未取得真机日志。下列证据来自隔离测试，不能确认用户使用的内核版本或唯一根因。

## 结论

Arch 在更新内核包时可能移除当前运行版本的磁盘模块。如果此时 `tun` 尚未加载，打开虚拟网卡可能报 `configure tun interface: no such device`。在两个版本的 Arch 内核和两个版本的 Mihomo 上均复现。单独升级 Mihomo 没有消除这一故障。TUN 与 GNOME 系统代理开关、Mihomo 的 global 出站模式各自独立。

[上游变更](https://github.com/mihomo-party-org/clash-party/compare/v2.0.4...v2.0.5)涉及 186 个文件，简易模式合入本地配置，增加 MCP 和本地配置重载，修正受控配置优先级及权限检查。默认 TUN 仍使用 mixed、自动路由、自动检测出口、MTU 1500。两次构建使用的 Linux sysproxy 原生库 SHA-256 相同。上游 [权限修复](https://github.com/mihomo-party-org/clash-party/commit/98fb7222)会跳过对已授权内核的重复授权。

## 两次构建对照

| 组件                               | 2026-11-10               | 2026-12-12               |
| ---------------------------------- | ------------------------ | ------------------------ |
| Clash Party                        | 2.0.4-cfw.1              | 2.0.5-cfw.1              |
| Electron                           | 43.8.0                   | 43.8.11                  |
| Mihomo 稳定版                      | 1.19.33                  | 1.19.34                  |
| Mihomo Alpha                       | 478af2a                  | af0c8cd                  |
| Mihomo Smart                       | 96feb2a                  | 1348c4d                  |
| Arch linux（仓库）                 | 7.2.15.arch1-1           | 7.3.8.arch1-1            |
| linux-lts（仓库）                  | 6.18.62-1                | 6.18.67-1                |
| gnome-shell（仓库）                | 1:51.1-1                 | 1:51.2-1                 |
| networkmanager（仓库）             | 1.58.1-3                 | 1.58.1-3                 |
| kmod                               | 34.3-2                   | 34.4-1                   |
| glibc                              | 2.44+r50+g1848099f063e-1 | 2.44+r95+ga19add984c22-1 |
| glib2                              | 2.90.1-1                 | 2.90.2-1                 |
| dbus                               | 1.16.2-2                 | 1.16.6-1                 |
| systemd                            | 262.2-1                  | 262.2-1                  |
| iproute2                           | 7.3.0-1                  | 7.3.0-1                  |
| nftables                           | 1:1.1.7-3                | 1:1.1.7-3                |
| libcap                             | 2.78-1                   | 2.78-1                   |
| dconf 和 gsettings-desktop-schemas | 51.0-1                   | 51.0-1                   |

程序版本取自构建记录。标有“仓库”的版本来自旧 Arch 环境保留的 pacman 同步数据库和本次刷新后的数据库，其余系统包取自该环境及其升级副本。没有在真机读取配置。

## 测试与修复

[测试日志摘录](arch-tun-2.0.5.txt) 中 old 和 new 分别对应两个稳定版 Mihomo。QEMU 启动 Arch 原版内核，隔离网络仅设 dummy0 和回环，使用 global、mixed、自动路由和自动出口检测。以网卡实际出现及监听日志判定成功。虚拟机内模拟模块树被替换，未在宿主系统卸载模块。

| 场景                                  | 7.2.15 + old | 7.2.15 + new | 7.3.8 + old | 7.3.8 + new |
| ------------------------------------- | ------------ | ------------ | ----------- | ----------- |
| baseline，已加载驱动                  | 成功         | 成功         | 成功        | 成功        |
| missing，未加载且旧模块树不可用       | 失败         | 失败         | 失败        | 失败        |
| preload，用包内脚本预加载后移走模块树 | 成功         | 成功         | 成功        | 成功        |

[PKGBUILD](../packaging/arch/PKGBUILD.in) 随包安装 pacman 事务前钩子。匹配 `tun.ko*` 的升级或移除，在当前模块目录仍可用且驱动未注册时调用 `modprobe --use-blacklist tun`。无需常驻服务，不阻断升级，不启用代理，不修改路由或 GNOME 设置。已经完成的旧内核更新无法追溯修复，建议重启进入新内核。应用保留原始报错，并在驱动和模块树均缺失时提示重启。重复失败时同步回滚开关和图标。

另在 WSL2 的 Arch chroot 升级了 59 个系统包并用 pacman 原地升级应用，文件检查 287 项无缺失，桌面名称为 Clash Party，图标与源文件一致。独立测试内核包 7.2.15 → 7.3.8 的 pacman 事务触发顺序。该环境未配置引导器，跳过了 initramfs 依赖，仅测试包事务。使用 Xvfb、临时 D-Bus 会话、GNOME 桌面标识及独立网络命名空间启动安装后的应用，验证权限、Core ready 和 Mihomo 网卡。此处实际运行的是 WSL2 内核。未测试完整 GNOME 图形会话、真实节点流量、物理网络切换、LTS 或自定义内核。

## Arch 真机复查建议

1. 在仓库根目录运行 `bash scripts/arch-tun-diagnose.sh`。脚本仅读取本机信息，无需 sudo，不联网，不打印原始代理日志。最好在升级前、出错时且尚未重启、重启后三个时间点各执行一次。记录是否开了自动重定向及所选内核类型。
2. 若运行版本的模块目录与 `/sys/class/misc/tun` 同时缺失，查看 pacman 日志中钩子是否早于内核升级。已加载或内建驱动可在模块目录消失后继续工作。若重启后仍缺少匹配模块，检查实际引导版本及启动分区挂载。
3. 若报权限错误，核对包完整性、核心文件所有者、挂载选项和运行进程权限。若网卡已存在但无流量，再检查路由、DNS、NetworkManager 与其他 VPN 冲突。若仅自动重定向出错，单独检查 nftables 和相关内核模块。请保留具体错误，不要直接关闭防火墙或批量更改权限。
4. 重点查看 [错误处理](../src/main/core/manager.ts)、[诊断逻辑](../src/main/core/linuxTun.ts)、[权限检查](../src/main/core/permissions.ts) 与 [回归测试](../src/main/core/linuxTun.test.ts)。如需分享日志，仅摘录相关错误并遮盖节点、订阅、IP、用户名和令牌。

参考 [Arch 内核文件列表](https://archlinux.org/packages/core/x86_64/linux/files/)、[pacman 钩子手册](https://man.archlinux.org/man/alpm-hooks.5.en) 和 [Linux TUN/TAP 文档](https://docs.kernel.org/networking/tuntap.html)。
