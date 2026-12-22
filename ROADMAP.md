# CarrierSwitch roadmap

> 外卡测速专项，出问题自己解决，别找任何人。

## 定位

CarrierSwitch 是一个给双卡 iPhone 用的 carrier bundle 链接切换器：让已经存在于设备上的 `46000` / `45412` / `45501` / `NonPublicNetwork.bundle` 之间切换 `Carrier1Bundle.bundle` 或 `Carrier2Bundle.bundle` 的指向。

它不是运营商解锁工具，不提供 carrier bundle 文件，不保证信号、数据、VoLTE 或热点，也不自动重启手机。

## 设计原则

1. **只碰该碰的**：只改所选卡槽的 `CarrierNBundle.bundle` 链接，以及 `BundleLinks` 的权限位。
2. **先备份，后修改**：保存原符号链接，写入后回读校验；失败尝试回滚。
3. **失败就停下**：目标/链接无效、权限不足或名字冲突都拒绝操作，不猜测。
4. **权限默认收紧**：`BundleLinks` 常态为 `0555`；顶部总开关打开时才临时解锁为 `0755`，切卡按钮才可用。
5. **本地优先**：不联网、不上传诊断、不做遥测。
6. **保留上游信用**：worse_query、hotd0g、WQ Files 的来源和 GPL 声明保留在 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

## 当前基线：1.5.0

- 卡1 / 卡2，CMCC / CMHK / CTM / NonPublic 四个目标
- 当前蜂窝数据卡自动识别，失败时回退手动
- `BundleLinks` 总开关：锁定 `0555` / 临时解锁 `0755`
- 切卡成功后按“切换后锁定 BundleLinks”自动锁回，总开关同步关闭
- 切换前备份、恢复、全部历史备份；两张卡的备份按卡槽隔离
- 每张卡只保留最新一份自动备份；历史备份可单独删除或一次清理
- worse_query 优先、hotd0g 回退，以及无沙盒的 TrollStore 变体
- 信息与诊断页、持久化诊断文本（`Documents/CarrierSwitchDiagnostics.txt`）

## 后续方向

这些是方向，不是承诺；任何新能力都不能削弱上面的安全约束。

1. **真机兼容性矩阵**：按 iPhone 型号、iOS 版本、worse_query / hotd0g 路线记录成功与失败，不收集序列号、电话号码、ICCID、IMEI 或签名凭据。
2. **发布自动化**：在 GitHub Actions 中跑主机测试；arm64 设备包仍需要用户自己的签名，不能把证书放进 CI。
3. **诊断可读性**：用户主动导出的诊断摘要，提醒脱敏，减少普通用户排查的门槛。
4. **界面的无障碍与文案**：VoiceOver 标签、对比度、English UI（文档可先双语）。
5. **构建验证**：把模拟器构建加入 CI，并维护 iPhone Duo 模拟器的兼容说明。

## 非目标

- 不提供或分发 Apple 的 carrier bundle / IPCC 文件
- 不尝试绕过锁机、激活锁、监管机构限制或运营商限制
- 不自动修改系统“蜂窝数据”线路，不自动重启
- 不做任意路径编辑器，不触碰同卡槽的 `OperatorNBundle.bundle`
- 不承诺任何速度、信号或网络质量改善

## 版本与发布

- 语义化版本：`MAJOR.MINOR.PATCH`，Xcode project 里另带 build number。
- 每个发布的 tag 为 `vX.Y.Z`。
- GitHub Release 附件：`CarrierSwitch.ipa`、`CarrierSwitch-hotd0g-only.ipa`、`CarrierSwitch-trollstore.tipa`、`SHA256SUMS.txt`。
- 发版前必须跑 `Scripts/test_host.sh` 和 UI 测试，并检查签名 entitlement。
- `main` 是可安装版本的方向；实验性改动先在分支或 issue 讨论。
