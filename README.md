# CarrierSwitch

[![CI](https://github.com/campsv/CarrierSwitch/actions/workflows/ci.yml/badge.svg)](https://github.com/campsv/CarrierSwitch/actions/workflows/ci.yml)
[![License: GPL-3.0-or-later](https://img.shields.io/badge/license-GPL--3.0--or--later-blue.svg)](LICENSE)
[![Latest release](https://img.shields.io/github/v/release/campsv/CarrierSwitch?label=release)](https://github.com/campsv/CarrierSwitch/releases)

把原帖的步骤做成一个 iOS App：**选择卡1 或卡2**，备份该卡的 `CarrierNBundle.bundle` 符号链接，改成指向 **CMCC、CMHK、CTM** 或 **NonPublicNetwork**，回读校验，最后可选把 `BundleLinks` 目录锁到 `0555`。重启 iPhone 后生效。

> **免责声明：外卡测速专项，出问题自己解决，别找任何人。**

![CarrierSwitch 主界面](Docs/home.png)

> 这不是 Apple 官方支持的做法，也不是越狱工具。它不提供 carrier bundle 文件，只修改设备上已有的符号链接。请先看完[兼容性与限制](#兼容性与限制)。

## 下载

构建产物不放进 git 历史，统一放在 [GitHub Releases](https://github.com/campsv/CarrierSwitch/releases/latest)。

> 如果 1.5.0 在你的设备或场景下遇到问题，可回退到经过测试可用的 **[v1.2.3](https://github.com/campsv/CarrierSwitch/releases/tag/v1.2.3)**。

| 文件 | 用途 | 安装方式 |
| --- | --- | --- |
| [CarrierSwitch.ipa](https://github.com/campsv/CarrierSwitch/releases/latest/download/CarrierSwitch.ipa) | 双通道版（App Group：worse_query 优先，hotd0g 回退） | 用 AltStore / SideStore / Sideloadly 等用你的证书重签；签名为 App Group 授权后安装 |
| [CarrierSwitch-hotd0g-only.ipa](https://github.com/campsv/CarrierSwitch/releases/latest/download/CarrierSwitch-hotd0g-only.ipa) | 无 App Group 的备选版（只走 hotd0g） | 签名器不能授权 App Group 时使用 |
| [CarrierSwitch-trollstore.tipa](https://github.com/campsv/CarrierSwitch/releases/latest/download/CarrierSwitch-trollstore.tipa) | TrollStore 版（no-sandbox 直写） | 分享给 TrollStore 安装；不要拿去普通自签 |
| [源码 zip](https://github.com/campsv/CarrierSwitch/archive/refs/tags/v1.5.0.tar.gz) | 对应源码（GPL 合规） | 解压后按「从源码构建」操作 |

版本 **1.5.0 (10)**，Bundle ID `com.aaron.carrierswitch`，最低系统 iOS 15.0，arm64。SHA-256 见 [Releases](https://github.com/campsv/CarrierSwitch/releases/latest) 中的 `SHA256SUMS.txt`。

## 两条访问链：worse_query + hotd0g

App 内嵌的是 WQ Files 的两套访问层，不是只留了名字。标准版的逻辑是 **Automatic：先 worse_query，失败后 hotd0g**。

| 版本 | 签名 entitlement | 实际访问顺序 |
| --- | --- | --- |
| `CarrierSwitch.ipa` | `com.apple.security.application-groups` = `group.com.aaron.carrierswitch` | `wq_grant` 先用 worse_query；iOS 版本不支持、Apple 已修补或 token 失败时自动回退 hotd0g |
| `CarrierSwitch-hotd0g-only.ipa` | 无 App Group | 只走 hotd0g；给无法在描述文件里授权 App Group 的签名器 |
| `CarrierSwitch-trollstore.tipa` | no-sandbox / platform-application | 不依赖上述两条，直接读写 |

依据 WQ Files 的公开兼容说明，worse_query 的适用范围是 iOS 26.0–26.7.3 和 27.0–27.3 beta 1；iOS 27.3 beta 2+ 被 Apple 修补后自动落到 hotd0g。hotd0g 的 `mobile/Library` 访问在 iOS 27 可用，iOS 15–18 会被拒绝（所以那些系统请用 TrollStore 版）。WQ Files 的兼容入口：<https://github.com/kolbicz/WQFiles#what-hotd0g-reaches>。

进「信息与诊断」可以直接看到：

- `worse_query` 是否在这个进程里可用；
- App Group 的实际值；
- hotd0g 状态、FileProvider 中转标记、以及 `wq_grant` 日志。

标准版第一次打开时会自动尝试两条链路。若最终仍显示「尚未取得文件访问权限」，按提示选择「我的 iPhone」里的一个文件作 hotd0g 的 FileProvider 中转；App 不会读取或上传它。hotd0g-only 版和 iOS 27.3+ 的 hotd0g 回退也可能需要这个文件夹。

## 四个切换目标

不同 iOS 版本的 carrier bundle 目录有数字名和运营商名两种布局。App 按下列顺序找第一个存在的目录，再创建符号链接：

| 目标 | 显示代码 | 候选路径（都在 `/System/Library/Carrier Bundles/iPhone/` 下） |
| --- | --- | --- |
| 中国移动 CMCC | `46000` | `46000`、`CMCC_cn.bundle` |
| CMHK（中国移动香港） | `45412` | `45412`、`CMCC_hk.bundle` |
| CTM（澳门电讯） | `45501` | `45501`、`CTM_mo.bundle` |
| NonPublicNetwork | 通用配置 | `NonPublicNetwork.bundle` |

例如卡1 当前指向 `45412` 或 `CMCC_hk.bundle` 都能识别成 CMHK。原帖第 12 步的建议仍保留：高通基带优先选 NonPublicNetwork。App 不会自动判断基带，也不会假装知道你的手机该选哪一个。

![卡2 的当前指向和四个目标](Docs/home-slot2.png)

## 自动识别当前蜂窝数据卡

从 iOS 16.4 起，公开的 `CTCarrier.serviceSubscriberCellularProviders` 只返回占位值（`--` / `65535`），不能用。1.2.1 改为优先调用 CoreTelephony 的订阅接口：

- `CoreTelephonyClient` 的 `getCurrentDataSubscriptionContextSync:` 返回当前数据订阅的 `CTXPCServiceSubscriptionContext`；其中 `slotID` 为 1 时对应卡1、为 2 时对应卡2。
- 如果这个接口没给结果，就读取 `getSubscriptionInfoWithError:` 的 `subscriptions`，用各上下文的 `userDataPreferred` 和数据卡标记判断。
- 再不行就用 `CTTelephonyNetworkInfo` 的 `descriptors`（含 container 递归），按仍可用的 `dataServiceIdentifier` 找到对应 descriptor，其 `instance` 即卡槽号；最后也会尝试从 service identifier 的末段解析 1/2。
- 这些都不行时才回退到旧的 CTCarrier 运营商匹配；占位值会被拒绝，不再显示「当前数据卡是 --（6553565535）」。

识别成功时自动选中数据卡，并显示「当前蜂窝数据卡：卡X · 运营商（自动识别）」。如果你手动改选另一张卡，会出现「用数据卡」按钮切回来。无法取得可信结果时，提示手动选择卡槽。识别依据（例如 `current-data-context`）会写进「信息与诊断」。

这里自动选的是**当前用于蜂窝数据的卡**；若两张卡都开着，iOS 本来就有两条活跃线路。`CoreTelephonyClient` 是系统自带但不公开的 API；如果后续系统改变它的行为，或调用失败，App 会退回手动选择。

![自动识别蜂窝数据卡](Docs/home-auto-detect.png)

## 使用步骤

1. 在系统里完成双卡设置：设置 → 蜂窝网络 → 蜂窝数据，选好蜂窝数据卡。
2. 安装并打开 CarrierSwitch。
3. App 会先按当前蜂窝数据卡自动选中卡槽；识别不出来时可以手动选择 **卡1** 或 **卡2**。上方大卡片和下面的目标列表都会切到所选卡；请确认当前指向与你选的一致。只修改所选卡的 `Carrier1Bundle.bundle` / `Carrier2Bundle.bundle`，另一张卡的链接不动。
   需要换卡时，用主卡片下方的 **BundleLinks 总开关**：关闭=锁定 `0555`（切卡按钮不可用）；打开=临时解锁 `0755`，才能开始切卡。下方 **切换后锁定 BundleLinks** 保持开启时，切换成功后会自动锁回 `0555`，总开关也随之回到关闭。
4. 选择目标：**中国移动、CMHK、CTM、NonPublic** 四选一。
5. 勾选三条确认。建议保留 **切换后锁定 BundleLinks**。点 **备份并切换到 …**，在确认框里再次确认。
6. 看到「切换完成」后 **重启 iPhone**。重启前不保证新配置已经生效。

卡1 / 卡2 的界面：

| 卡1（CMHK） | 卡2（CTM） |
| --- | --- |
| ![卡1 主界面](Docs/home.png) | ![卡2 主界面](Docs/home-slot2.png) |

| 无访问权限 | 页面下半部分（切换前，已有备份） |
| --- | --- |
| ![需要文件访问权限](Docs/needs-access.png) | ![页面下半部分](Docs/home-bottom.png) |

| 切换完成 | 全部历史备份 | 诊断（含自动识别行） |
| --- | --- | --- |
| ![切换完成](Docs/success.png) | ![全部历史备份](Docs/all-backups.png) | ![诊断](Docs/diagnostics.png) |

深色模式：[home-dark.png](Docs/home-dark.png)。截图来自模拟器的 DEBUG 演示数据，不是真机信号状态。

## 备份与恢复

- 每次切换某张卡前，App 会把该卡当前的符号链接改名成类似
  `Carrier1Bundle.bundle.carrierswitch-20261219-163900-6D5431.bak` 的备份（卡2 对应 `Carrier2Bundle.bundle…`）。它仍然是一个符号链接，不会复制 carrier bundle 本体。
- **每张卡只保留最新一份自动备份**：新链接写入并回读通过后，才清理这张卡更早的自动备份；切换失败时不清理。因此连续切换两次后，最初的配置不再有备份。如果它不在四个目标之内，请先手工备份。
- 只清理 App 自己生成的备份符号链接（`.carrierswitch-….bak` 和 `.carrierswitch.replaced-…`），手工备份不会被自动删除。
- 旧版本留下的多份自动备份会在下次切换或恢复成功后清理，也可以在「查看全部历史备份」里点「删除旧的自动备份」立即清理。每份备份（包括手工备份）也能单独删除，删除后无法找回。
- 删除的只是备份符号链接，不影响当前配置和 carrier bundle 本体。当前链接缺失或不是符号链接时不能删除备份。目录锁在 `0555` 时会临时解锁，删完再锁回。
- 两张卡的备份记录和列表分开。卡2 的操作不会把卡1 的备份当成自己的。
- 主页「备份与恢复」里可直接恢复；「查看全部历史备份」只显示所选卡的备份，也会列出之前手工留下、名字以 `CarrierNBundle.bundle.` 开头的备份符号链接。
- 恢复不会删除当前配置：当前 `CarrierNBundle.bundle` 会先另存为
  `CarrierNBundle.bundle.carrierswitch.replaced-…`，然后再把所选的备份改回 `CarrierNBundle.bundle`。
- 如果 BundleLinks 被锁到 `0555`，恢复时会先临时解锁再操作；成功后把目录权限恢复到切换前记录的值（从历史列表恢复手工备份时默认 `0755`）。
- 备份记录按卡槽存在 App 的 `UserDefaults`。即使重装 App 丢了记录，备份符号链接还在 BundleLinks 里，可从「查看全部历史备份」找回。

安全保护：

- 当前 `CarrierNBundle.bundle` 不是符号链接时直接拒绝，不会覆盖真实目录。
- 备份名已存在时拒绝覆盖。目标候选目录能被列出、且确实没有对应 name 时才拒绝；这台设备的 `hotd0g` 无法读取 `/System/Library/Carrier Bundles/iPhone` 时，不会再把“无法 stat”误报成“文件不存在”，而是按候选顺序（先原帖路径 `46000` / `45412` / `45501`，再 iOS 27 的命名目录）写入并显示“无法预先确认目标”的警告。

顶部的 **BundleLinks 总开关** 是切卡权限闸门，只修改该目录的权限位（关闭时为 `0555` 只读锁定，打开时为 `0755` 可写）。锁定状态下切卡按钮会显示「请先打开上方总开关」并禁用。切换成功后，下方“切换后锁定 BundleLinks”若开启（默认开启），目录会自动锁回 `0555`，总开关也自动回到关闭；需要再次切卡时随时打开即可。它不会改任何 Carrier 链接或其它卡。

### 锁住 0555 后无法解锁

打开总开关会调用权限修改把目录解锁；部分只有 hotd0g 的设备可能在这里得到 `Operation not permitted (errno 1)`：这是目录权限/访问通道限制，不是目标 Carrier bundle 的问题。1.2.2 起会在锁定前做一次权限探测，无法确认之后能解锁就不锁。如果总开关无法解锁，请用文件管理器把 `/private/var/mobile/Library/Carrier Bundles/BundleLinks` 的权限改回 `0755`（必要时把上级 `Carrier Bundles` 也设为 `0755` 并应用到子项）后再打开总开关。
- 写入后回读校验。中途失败会尝试把原链接改回去；失败信息会显示回滚是否成功。
- 不开放任意路径输入；只提供四个目标。
- App 不发起网络请求，不上传诊断内容，不做遥测。

## 原帖步骤对照

| 原帖 | CarrierSwitch |
| --- | --- |
| 1 设置 CMHK 为上网卡 | 保留为手动步骤和确认清单 |
| 2 下载 Acrobat | 不需要 |
| 3 下载 WQ Files | 不需要（worse_query + hotd0g 访问层已内置） |
| 4 备份原 `Carrier1Bundle.bundle` | 自动备份所选卡的 `CarrierNBundle.bundle` |
| 5–9 Acrobat / 文件 / 符号链接搬运 | 自动创建、放置并校验符号链接 |
| 10 关闭 BundleLinks 写权限 | 默认自动设为 `0555`，可关闭 |
| 11 重启手机 | App 显示重启提示；本 App 不自动重启 |
| 12 改用 NonPublicNetwork | Target 选项 `NonPublic` |

## 兼容性与限制

- **双通道版 (`.ipa`)** 需要签名器保留 App Group entitlement。用 AltStore / SideStore / Impactor 的 Apple ID 签名通常可以；若证书或描述文件不能带 App Group，请改用 `CarrierSwitch-hotd0g-only.ipa`，否则可能报 entitlement 错误。
- 两条链路都不能保证在所有系统上打开 `/private/var/mobile/Library`。按 WQ Files 当前公开测试：**iOS 26–27 由 worse_query 覆盖，iOS 27 的 hotd0g 可作回退；iOS 15–18 的 hotd0g 打不开 mobile/Library**，只能用设备本来就支持的 TrollStore 版本（no-sandbox 版）。iOS 27.3 beta 2+ 的 worse_query 回退到 hotd0g，需要 FileProvider 中转。
- 标准版签名器必须把 `application-identifier` 的 Bundle ID 写成实际安装的 `com.aaron.carrierswitch`；否则 hotd0g 的 Siri XPC 可能拒绝连接（诊断日志会显示原因）。把 App 的 Bundle ID 改掉时，请让两者保持一致。
- iOS 更新可能封掉访问通道。诊断页能看到 worse_query 是否可用、App Group 是否带上、hotd0g 状态和 token 日志。
- 只改符号链接，不保证基带、信号、VoLTE、热点或运营商设置会符合预期。有锁机、监管/企业设备、不能承受无服务风险时不要用。
- 与原帖一致，这里只修改所选卡的 `CarrierNBundle.bundle`；不修改同目录下可能存在的 `OperatorNBundle.bundle`，也不自动重启手机。

## 已验证与未验证

在本机（macOS 27.2.1，Xcode 27.2，iPhone 17 的 iOS 27.2 模拟器）验证了；详细记录见 [VERIFICATION.md](VERIFICATION.md)：

- 主机端文件引擎测试：**170 项检查**（`Scripts/test_host.sh`），主分支每次更新都由 GitHub Actions 在 macOS 上运行。覆盖卡2 独立切换/备份隔离、候选路径解析、卡槽链接名校验、无法读取目标目录时的回退，目录锁/解锁，以及自动清理和手动删除备份。
- **1.4.0 的 6 条 XCUITest 全部通过**：卡1切换、卡2 → CMHK 切换、自动识别当前数据卡并用「用数据卡」切回、总开关锁定拦截与解锁后自动锁回、无权限→诊断、历史备份→恢复。1.5.0 新增 1 条删除备份的 XCUITest，目前没有运行记录。
- Release arm64 构建成功；三个包分别经过 `codesign --verify --deep --strict`；App Group、空 entitlement、TrollStore entitlement 均已回读检查。

**真机覆盖有限**：开发期间在一台 iPhone 17 Pro（iOS 27.3）上看到过自动识别与切换成功，但只有一个系统版本的反馈。真机上的 worse_query / hotd0g、重启后的运营商显示和网络效果仍需按你的设备确认；模拟器无法验证 private sandbox escape，也无法验证真实的 carrier bundle。

## 从源码构建

需要 Xcode 27.x、XcodeGen 和 Python 3 + Pillow（仅重新生成图标时需要）。

```bash
cd CarrierSwitch
xcodegen generate
./Scripts/test_host.sh
./Scripts/build_ipa.sh
```

`build_ipa.sh` 会生成 `dist/CarrierSwitch.ipa`、`dist/CarrierSwitch-hotd0g-only.ipa`、`dist/CarrierSwitch-trollstore.tipa`。重新生成图标：

```bash
/path/to/python3 Scripts/make_icon.py
```

`project.yml` 已包含 macOS 26+ 上 Swift 宏插件在 `swift-plugin-server` 里报 “malformed response” 的已知构建变通：`-Xfrontend -disable-sandbox`。它只影响编译期宏插件，不影响 App 的沙盒或运行时权限。

UI 测试需要一台已启动的模拟器：

```bash
xcodebuild test \
  -project CarrierSwitch.xcodeproj -scheme CarrierSwitch \
  -destination 'platform=iOS Simulator,id=<UDID>' \
  -derivedDataPath .build/DerivedData \
  CODE_SIGNING_ALLOWED=NO
```

在部分系统版本上，`xcodebuild test` 还需要终端（或当前测试进程）创建伪终端的权限，否则 XCTest runner 会报 `Pseudo Terminal Setup Error`；这是测试环境问题，不影响构建 IPA。

## 目录结构

- `CarrierSwitch/App/`：SwiftUI 界面、状态机和诊断页。
- `CarrierSwitch/Engine/`：文件引擎（按卡槽检查、候选目标解析、切换、锁定、恢复）。
- `Vendor/WQAccess/`：未修改的 WQ Files 访问层子集（含 worse_query 与 hotd0g），见[第三方说明](THIRD_PARTY_NOTICES.md)。
- `Tests/`：主机文件测试和 XCUITest。
- `Scripts/`：构建、IPA 打包、图标生成、主机测试。
- `Docs/`：模拟器截图。
- `dist/`：本地构建产物（已被 `.gitignore` 排除，发布时上传到 GitHub Releases）。

## 项目文档

- [ROADMAP.md](ROADMAP.md)：项目定位、原则和后续方向
- [CHANGELOG.md](CHANGELOG.md)：版本记录
- [CONTRIBUTING.md](CONTRIBUTING.md)：参与方式与本地验证
- [SECURITY.md](SECURITY.md)：敏感信息与安全问题
- [Docs/ARCHITECTURE.md](Docs/ARCHITECTURE.md)：代码结构与设计约束
- [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)：worse_query / hotd0g / WQ Files 来源

## 许可证

本项目以 **GPL-3.0-or-later** 发布，许可证全文见 [LICENSE](LICENSE)。GPL 要求分发二进制时提供对应源码；源码就在本仓库，第三方来源与许可见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

与 Apple、CMHK、中国移动、CTM 均无关联。
