# luci-app-trafficctl（E5 适配版）

> 本分支针对**荣悦 E5（Unisoc UMS9621 / T551M）**的定制 OpenWrt 做了适配：补充 `conntrack -L` netlink 回退（E5 内核无 `/proc/net/nf_conntrack`）、为 Wi-Fi 站点查询增加 20 秒缓存以降低 SC2355 崩溃风险，并补全简体中文翻译。详见 [docs/E5.md](docs/E5.md)。
>
> 上游项目：[YusDyr/luci-app-trafficctl](https://github.com/YusDyr/luci-app-trafficctl)。本分支可直接通过 GitHub Actions 自动构建 E5 专用的 `.apk` 安装包，见 [E5 自动构建](#e5-自动构建)。

[![E5 APK 构建](https://github.com/zbfan/luci-app-trafficctl/actions/workflows/e5-build.yml/badge.svg)](https://github.com/zbfan/luci-app-trafficctl/actions/workflows/e5-build.yml)
[![上游 CI](https://github.com/YusDyr/luci-app-trafficctl/actions/workflows/ci.yml/badge.svg)](https://github.com/YusDyr/luci-app-trafficctl/actions/workflows/ci.yml)
[![上游 Release](https://github.com/YusDyr/luci-app-trafficctl/actions/workflows/auto-release.yml/badge.svg)](https://github.com/YusDyr/luci-app-trafficctl/actions/workflows/auto-release.yml)
[![许可证](https://img.shields.io/github/license/YusDyr/luci-app-trafficctl)](LICENSE)

面向 OpenWrt 路由器的**按设备**流量监控与管控插件。在一个 LuCI 页面内即可查看连接、限制带宽、平滑整形、阻断上网以及管理 Wi-Fi MAC 过滤。

---

我最初做这个插件，只是想可靠地"一键断网"管住孩子的上网时间——结果发现这在 OpenWrt 上并没有想象中那么容易：大多数办法会漏掉已经建立的连接（设备要等会话自然超时才下线），或者要在好几个 LuCI 页面之间来回切换才能完成一件事。

自己写的 shell 脚本解决了眼前的问题，但接着我希望真正*看见*网络上发生了什么：谁在线、每台设备产生了多少流量、它们连向哪里。于是加了实时流量表。

再往后问题自然延伸：每台设备接在哪个接口上？TCP 状态分布如何？访问最多的目标是什么？于是又有了连接详情视图。

对日常使用来说，彻底断网又显得太重——有时把设备降速比完全切断更合适。于是加入基于 tc/HTB 的限速（policer）与流量整形（shaper），并支持重启后保留规则。

之后重点转向易用性：最近设备快捷栏、带悬浮详情的实时迷你曲线、可搜索的设备选择器、可配置的列、操作日志。

最近加入的是 Telegram：新设备入网即时通知，以及不用打开浏览器、直接在手机上对任意设备阻断、解封或限速。

希望你用得顺手。

---

| | |
|---|---|
| **监控** | 实时带宽曲线 · TCP 状态分布 · 单连接详情 · 反向 DNS 解析 |
| **管控** | 阻断上网 · Wi-Fi MAC 拒绝 · 限速（nft policer） · 流量整形（tc/HTB） |
| **可见性** | Wi-Fi 频段（2.4G/5G/6G） · LAN 口识别 · 在线状态指示 · 扩展统计 |
| **体验** | 可搜索设备选择器 · 列开关 · 色盲友好 · 深色 + 浅色主题 |
| **自动化** | Telegram 机器人 · 操作日志 · 开机规则保留 · DHCP hotplug 新设备提醒 |

---

## 目录

- [截图](#截图)
- [功能特性](#功能特性)
- [系统要求](#系统要求)
- [兼容性](#兼容性)
- [IPv6 支持情况](#ipv6-支持情况)
- [安装](#安装)
- [E5 自动构建](#e5-自动构建)
- [快速上手](#快速上手)
- [配置说明](#配置说明)
- [架构](#架构)
- [项目结构](#项目结构)
- [文档](#文档)
- [参与贡献](#参与贡献)
- [许可证](#许可证)

---

## 截图

<table>
<tr>
<td align="center"><b>设备页：全部客户端、流量与链路</b></td>
<td align="center"><b>单设备：实时速率曲线与连接列表</b></td>
</tr>
<tr>
<td><img src="docs/img/dark/devices.png" alt="Devices tab" width="480"/></td>
<td><img src="docs/img/graph-dark.gif" alt="Device graph" width="480"/></td>
</tr>
<tr>
<td align="center"><b>在规则页设置限速，再解除限速</b></td>
<td align="center"><b>流量整形</b></td>
</tr>
<tr>
<td><img src="docs/img/limit-dark.gif" alt="Rate limiting" width="480"/></td>
<td><img src="docs/img/shape-dark.gif" alt="Traffic shaping" width="480"/></td>
</tr>
<tr>
<td align="center"><b>阻断与解除上网</b></td>
<td align="center"><b>悬停迷你曲线查看完整图表</b></td>
</tr>
<tr>
<td><img src="docs/img/block-dark.gif" alt="Block internet" width="480"/></td>
<td><img src="docs/img/dark/graph-popup.png" alt="Graph popup" width="480"/></td>
</tr>
</table>

截图中的路由器启用了硬件流卸载，因此流量被卸载的设备实时速率显示为 `—`（设备页会说明原因及关闭方法）。无论是否开启流卸载，阻断、限速与整形均正常工作。MAC 地址、公网地址、目标主机名和个人设备名均已打码。

<details>
<summary>更多截图：浅色主题、规则、历史、端口转发、通知、设置</summary>
<br/>

<table>
<tr>
<td align="center"><b>全部页面 · 深色</b></td>
<td align="center"><b>全部页面 · 浅色</b></td>
</tr>
<tr>
<td><img src="docs/img/tour-dark.gif" alt="Tab tour dark" width="480"/></td>
<td><img src="docs/img/tour-light.gif" alt="Tab tour light" width="480"/></td>
</tr>
<tr>
<td align="center"><b>设备页 · 浅色</b></td>
<td align="center"><b>单设备 · 浅色</b></td>
</tr>
<tr>
<td><img src="docs/img/light/devices.png" alt="Devices light" width="480"/></td>
<td><img src="docs/img/light/device.png" alt="Device light" width="480"/></td>
</tr>
<tr>
<td align="center"><b>规则：所有限制集中在一个列表</b></td>
<td align="center"><b>规则 · 浅色</b></td>
</tr>
<tr>
<td><img src="docs/img/dark/rules.png" alt="Rules" width="480"/></td>
<td><img src="docs/img/light/rules.png" alt="Rules light" width="480"/></td>
</tr>
<tr>
<td align="center"><b>历史：按设备与周期统计流量</b></td>
<td align="center"><b>历史 · 浅色</b></td>
</tr>
<tr>
<td><img src="docs/img/dark/history.png" alt="History" width="480"/></td>
<td><img src="docs/img/light/history.png" alt="History light" width="480"/></td>
</tr>
<tr>
<td align="center"><b>端口转发：暂停或限制入站流量</b></td>
<td align="center"><b>端口转发 · 浅色</b></td>
</tr>
<tr>
<td><img src="docs/img/dark/portfw.png" alt="Port Forwards" width="480"/></td>
<td><img src="docs/img/light/portfw.png" alt="Port Forwards light" width="480"/></td>
</tr>
<tr>
<td align="center"><b>通知：Telegram、ntfy、webhook、邮件</b></td>
<td align="center"><b>通知 · 浅色</b></td>
</tr>
<tr>
<td><img src="docs/img/dark/notifications.png" alt="Notifications" width="480"/></td>
<td><img src="docs/img/light/notifications.png" alt="Notifications light" width="480"/></td>
</tr>
<tr>
<td align="center"><b>设置：展开全部分组</b></td>
<td align="center"><b>设置 · 浅色</b></td>
</tr>
<tr>
<td><img src="docs/img/dark/settings.png" alt="Settings" width="480"/></td>
<td><img src="docs/img/light/settings.png" alt="Settings light" width="480"/></td>
</tr>
<tr>
<td align="center"><b>限速 · 浅色</b></td>
<td align="center"><b>阻断与解除上网 · 浅色</b></td>
</tr>
<tr>
<td><img src="docs/img/limit-light.gif" alt="Rate limiting light" width="480"/></td>
<td><img src="docs/img/block-light.gif" alt="Block internet light" width="480"/></td>
</tr>
</table>

</details>

---

## 功能特性

- **实时按设备监控**：查看每台设备的活跃连接、TCP/UDP 计数、TCP 状态分布、目标 IP 与实时带宽（带限速线叠加的迷你曲线）。
- **全局总览**：可选开启整机面板（设备页 → 设置 → 显示 → **总览**）：上行吞吐曲线、按接口拆分（标注 WAN/LAN/VPN 角色）及实时流量排行。读取内核接口计数器与设备表已有速率数据，沿用既有轮询间隔，不另起定时器。
- **交互式速率曲线**：悬停任意迷你曲线弹出大图，含上下行双线、渐变面积、最小/最大区间、精确数值十字准线、限速参考线与规整 Y 轴刻度（100/500 Kbit/s 倍数），展示页面打开以来的完整历史。
- **流量整形（队列）**：在 LAN 网桥上建立 tc/HTB 类与 fq_codel 叶子队列，超出部分排队而非丢弃，吞吐更平滑。
- **上下行分别设限**：整形器与限速器都支持独立上行上限——在限速面板点 **⇅ 拆分上下行**，填入上行速率并选择下行（或回车）。设备状态行与"限速"列会同时显示，如 `↓ 10 Mbit/s / ↑ 2 Mbit/s`。不拆分时上行与下行同速。
- **速率限制（Policer）**：超过设定速率时由 nftables 直接丢包，即时生效、无队列开销。与整形器不同，它不占用 qdisc，因此可与已运行 SQM/cake 的路由器共存（整形器在这种情况下会主动拒绝以免破坏他人 QoS，并给出提示）。
- **子网 / VLAN 限速**：限速目标可以是整个子网（`192.168.20.0/24`）或全网，而不限于单台设备。"给 IoT VLAN 限 20 Mbit"有两种语义，需要显式选择：**每台**为每台设备各分配 20 Mbit 桶；**共享**为整个 VLAN 共用一个 20 Mbit 桶（总上限）。在限速面板的目标标签中选择受监控子网（先选"全部在线设备"）；生效中的子网限速会连同丢包计数一并列出，可一键移除。路由器未监控的子网会被标记而非静默接受：例如除 `lan` 外带 `masq=1` 的防火墙 zone（隔离访客 VLAN 的常见做法）不纳入监控，对其限速永远不会命中数据包。命令行示例：`trafficctl ratelimit 192.168.20.0/24 20000 "iot-cap" shared`。
- **阻断上网**：按设备添加三层丢弃规则，立即切断已有连接并统计丢包。
- **全局断网**：一键让所有设备断网而 LAN 仍可用，适合接入新设备后先本地配置再放行。默认带时限（15 分钟 / 1 小时 / 4 小时，或手动恢复），到期自动撤销。设备之间及到路由器的通信不受影响，因此 LAN 内仍可访问 LuCI；先落到 LAN 主机的远程访问（NAS 上的 Tailscale、LAN 设备发起的隧道）在生效期间会中断。流量在 prerouting 入站方向被拦截，路由器上的透明代理（podkop/sing-box、passwall）也无法绕过；路由器自身流量（含该代理的出站）不受影响。除非勾选"重启后保留"，否则**不**跨重启。
- **Wi-Fi MAC 过滤**：通过 hostapd_cli 拒绝 ACL 阻止设备关联 Wi-Fi，仅对目标客户端去认证——无需重载 Wi-Fi，其他客户端保持连接，自动覆盖所有射频（2.4/5/6 GHz）。
- **接口识别**：显示实际接入接口：Wi-Fi 频段（2.4G/5G/6G）、LAN 口名称（lan2/lan3/lan4），或下级路由器后的客户端显示 `routed`。
- **下级路由器**：二级路由后的子网设备同样受监控：自动识别经 LAN 下一跳可达的子网，本路由 NAT 的流量会归属到原始源地址，也可在 `trafficctl.main.extra_subnets` 中补充 CIDR。
- **规则页**：所有阻断、限速（含子网）、整形和 Wi-Fi 阻断集中在一个列表，包括已离线、不在设备表中的设备。显示目标、主机名、是否当前生效以及是否重启后保留，支持编辑、移除与应用。若某无线接口的 MAC 过滤未开启，其 Wi-Fi 阻断会标记为"已保存，MAC 过滤关闭"：hostapd 会忽略该列表，再次阻断该设备即会自动开启过滤。
- **历史页**：按统计周期（日、ISO 周或月）记录每台设备的上下行总量，含当前离线设备，支持导出 CSV。默认关闭，因为会定时写存储：在页面开启并选择目录（默认闪存 `/etc/trafficctl/history`，或 `/mnt`、`/media`、`/srv` 下的 USB 盘）。数据跨重启保留，重启最多损失一个刷盘周期的流量。
- **端口转发页**：对 DNAT 端口转发及路由器本机开放端口的入站管控：每条转发显示实时连接/客户端/字节统计，支持即时暂停/恢复（丢弃规则，无需重载防火墙）与入站限速。
- **流卸载**：设置 → 流卸载可查看并切换防火墙的软件/硬件流卸载。开启硬件卸载时，许多驱动（包括联发科 Filogic）不报告被卸载流量的字节数，实时速率因此显示 `—`，设备页会说明。阻断、限速与整形不受影响。
- **实时速率轮询**：可选轮询，间隔（关/1/2/5/10/30 秒）与平均窗口（5 秒–5 分钟）可配，带毛刺过滤的每台设备迷你曲线。两者可通过 UCI（`poll_interval`、`avg_window`）设为路由全局默认值，供未单独设置的浏览器使用。
- **反向 DNS**：可选解析外部目标 IP 的主机名，带内存缓存（不重复查询）。每次设备轮询最多发起 16 次新查询，因此在会限制路由器查询频率的解析器下也能工作（如 53 端口由 AdGuard Home 接管、dnsmasq 移至其他端口）。私网（LAN）目标不会发往 DNS：直接使用设备别名或路由器已有的 DHCP 租约（v4/v6）命名，否则显示裸地址。关闭 rDNS 时，连接表下方会有提示链接直达开关。
- **可搜索设备选择器**：命令面板（按名称、IP 或 MAC 搜索）+ 保存在 localStorage 的最近设备快捷栏。
- **Telegram 机器人**：可选远程控制，支持设备列表、阻断/解封、限速、整形。通过长轮询运行在路由器上，无需外部服务器。对应包 `trafficctl-telegram`。
- **通知**：新设备入网、已知设备上线、限速生效、阻断生效与全局断网，可发往 Telegram、ntfy、webhook 或邮件（msmtp），每种发送器可独立选择事件（状态 → 流量控制 → 通知）。每个事件同时作为 ubus 事件发出（`ubus listen trafficctl.notify`）并触发 `/etc/hotplug.d/trafficctl/` 中的脚本，便于自行扩展。见 [docs/API.md](docs/API.md#notifications)。
- **新设备发现**：通过 ARP 表、DHCP 租约、Wi-Fi 站点列表三个来源发现新设备，配合 DHCP hotplug 即时触发近乎实时的提醒。
- **操作日志**：可配置记录所有变更操作（阻断、限速、整形、配置修改）到本地文件和/或 syslog，包含源 IP、用户名与触发来源（LuCI/Telegram/CLI）。
- **新设备默认策略**：可选在设备首次入网时自动限速或整形（设置 → 新设备默认策略）。默认关闭；开启时会记录当前已有设备，只影响真正的新设备，且不会覆盖已有调速规则。
- **重启保留**：整形、阻断与限速规则可通过 hotplug 恢复实现开机保留，由 UCI `persist_rules` 控制。限速规则恢复后保留原有桶布局，例如"每台 5 Mbit"的子网限速不会变成整个子网 5 Mbit。

---

## 系统要求

### 硬件

| | 最低 | 推荐 |
|---------------|----------------------|----------------------|
| **内存** | 64 MB 空闲 | 128+ MB 空闲 |
| **闪存** | 300 KB（包本体） | 1 MB（含全部依赖） |
| **CPU** | 任意（MIPS/ARM/x86） | ARM Cortex-A53+ |

### 软件

| 软件包 | 用途 | 说明 |
|---------|-------------|-------|
| `conntrack` | 核心监控 | 必需 |
| `kmod-nft-netdev` | 限速器（fw4） | 作为依赖安装；firewall4 不会自动拉入 |
| `luci-base` | Web 界面 | 必需 |
| `rpcd` | 后端 RPC | 必需 |
| `rpcd-mod-ucode` | 运行 rpcd 插件 | 必需 |
| `rpcd-mod-file` | 插件通过 `file.exec` 调用 CLI | 必需（`luci-base` 会带入） |
| `tc` + `kmod-sched-core` | 流量整形 | 由 `trafficctl-shaper` 引入。`tc-tiny` 即足够（`tc-full` 只增加 iptables action、ipset、eBPF）；`kmod-sched-core` 含 HTB、u32、ingress、mirred（没有 `kmod-sched-htb`），fq_codel 已编入内核 |
| `kmod-ifb` | 上行整形 | 由 `trafficctl-shaper` 引入；缺失则整形仅作用于下载并会提示 |
| `iw` | Wi-Fi 客户端 | 由 `trafficctl-wifi` 引入：频段与信号 |
| `bridge-utils` | 接口识别 | 可选：LAN 口识别（brctl） |
| `hostapd-utils` | Wi-Fi MAC 过滤 | 由 `trafficctl-wifi` 引入。它只能与某个 hostapd/wpad 变体同时选中，因此纯有线构建可正常安装 `trafficctl`；缺失时 Wi-Fi 阻断退化为 1 小时临时封禁 |
| `curl` | Telegram 机器人、ntfy 与 webhook 通知 | 由 `trafficctl-telegram` 引入 |
| `msmtp` | 邮件通知 | 可选；需配置 `/etc/msmtprc` |
| `rpcd-mod-rrdns` | 反向 DNS | 随 `rpcd` 提供；启用 LuCI、Telegram、CLI 中的 rDNS |

## 兼容性

[![OpenWrt 兼容性](https://github.com/YusDyr/luci-app-trafficctl/actions/workflows/compat.yml/badge.svg?event=pull_request)](https://github.com/YusDyr/luci-app-trafficctl/actions/workflows/compat.yml)

支持所有架构：无编译代码，后端为 ucode，界面为 LuCI JavaScript。

| OpenWrt 版本 | 防火墙 | 状态 |
|-----------------|----------|--------|
| 25.12（最新） | fw4 / nftables | 完全支持 |
| 24.10 | fw4 / nftables | 完全支持 |
| 23.05 | fw4 / nftables | 完全支持 |
| 22.03 | fw4 / nftables | 完全支持 |
| 21.02 | fw3 / iptables | 不支持；请使用 1.30.x |

2.0+ 要求 OpenWrt 22.03 及以上并启用 firewall4/nftables。21.02 用户请停留在 1.30.x 系列。

**CI 覆盖 48 种组合**——每次推送都会针对真实 OpenWrt rootfs 容器验证：

| | x86‑64 | x86‑generic | mips\_24kc | aarch64 | arm\_a9 | arm\_a15 | armsr | armvirt32 | i386 |
|---|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| **22.03.7** | ✓ | | | ✓ | | ✓ | | ✓ | |
| **23.05.6** | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | | ✓ |
| **24.10.1** | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | | ✓ |
| **24.10.6** | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | | ✓ |
| **25.12.0** | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | | ✓ |
| **25.12.4** | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | | ✓ |
| **snapshot** | ✓ | | ✓ | ✓ | | | ✓ | | |

每项测试构建 6 个包（`trafficctl`、`trafficctl-telegram`、`trafficctl-shaper`、`trafficctl-wifi`、`trafficctl-full`、`luci-app-trafficctl`），用对应版本自带的包管理器（opkg，25.12 为 apk）安装进真实 rootfs 容器，验证文件齐备、所有 ucode 文件可通过该版本的 `ucode -c` 编译、其余 shell 脚本（init、hook、CGI）通过 `ash -n`。另有独立任务在 22.03、24.10、25.12 上实跑限速器、整形器、全局断网与 rpcd 插件，并验证从上一版本升级。

---

## IPv6 支持情况

本插件的功能主要以设备的 IPv4 地址为键，因此 **IPv6 支持是部分的，下表即为全部范围**。在双栈网络上依赖任何控制功能前请先阅读此表。

| 控制项 | IPv4 | IPv6 | 匹配依据 |
|---|:---:|:---:|---|
| 全局断网（所有设备） | ✅ | ✅ | 接口（`oifname`/`fib`）——与地址族无关 |
| Wi-Fi 阻断（MAC 拒绝） | ✅ | ✅ | MAC——客户端根本无法关联 |
| 阻断上网（单设备） | ✅ | ✅ | v4 按地址，**v6 按 MAC** |
| 限速 — **上传** | ✅ | ✅ | v4 按地址，**v6 按 MAC** |
| 限速 — **下载** | ✅ | ✅ | v4 按地址；v6 按该设备地址集合，集合由其 **MAC** 匹配的帧填充 |
| 流量整形（tc/HTB），双向 | ✅ | ❌ | 仅地址 |
| 端口转发暂停 / 限速 | ✅ | ❌ | 仅地址 |
| 字节计数、速率曲线、总量、Prometheus | ✅ | ❌ | 仅地址 |

**为什么不直接同时匹配 `ip6 saddr`？** 因为客户端的 IPv6 地址并不稳定。开启 SLAAC 与隐私扩展后，一台设备会同时持有多个地址并定时轮换，按今天看到的地址写的规则明天就会静默失效——这比没有规则更糟。而 MAC 不会轮换，所以*能*按 MAC 匹配的规则都这么做了。

**无法使用 MAC 的场景及处理方式：**

- **下载**不能直接按 MAC 匹配：回复报文发出时二层头尚未构造。改为按每台设备的 IPv6 地址集合匹配，集合由该客户端自身流量填充：它发出的每个 IPv6 报文都带其 MAC，源地址被写入集合并带 1 小时超时，每个报文都会续期。新隐私地址从首个报文起即被覆盖，因此集合无需从邻居表刷新，也不会过期。
- **既无 DHCP 租约也无邻居条目的设备**（下级路由后的客户端，通过 `extra_subnets` 或静态路由可达）：本路由器看不到它的 MAC。其 IPv4 规则照常应用，但消息、LuCI 状态行及 Telegram 回复中都会注明 **"仅 IPv4"**，而不是谎报成功。
- **下级路由器本身**被有意排除：其 MAC 是它转发的每个报文的源地址，若按 MAC 对其限速/阻断，会连带把其后所有客户端一起拉黑或降速。它同样报告"仅 IPv4"并说明原因。

如果必须彻底切断某设备而其 IPv6 无法覆盖，对无线客户端使用 **Wi-Fi 阻断**、对所有设备使用 **全局断网**：二者均与地址族无关，始终有效。

---

## 安装

> **我该下载哪个文件？**
> - OpenWrt **22.03 — 24.10** → `.ipk`（opkg）
> - OpenWrt **25.12+** 与 snapshot → `.apk`（apk）
> - 希望用 `opkg upgrade` / `apk upgrade` 持续升级？请添加 [软件包源（推荐）](#软件包源推荐)

应用由 6 个同版本包组成：

- **`trafficctl`**：后端。`trafficctl` CLI 及其 ucode 模块、`/etc/config/trafficctl`、通知与历史服务、hotplug 钩子、Prometheus CGI。监控、阻断、限速、全局断网与端口转发控制仅需此包。
- **`trafficctl-shaper`**：本身无文件，仅引入 `tc`、`kmod-sched-core`、`kmod-ifb`。
- **`trafficctl-wifi`**：本身无文件，仅引入 `iw`、`hostapd-utils`（Wi-Fi 客户端列表与 Wi-Fi 阻断）。
- **`trafficctl-telegram`**：Telegram 机器人（`/etc/init.d/trafficctl-telegram`）及 `curl`（ntfy、webhook 发送器也需要）。1.30.x 及更早版本中机器人包含在 `trafficctl` 内。
- **`trafficctl-full`**：本身无文件，引入同版本 `trafficctl` 及上述三个可选包。
- **`luci-app-trafficctl`**：Web 界面（LuCI 视图与 rpcd 插件），依赖 `trafficctl-full`。

### 安装哪些包

| 安装 | 命令（来自[软件包源](#软件包源推荐)） | 获得 |
|---------|---------|--------------|
| **带 Web 界面（默认）** | `opkg install luci-app-trafficctl` | 全部：后端、整形、Wi-Fi、机器人与 LuCI 页面 |
| **全部功能，无 LuCI** | `opkg install trafficctl-full` | 同上但无 Web 界面，适合通过 shell、机器人或 Prometheus 管理 |
| **精简安装，无 LuCI** | `opkg install trafficctl` 再加所需可选包 | 只装路由器实际需要的部分 |

25.12+ 使用 `apk` 时命令相同，只是换成 `apk add`。Web 界面始终包含全部组件：`luci-app-trafficctl` 依赖 `trafficctl-full`，因此精简安装没有 LuCI 页面。

精简安装示例：

```sh
# 纯有线路由器，仅需监控、阻断、限速、断网：不装 tc、不装 iw
opkg install trafficctl

# 纯有线路由器，还需要流量整形
opkg install trafficctl trafficctl-shaper

# 带 Wi-Fi、不做整形，通过 Telegram 通知
opkg install trafficctl trafficctl-wifi trafficctl-telegram
```

从本地文件安装时，在一个 `opkg install` 或 `apk add` 中列出相同包（如 `trafficctl.ipk trafficctl-shaper.ipk ...`）。

缺少某组件时，相关命令会失败并提示需要安装的包，例如 `traffic shaping needs tc, which is not installed: install trafficctl-shaper`，随后用同一命令补装即可。2.1.x 之前 `trafficctl` 自身依赖 `tc`、`iw`、`curl`；无 LuCI 的路由器升级时请在同一命令中带上 `trafficctl-full` 或实际使用的组件，否则 apk 会认为这些工具不再需要而将其移除。从 1.30.x 仅安装 `trafficctl` 升级到新版会停用机器人（postinst 会在系统日志说明）：在同一命令中加上 `trafficctl-telegram` 即可保留。回退到 1.30.x 前，请先移除 `trafficctl-telegram` 与 `trafficctl-full`（`opkg remove trafficctl-full trafficctl-telegram` / `apk del trafficctl-full trafficctl-telegram`）：1.30.x 的单包自带机器人文件。

1.28.x 及更早版本仅发布单个 `luci-app-trafficctl`。从这些版本升级时，后端文件会迁移到 `trafficctl`，配置保持不变。通过源升级：`opkg upgrade luci-app-trafficctl` / `apk upgrade luci-app-trafficctl`；从本地文件升级时，按下方说明在一条命令中全部安装。

每个版本为每个包提供多种文件名：

| 文件名形式 | 用途 |
|-----------|---------|
| `trafficctl.ipk`、`trafficctl-telegram.ipk`、`trafficctl-shaper.ipk`、`trafficctl-wifi.ipk`、`trafficctl-full.ipk`、`luci-app-trafficctl.ipk` | 固定下载链接（opkg） |
| `trafficctl_all.ipk`、`trafficctl-telegram_all.ipk`、… | 同上，遵循 OpenWrt 命名规范 |
| `trafficctl_X.Y.Z-1_all.ipk`、`trafficctl-telegram_X.Y.Z-1_all.ipk`、… | 同上，锁定版本 |
| `trafficctl.apk`、`trafficctl-telegram.apk`、`trafficctl-shaper.apk`、`trafficctl-wifi.apk`、`trafficctl-full.apk`、`luci-app-trafficctl.apk` | 固定下载链接（apk） |
| `trafficctl_noarch.apk`、`trafficctl-telegram_noarch.apk`、… | 同上，遵循 OpenWrt 命名规范 |
| `trafficctl_X.Y.Z-r1_noarch.apk`、`trafficctl-telegram_X.Y.Z-r1_noarch.apk`、… | 同上，锁定版本 |

下方"固定链接"始终指向最新版本——文件名不随版本变化。

### 软件包源（推荐）

每个版本同时发布为 GitHub Pages 上的签名软件源（[yusdyr.github.io/luci-app-trafficctl](https://yusdyr.github.io/luci-app-trafficctl/)）。只需添加一次源与其公钥，之后路由器像管理其他包一样安装和升级，每次更新都会校验签名。需要 `wget` 支持 HTTPS（21.02 起默认镜像已含 `libustream-*`）。

**OpenWrt 22.03 — 24.10（opkg）：**

```sh
wget -O /tmp/trafficctl.pub https://yusdyr.github.io/luci-app-trafficctl/keys/usign-64513c3027229c14.pub
opkg-key add /tmp/trafficctl.pub
echo 'src/gz trafficctl https://yusdyr.github.io/luci-app-trafficctl/opkg' >> /etc/opkg/customfeeds.conf
opkg update
opkg install luci-app-trafficctl
/etc/init.d/rpcd restart
```

**OpenWrt 25.12+（apk）：**

```sh
wget -O /etc/apk/keys/trafficctl.pem https://yusdyr.github.io/luci-app-trafficctl/keys/trafficctl.pem
echo 'https://yusdyr.github.io/luci-app-trafficctl/apk/packages.adb' >> /etc/apk/repositories.d/customfeeds.list
apk update
apk add luci-app-trafficctl
/etc/init.d/rpcd restart
```

`luci-app-trafficctl` 会连带安装 `trafficctl-full` 及其余所有包。不需要 LuCI 时改装 `trafficctl-full`，或 `trafficctl` 加所需组件（见[安装哪些包](#安装哪些包)）。中文翻译包同样方式安装：`luci-i18n-trafficctl-zh-cn`。后续升级：`opkg update && opkg upgrade trafficctl luci-app-trafficctl`，或 `apk update && apk upgrade trafficctl luci-app-trafficctl`。

> **在 OpenWrt 25.12 上从本地 `.apk` 文件安装？** apk 会把从文件安装的包锁定在该文件上，`apk upgrade` 永远不会把它切换到源里的版本。执行一次以下命令切换即可：
>
> ```sh
> apk add 'luci-app-trafficctl>=1.29.0'
> ```
>
> 之后 `apk upgrade` 即按上述方式正常工作。

无需 `--allow-untrusted`：apk 索引用 [`keys/apk-signing.pub`](keys/apk-signing.pub)（发布为 `trafficctl.pem`）签名，opkg 索引用 [`keys/usign-64513c3027229c14.pub`](keys/usign-64513c3027229c14.pub) 签名。软件源仅保留最新版本，由 [`tools/build-feed.sh`](tools/build-feed.sh) 构建。

下面的单文件方式仍然可用，无需添加软件源。

### OpenWrt 25.12+（.apk）

**方式 A — LuCI 网页：**
1. 下载 [`trafficctl.apk`](https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl.apk)、[`trafficctl-telegram.apk`](https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl-telegram.apk)、[`trafficctl-shaper.apk`](https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl-shaper.apk)、[`trafficctl-wifi.apk`](https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl-wifi.apk)、[`trafficctl-full.apk`](https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl-full.apk)、[`luci-app-trafficctl.apk`](https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/luci-app-trafficctl.apk) 到电脑
2. 在 LuCI 中打开：**系统 → 软件包 → 上传安装包...**
3. 依次上传 `trafficctl.apk`、`trafficctl-telegram.apk`、`trafficctl-shaper.apk`、`trafficctl-wifi.apk`、`trafficctl-full.apk`，最后 `luci-app-trafficctl.apk`

**方式 B — SSH（推荐）：** 一条命令下载 6 个文件，先装 `trafficctl`：

```sh
cd /tmp && for p in trafficctl trafficctl-telegram trafficctl-shaper trafficctl-wifi trafficctl-full luci-app-trafficctl; do wget -O $p.apk https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/$p.apk; done
apk add --allow-untrusted trafficctl.apk trafficctl-telegram.apk trafficctl-shaper.apk trafficctl-wifi.apk trafficctl-full.apk luci-app-trafficctl.apk
# 升级时若提示 "modified conffile"，加 --force-maintainer 覆盖
```

> **为什么需要 `--allow-untrusted`？** OpenWrt 不对单个 `.apk` 文件签名——包签名针对的是软件源*索引*，而非从 GitHub Release 下载的独立文件。上游已于 2025 年 10 月彻底移除逐包 apk 签名。因此 `--allow-untrusted` 是安装单包文件的正常方式，而非权宜之计。若希望锁定安装内容，请下载带版本号的资产（`trafficctl_X.Y.Z-r1_noarch.apk`、`luci-app-trafficctl_X.Y.Z-r1_noarch.apk`），而不是浮动的 `latest` 链接，以免下载与安装之间文件发生变化。

### OpenWrt 22.03 — 24.10（.ipk）

**方式 A — LuCI 网页：**
1. 下载 [`trafficctl.ipk`](https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl.ipk)、[`trafficctl-telegram.ipk`](https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl-telegram.ipk)、[`trafficctl-shaper.ipk`](https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl-shaper.ipk)、[`trafficctl-wifi.ipk`](https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl-wifi.ipk)、[`trafficctl-full.ipk`](https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl-full.ipk)、[`luci-app-trafficctl.ipk`](https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/luci-app-trafficctl.ipk) 到电脑
2. 在 LuCI 中打开：**系统 → 软件包 → 上传安装包...**
3. 依次上传 `trafficctl.ipk`、`trafficctl-telegram.ipk`、`trafficctl-shaper.ipk`、`trafficctl-wifi.ipk`、`trafficctl-full.ipk`，最后 `luci-app-trafficctl.ipk`

请先运行 `opkg update`（或 LuCI 中的 **更新列表...**）：opkg 将包列表保存在内存中，重启后无法找到路由器尚未安装的依赖。

**方式 B — 路由器 SSH**（需 HTTPS 支持：`libustream-wolfssl` 或 `libustream-openssl`）：

```sh
opkg update && opkg install https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl.ipk https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl-telegram.ipk https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl-shaper.ipk https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl-wifi.ipk https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl-full.ipk https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/luci-app-trafficctl.ipk
```

**方式 C — 从本机 SSH 到路由器：**

```sh
ssh root@router 'opkg update && opkg install https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl.ipk https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl-telegram.ipk https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl-shaper.ipk https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl-wifi.ipk https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/trafficctl-full.ipk https://github.com/YusDyr/luci-app-trafficctl/releases/latest/download/luci-app-trafficctl.ipk'
```

### 卸载

```sh
# OpenWrt 25.12+（apk）
apk del luci-app-trafficctl trafficctl-full trafficctl-telegram trafficctl-shaper trafficctl-wifi trafficctl

# OpenWrt 22.03 - 24.10（opkg）：先卸载 Web 界面，再卸载可选组件，最后卸载后端
opkg remove luci-app-trafficctl
opkg remove trafficctl-full
opkg remove trafficctl-telegram trafficctl-shaper trafficctl-wifi
opkg remove trafficctl

# 两种方式均需重载 LuCI 后端
/etc/init.d/rpcd restart
```

卸载会删除脚本与 LuCI 页面，但保留 `/etc/config/trafficctl`， reinstall 后配置仍在。如需彻底清空：

```sh
rm -f /etc/config/trafficctl
```

当前生效的阻断、限速与整形**不是**持久化的防火墙/tc 状态，下次重启即消失。若想在卸载前立即清除，请先在面板中解除相关设备的限制，或在卸载后重启路由器。

移除 `trafficctl-telegram` 会停止并禁用机器人；移除 `trafficctl` 会停止通知监听服务（`trafficctl-notify`）。

### 从源码构建（OpenWrt 构建系统）

```sh
# 加入 feeds.conf（本包依赖 luci，请确保 luci 也已配置——feeds.conf.default 默认已包含）：
echo "src-git trafficctl https://github.com/zbfan/luci-app-trafficctl.git" >> feeds.conf

# 更新两个源（必须先更新 luci，再扫描 trafficctl）：
./scripts/feeds update luci trafficctl
./scripts/feeds install -p trafficctl luci-app-trafficctl

# 启用并构建。`feeds install` 也会链接 trafficctl（后端），
# 因为 luci-app-trafficctl 依赖它：
echo 'CONFIG_PACKAGE_luci-app-trafficctl=m' >> .config
make defconfig
make package/trafficctl/compile package/luci-app-trafficctl/compile V=s
```

### 手动安装

将后端文件树（`trafficctl/files/`，机器人另加 `trafficctl/files-telegram/`）与 Web 界面（`luci-app-trafficctl/root/`、`luci-app-trafficctl/htdocs/`）复制到路由器文件系统，然后重启 rpcd：

```sh
scp -r trafficctl/files/* root@router:/
scp -r trafficctl/files-telegram/* root@router:/
scp -r luci-app-trafficctl/root/* root@router:/
scp -r luci-app-trafficctl/htdocs/luci-static root@router:/www/
ssh root@router 'chmod +x /usr/sbin/trafficctl /usr/libexec/trafficctl/trafficctl-telegram.uc && /etc/init.d/rpcd restart'
```

### 依赖包清单

<details>
<summary>OpenWrt 25.12+（apk）</summary>

```sh
# 核心（必需）
apk add conntrack luci-base rpcd rpcd-mod-ucode

# 流量整形：tc、kmod-sched-core（HTB/u32/ingress/mirred）与
# kmod-ifb（上行；缺失则整形仅作用于下载并会提示）
apk add trafficctl-shaper

# Wi-Fi：iw（客户端、频段、信号）和 hostapd-utils（MAC 拒绝与去认证；
# 缺失则 Wi-Fi 阻断退化为 1 小时临时封禁）
apk add trafficctl-wifi

# LAN 口识别（可选）
apk add bridge-utils

# rpcd-mod-rrdns 随 rpcd 提供，无需单独安装

# Telegram 机器人，附带 curl（ntfy 与 webhook 发送器也需要）
apk add trafficctl-telegram

# 或一次安装全部三个可选组件
apk add trafficctl-full
```

</details>

<details>
<summary>OpenWrt 22.03 — 24.10（opkg）</summary>

```sh
# 核心（必需）
opkg install conntrack luci-base rpcd rpcd-mod-ucode

# 流量整形：tc、kmod-sched-core（HTB/u32/ingress/mirred）与
# kmod-ifb（上行；缺失则整形仅作用于下载并会提示）
opkg install trafficctl-shaper

# Wi-Fi：iw（客户端、频段、信号）和 hostapd-utils（MAC 拒绝与去认证；
# 缺失则 Wi-Fi 阻断退化为 1 小时临时封禁）
opkg install trafficctl-wifi

# LAN 口识别（可选）
opkg install bridge-utils

# rpcd-mod-rrdns 随 rpcd 提供，无需单独安装

# Telegram 机器人，附带 curl（ntfy 与 webhook 发送器也需要）
opkg install trafficctl-telegram

# 或一次安装全部三个可选组件
opkg install trafficctl-full
```

</details>

---

## E5 自动构建

本 fork 自带 GitHub Actions 工作流 [`.github/workflows/e5-build.yml`](.github/workflows/e5-build.yml)，使用 OpenWrt SDK 容器中的 `apk mkpkg` 自动打包适用于 **OpenWrt 25.12+ / apk-tools 3** 的可安装 APKv3（包含完整简体中文语言包 `luci-i18n-trafficctl-zh-cn`）：

- **触发条件**：推送到 `main`、手动点击 `Run workflow`、以及针对 `main` 的 PR；
- **产物**：每次构建生成带版本号的 `.apk` 及固定文件名（`trafficctl.apk`、`luci-app-trafficctl.apk`、`luci-i18n-trafficctl-zh-cn.apk` 等），可在 Actions 运行页的 Artifacts 下载；
- **自动发布**：推送到 `main` 后会自动更新 Release 标签 `e5-latest`，可直接从固定地址下载：

```sh
cd /tmp
for p in trafficctl trafficctl-telegram trafficctl-shaper trafficctl-wifi trafficctl-full luci-app-trafficctl luci-i18n-trafficctl-zh-cn; do
  wget -O "$p.apk" "https://github.com/zbfan/luci-app-trafficctl/releases/download/e5-latest/$p.apk"
done
apk add --allow-untrusted /tmp/trafficctl.apk /tmp/trafficctl-telegram.apk /tmp/trafficctl-shaper.apk /tmp/trafficctl-wifi.apk /tmp/trafficctl-full.apk /tmp/luci-app-trafficctl.apk /tmp/luci-i18n-trafficctl-zh-cn.apk
/etc/init.d/rpcd reload
```

> 首次使用本 fork 的 Actions 时，若页面提示工作流未启用，请在仓库 **Settings → Actions → General** 中允许运行工作流。
>
> 已在设备上安装上游 v2.4.1 的，也可不解包重装，直接在 E5 上运行 `sh e5/apply-e5.sh` 应用适配。详细差异与验证命令见 [docs/E5.md](docs/E5.md)。

---

## 快速上手

1. 安装软件包（见上文）。
2. 在 LuCI 中进入 **状态 → 流量控制（Status → Traffic Control）**。
3. **设备**页显示所有在线设备的连接数、流量、限速与接入接口。
4. 使用搜索框按名称、IP 或 MAC 查找设备。
5. 选中设备查看实时曲线与逐连接详情表。
6. 通过操作按钮阻断上网、阻断 Wi-Fi 或设置限速。
7. **规则**页列出所有阻断、限速与整形（包含离线设备）并可解除；其余页面为**历史**、**端口转发**、**通知**与**设置**。

### Telegram 机器人（可选）

1. 通过 [@BotFather](https://t.me/BotFather) 创建机器人并复制 token。
2. 给机器人发送任意消息，访问 `https://api.telegram.org/bot<TOKEN>/getUpdates` 获取 chat ID。
3. 在 LuCI 打开 **设置**页，展开 **Telegram 机器人**，填入 token 与 chat ID，点 **测试**，再点 **保存**。
4. 在 Telegram 发送 `/devices` 查看带操作按钮的设备列表。
5. 哪些事件推送到聊天、以及新设备消息内容，在 **通知**页（Telegram 卡片）设置。不运行机器人也能收发通知。

机器人认聊天不认人：若填的是群 chat ID，群内所有成员都可阻断、限速和解除设备（与 1.30.x 一致）。除非确实需要，请使用与机器人的私聊。

### 通知（可选）

在 **状态 → 流量控制 → 通知** 中启用某个发送器（Telegram、ntfy、webhook、邮件），选择事件、填写参数，点 **保存**，再点 **发送测试**。仅当至少有一个发送器（或 hotplug 脚本）订阅了"新设备"与"已知设备上线"事件时，`/etc/init.d/trafficctl-notify` 才会运行设备扫描。

`/etc/hotplug.d/trafficctl/` 中的脚本会收到所有事件，`ACTION` 为事件名：

```sh
# /etc/hotplug.d/trafficctl/10-log
[ "$ACTION" = new_device ] && logger -t my-hook "new device $MAC $IP $NAME"
```

---

## 配置说明

### 限速模式

| 模式 | 机制 | 行为 | 适用场景 |
|------|-----------|----------|----------|
| **整形（Shape）** | tc/HTB + fq_codel | 超出部分排队 | 流畅播放、低抖动 |
| **限速（Limit）** | nft `limit rate` | 超出部分丢包 | 即时生效、开销低 |

### 规则保留

**注意**：自 v1.6.5 起，运行时数据目录为 `/etc/trafficctl/`（此前为 `/etc/trafficmon/`）。

- 整形规则始终保存到 `/etc/trafficctl/shapes.json` 并在开机时恢复。
- 在设置 → 日志与持久化中启用 `persist_rules` 后，阻断与限速规则可选持久化（保存到 `/etc/trafficctl/rules.json`）。
- 重启时，LAN 接口起来后由 `/etc/hotplug.d/iface/99-trafficctl-shapes` 恢复所有已保存规则（整形、阻断、限速）。

### 操作日志

- 所有变更操作均记录时间戳、源 IP、用户名、触发来源（luci/telegram/cli）与目标。
- 日志文件：`/tmp/trafficctl/activity.log`（易失，重启前保留）；路径与最大行数可通过 UCI 配置。
- 可选同时输出到 syslog（`logger -t trafficctl`），便于远程收集。
- 可按类别开关：阻断、限速、整形、Telegram、配置修改。

### 反向 DNS

- rDNS 开关（设备视图顶部，默认关闭）通过 rpcd 的 `network.rrdns` 解析连接表中的公网目标，它向 `/etc/resolv.conf` 中第一个 `nameserver` 的 53 端口发起查询，与路由器上 `nslookup` 使用的解析器相同。当 AdGuard Home 占用 53 端口、dnsmasq 已迁移时无需额外配置：AdGuard Home 会通过自身上游解析公网 PTR 查询。
- 每次设备轮询最多发起 16 次新查询。AdGuard Home 默认 `ratelimit: 20`（每客户端每秒查询数，路由器算一个客户端）会在突发较大时丢弃其余请求而无应答；1.30.7 及之前版本会让目标超过 20 个的设备完全拿不到主机名。现在名称会在几次轮询内陆续补齐，无 PTR 记录的目标一分钟后会重试。
- 本机没有 DHCP 租约的客户端（路由转发的、下级设备）名称来自 `trafficctl.main.rdns_server`：空格分隔的解析器列表，先于系统解析器尝试。条目可带端口，例如 `uci set trafficctl.main.rdns_server='127.0.0.1:54'` 直接向 54 端口的 dnsmasq 查询租约名称。

### Wi-Fi MAC 过滤

阻断某设备的 Wi-Fi 时：

- 其 MAC 通过 UCI 加入**所有** wifi-iface 配置的拒绝列表。
- 对尚无 ACL 策略的接口设置 `macfilter=deny`；已使用 `allow`（白名单）的接口保持原策略，阻断即从其允许列表中移除该 MAC。
- 运行时调用 `hostapd_cli deny_acl ADD_MAC` 加入拒绝 ACL，并 `deauthenticate` 仅断开该客户端——不重载 Wi-Fi，其他客户端不掉线。
- 随后**回读** ACL 以确认条目已生效。UCI 条目是持久的，但要到下次 Wi-Fi 重启才应用，因此若运行时步骤未成功会报失败而非误报已阻断——见 [docs/API.md](docs/API.md) 中的 `enforcement`。

此功能需要 `hostapd-utils` 包，由 `trafficctl-wifi` 引入（`trafficctl-full` 及 `luci-app-trafficctl` 均依赖它）。`trafficctl` 后端本身不依赖它，因此可安装在无法选中 hostapd-utils 的纯有线构建上。若缺失，trafficctl 会退化为通过 ubus 进行临时 hostapd 封禁，并提示安装该包——仍在拒绝列表中但保持连接的设备在表中显示为**未生效**而非已阻断。Wi-Fi 阻断按钮会注明限制为临时；若路由器完全没有 wifi-iface，则不显示该按钮。

---

## 架构

```mermaid
flowchart LR
    A((LuCI\nBrowser)) -->|JSON-RPC| B[rpcd backend]
    T((Telegram)) -->|Bot API| TG[telegram bot]

    B --> C{Query or\nAction?}
    TG --> C

    C -->|query| D[/Monitoring/]
    C -->|action| E[/Control/]

    D --> F[(conntrack)]
    D --> G[(iw / brctl)]
    D --> N[(ARP / DHCP)]

    E --> H[nftables]
    E --> I[tc / HTB]
    E --> J[hostapd]

    I --> M[(shapes.json)]
    H --> R[(rules.json)]
    M -.->|boot restore| I
    R -.->|boot restore| H

    E --> LOG[Activity Log]
    LOG --> S[(file)]
    LOG --> SL[(syslog)]
```

前端通过 ubus 与 ucode 版 rpcd 插件通信，插件调用 `trafficctl` CLI（ucode）。Telegram 机器人通过长轮询提供并行的远程控制。CLI 命令分为两组：**监控**（只读，数据来自 conntrack、ARP、DHCP 租约与无线子系统）与**控制**（通过 nftables、tc 类或 Wi-Fi MAC 过滤写入规则）。所有变更操作记录到本地文件并可选写入 syslog。规则可通过 hotplug 脚本选择跨重启保留。

---

## 项目结构

| 路径 | 作用 |
|------|------|
| `luci-app-trafficctl/htdocs/.../view/trafficctl/status.js` | 设备页 — ES5，无依赖 |
| `luci-app-trafficctl/htdocs/.../view/trafficctl/{rules,history,portfw,notify,settings}.js` | 其余页面 |
| `luci-app-trafficctl/htdocs/.../view/trafficctl/status.css` | 前端样式 |
| `luci-app-trafficctl/htdocs/.../resources/trafficctl/common.js` | 各视图共享模块：样式加载、RPC 声明、速率格式化 |
| `luci-app-trafficctl/root/usr/share/rpcd/ucode/luci.trafficctl.uc` | rpcd 插件（rpcd-mod-ucode）——JSON-RPC 分发 |
| `luci-app-trafficctl/root/usr/share/rpcd/acl.d/` | ACL 权限定义 |
| `trafficctl/Makefile` | 后端包：`trafficctl` 安装 `trafficctl/files/`，`trafficctl-telegram` 安装 `trafficctl/files-telegram/` |
| `trafficctl/files/usr/sbin/trafficctl` | 后端 CLI（ucode）：所有监控与控制命令，stdout 输出 JSON |
| `trafficctl/files/usr/share/ucode/trafficctl/*.uc` | 模块：lib、net、ctl、report、limit、shape、portfw、cut、history、notify、**conntrack（E5 适配新增）** |
| `trafficctl/files-telegram/usr/share/ucode/trafficctl/telegram.uc` | Telegram 机器人（长轮询）：命令、设备菜单、操作（`trafficctl-telegram` 包） |
| `trafficctl/files-telegram/usr/libexec/trafficctl/trafficctl-telegram.uc` | 机器人入口，由 init 脚本与 `trafficctl telegram` 调用 |
| `trafficctl/files-telegram/etc/init.d/trafficctl-telegram` | 机器人 procd init 脚本 |
| `trafficctl/files/usr/share/ucode/trafficctl/notify.uc` | 通知事件与发送器（ubus、hotplug、Telegram、ntfy、webhook、邮件） |
| `trafficctl/files/etc/init.d/trafficctl-notify` | 新/已知设备扫描的 procd init 脚本 |
| `trafficctl/files/etc/hotplug.d/iface/99-trafficctl-shapes` | 开机恢复：LAN 起来时运行 `trafficctl restore`（阻断、限速、整形、端口控制、保留的断网） |
| `trafficctl/files/etc/hotplug.d/dhcp/99-trafficctl-newdevice` | 通过 DHCP 事件即时发现新设备 |
| `trafficctl/files/www/cgi-bin/trafficctl-metrics` | Prometheus 抓取端点（CGI） |
| `Makefile` | OpenWrt 包构建 |
| `docs/`、`e5/` | 扩展文档（架构、API、兼容性、E5 适配）；`e5/apply-e5.sh` 为真机一键适配脚本 |

---

## 文档

| 文档 | 说明 |
|----------|-------------|
| [docs/E5.md](docs/E5.md) | **荣悦 E5 适配说明：内核差异、适配改动、构建与验证** |
| [ARCHITECTURE.md](docs/ARCHITECTURE.md) | 组件图、数据流时序、tc/HTB 层级、安全模型 |
| [API.md](docs/API.md) | 全部 rpcd 方法、脚本参数、JSON 输出格式 |
| [COMPATIBILITY.md](docs/COMPATIBILITY.md) | OpenWrt 版本矩阵与已知限制 |
| [DEVELOPMENT.md](docs/DEVELOPMENT.md) | 开发环境、部署命令、代码风格、调试 |

---

## 参与贡献

欢迎贡献。请遵循：

1. Fork 仓库并创建特性分支。
2. 至少在一台真实 OpenWrt 设备上测试。
3. 前端保持纯 ES5 JavaScript——不使用打包器、npm 或转译；视图间共享的代码放在 `resources/trafficctl/common.js`。
4. 后端为 ucode；其余 shell 脚本（init、hook、CGI）须兼容 POSIX sh（BusyBox ash/dash）。
5. CLI 命令向 stdout 输出 JSON。

### 代码风格

- **JavaScript**：ES5 语法（兼容 LuCI）、`'use strict'`、无外部依赖。
- **ucode**：校验所有 IP 输入，仅输出 JSON；公共辅助函数放在 `lib.uc`。
- **Shell**：POSIX `/bin/sh`。

---

## 许可证

基于 Apache License, Version 2.0 授权。全文见 [LICENSE](LICENSE)。

Copyright 2024-2026 Denis Iusupov。
