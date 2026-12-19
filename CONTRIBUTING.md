# Contributing

欢迎 issue 和 pull request。

## 先看这些

- [README.md](README.md)：使用限制、签名和兼容性
- [ROADMAP.md](ROADMAP.md)：当前范围与非目标
- [Docs/ARCHITECTURE.md](Docs/ARCHITECTURE.md)：模块边界与安全不变量
- [SECURITY.md](SECURITY.md)：不要公开发布凭据或个人设备标识

## 本地验证

需要 Xcode 27.x 和 XcodeGen。

```bash
xcodegen generate
./Scripts/test_host.sh
```

UI 测试需要已启动的模拟器：

```bash
xcodebuild test \
  -project CarrierSwitch.xcodeproj -scheme CarrierSwitch \
  -destination 'platform=iOS Simulator,id=<UDID>' \
  -derivedDataPath .build/DerivedData \
  CODE_SIGNING_ALLOWED=NO
```

如果修改了文件引擎或锁定逻辑，请同时补充主机测试。若修改了界面，请检查 `Docs/` 中的截图是否需要更新。

## 不要提交

- Apple 开发者证书、`.p12`、`.mobileprovision`、密码或 token
- 电话号码、ICCID、IMEI、序列号、设备 UDID 或未脱敏的完整日志
- carrier bundle / IPCC 文件，或从系统提取的 Apple 配置
- 构建产物（`dist/` 已被 `.gitignore` 排除，发布用 GitHub Releases）

## 合规

- 本项目以 GPL-3.0-or-later 发布，提交即表示同意以相同许可证发布。
- `Vendor/WQAccess/` 是 WQ Files 的 GPL 访问层子集；改动时保留其版权声明并更新 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
- 不要加入绕过激活锁、监管限制、锁机或付费网络限制的功能。
- 保持小范围提交，说明测试结果与可能影响。
