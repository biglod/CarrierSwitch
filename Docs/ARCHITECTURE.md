# Architecture

## 目录

| 路径 | 职责 |
| --- | --- |
| `CarrierSwitch/App/ContentView.swift` | 主界面：总开关、卡槽、目标、确认步骤、备份入口 |
| `CarrierSwitch/App/CarrierSwitchModel.swift` | 状态、自动识别、权限状态、操作编排 |
| `CarrierSwitch/Engine/CarrierEngine.m` | 文件引擎：检查链接、候选路径、切换、回滚、恢复、目录权限 |
| `CarrierSwitch/Engine/CarrierTelephony.m` | CoreTelephony 订阅/描述符探测，查当前蜂窝数据槽位 |
| `Vendor/WQAccess/` | WQ Files 的沙盒访问子集（worse_query / hotd0g） |
| `Tests/CarrierEngineTests.m` | 真实符号链接/目录权限的主机测试 |
| `Tests/UITests/` | SwiftUI 流程的 XCUITest |

## 读取流程

`CarrierSwitchModel.refresh()` 在后台调用：

1. `CSInspectWorkspace(path, Carrier1Bundle.bundle)` 和 `Carrier2Bundle.bundle`，得到两个卡槽各自的链接状态、备份列表、目录权限和访问链路状态。
2. `CSDetectActiveDataSlot()`：先用 `CTXPCServiceSubscriptionContext`，再读 `CTTelephonyNetworkInfo.descriptors`，尝试确定当前蜂窝数据槽位。
3. 回到主线程更新状态；自动识别只有在遇到明确的槽位时才自动选中。

全程只读。模型不在后台写 carrier 路径。

## 切换不变量

写操作只在用户确认且总开关已打开时发生：

1. `canSwitch` 要求：文件访问就绪、所选链接是符号链接、三条确认已勾选、当前目标不是待切目标、**目录未锁定**。
2. 引擎为所选卡备份原链接（同一目录内 rename，先校验身份）。
3. 创建新的临时符号链接 → 原子改名到 `CarrierNBundle.bundle` → 回读。
4. 任一步失败都尝试恢复原链接；结果里返回 rollback 状态。
5. 回读通过后，清理该卡更早的自动备份，只留最新一份；手工备份不动，清理失败只算警告。
6. 成功后如果“切换后锁定”开启，本地把目录设回 `0555`；模型重新刷新后，总开关自动显示关闭。

`CSDeleteBackups` 只在用户确认后删除所选卡列表内的备份符号链接，先核对全部名字和当前链接，再动手；不跟随链接，目录原来锁定的会锁回。

引擎只接受 `Carrier1Bundle.bundle` 和 `Carrier2Bundle.bundle`；不碰另一张卡，也不碰 `OperatorNBundle.bundle`。

## 总开关与权限

- “BundleLinks 总开关”是切卡权限闸门，不是链接状态。
- 关闭 = 目录 `0555`（无写权限）；打开 = 目录 `0755`（所有者可写）。
- 总开关打开后才能按 `switch-button`；锁定态显示“请先打开上方总开关”。
- 每次操作结束后从真实 `stat`/`CSInspectWorkspace` 重新读取权限，不把 UI 布尔值当作权限事实。
- 旧的“切换后锁定 BundleLinks”仍只保存切换成功后是否自动锁回。
- 在真正锁定前，引擎会对当前模式做一次无副作用的 chmod 探测，避免某条访问通道能锁却不能解锁。

## 目标解析

候选路径按 iOS 版本差异排序：

- CMCC：`46000` → `CMCC_cn.bundle`
- CMHK：`45412` → `CMCC_hk.bundle`
- CTM：`45501` → `CTM_mo.bundle`
- NonPublic：`NonPublicNetwork.bundle`

如果 `/System/Library/Carrier Bundles/iPhone` 在 hotd0g 下不可读，不能把“无法 stat”当成“文件不存在”；仍按候选顺序写入并在警告中标注无法预先确认。

## 访问层

`Vendor/WQAccess` 是未修改的 WQ Files 0.9.75 子集，见第三方说明。app 内通过 `wq_grant` 在 worse_query 与 hotd0g 之间自动选择；`worse_query` 在现代 iOS 上被修补时自然回退 hotd0g。沙盒扩展不能覆盖 Unix 属主/权限，因此目录属主、mode 和 flag 都会出现在诊断里。

## 测试边界

- 主机测试用真实符号链接和目录，覆盖切换、回滚、权限、备份隔离、候选解析、总开关 API。
- XCUITest 用 DEBUG 演示数据覆盖 UI 状态机，不发真实 sandbox token。
- 真机上的具体 carrier/网络效果与私有 API 行为需要在目标设备上验证。
