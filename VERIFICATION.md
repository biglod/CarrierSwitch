# Verification record

Date: 2026-12-19 (Asia/Shanghai)

Environment:

- macOS 27.2.1, Xcode 27.2 (27B52), Swift 6.4.2
- Simulator: iPhone 17, iOS 27.2 (24B8117), arm64
- No physical iPhone was connected to or modified by this test run.

App version: **CarrierSwitch 1.2.3 (6)**

## Filesystem engine — passed

Command: `./Scripts/test_host.sh`

```
PASS: 109 checks
```

The tests use disposable directories and real symlinks. They cover:

- inspect, switch, read-back and lock to `0555`
- switch without locking and back-to-back switches from a locked directory
- restore with the original directory mode restored to `0755`
- restore from a manually named `Carrier1Bundle.bundle.bak`
- missing target, existing backup name, invalid name, and non-symlink refusal
- directory being read-only during a rejected switch (mode stays `0555`)
- backup list filtering and target discovery
- **card 2 switching independently**: card 1's link is untouched; backup lists are
  scoped per slot; the shared directory lock and restore are handled
- **candidate target resolution**: first existing candidate wins; no candidate
  fails without changing the link
- **unverifiable target fallback**: when the candidate's parent directory cannot
  be read (the real-device `/System` hotd0g case), the guide-order candidate is
  written with a warning instead of being reported as missing
- **lock preflight**: before setting `0555`, a no-op permission change checks
  that the same sandbox route can change the mode again; if that probe fails,
  the switch succeeds without locking the directory
- **link name validation**: only `Carrier1Bundle.bundle` and
  `Carrier2Bundle.bundle` are accepted as slot links

## UI — passed

Command (simulator id above):

```bash
xcodebuild test -project CarrierSwitch.xcodeproj -scheme CarrierSwitch \
  -configuration Debug \
  -destination 'platform=iOS Simulator,id=0ACF9CE4-C24B-4645-A1B7-285858AD33A1' \
  -derivedDataPath .build/DerivedData CODE_SIGNING_ALLOWED=NO
```

Result on the final run: `** TEST SUCCEEDED **`, 5 of 5 tests passed.

| Test | Result | What it exercised |
| --- | --- | --- |
| `testSwitchFlowWithDemoData` | passed | route summary, target card, confirmation alert, success sheet, disabled state after switching |
| `testSlotAndCarrierChoices` | passed | slot 2 selector, CMHK target, confirmation rows, switching card 2 to CMHK, saved backup |
| `testAutoDetectsCurrentDataCard` | passed | auto-selected card 2 from the mocked data-card carrier, manual override to card 1, then "用数据卡" button switching back |
| `testNeedsAccessAndDiagnostics` | passed | permission card, diagnostics sheet open/close |
| `testAllBackupsAndRestoreFlow` | passed | all-backups sheet, confirmation alert, restore success sheet |

These tests run in DEBUG demo mode. They verify UI state and navigation; they do
not issue a real sandbox-extension token. Host tests verify the real filesystem
engine separately. The private CoreTelephony subscription service is not
available in the simulator (no CommCenter), so the auto-detection test uses the
DEBUG `--demo-auto-data-slot2` flag. A standalone simulator smoke test confirmed
`CSDetectActiveDataSlot()` returns `slot = 0` without crashing when the helper is
unavailable; the real subscription path is not exercised.

In this environment `xcodebuild test` needed permission to create its XCTest
pseudo-terminal; without that it fails before the tests start with
`Pseudo Terminal Setup Error`.

## Release artifacts — built and signature-checked

All three packages contain an arm64 iOS device build (not the simulator build):

```
cbe95cf3392deca149297bc03129eda3ae5efec50a9a2845d16c42163762edc6  dist/CarrierSwitch.ipa
1b4d7de30fb33f11e731b3ae84750e1a359d3105059c49f45897590701bbf194  dist/CarrierSwitch-hotd0g-only.ipa
6761dd5ccfce30c28770b625d747113a4600772d05db7d10ec69d29fbc4c0122  dist/CarrierSwitch-trollstore.tipa
```

The archives were extracted to `/tmp`, away from FileProvider xattrs, then
checked with:

```
codesign --verify --deep --strict --verbose=2 Payload/CarrierSwitch.app
```

All three reported `valid on disk` and `satisfies its Designated Requirement`.

Entitlements were read back after extraction:

- **`CarrierSwitch.ipa`** — `com.apple.security.application-groups` containing
  `group.com.aaron.carrierswitch` (no private sandbox entitlements).
  This is what activates worse_query; hotd0g remains the fallback.
- **`CarrierSwitch-hotd0g-only.ipa`** — empty entitlement dictionary.
  No App Group, so the App Group-gated worse_query is inactive and only the
  hotd0g path is available.
- **`CarrierSwitch-trollstore.tipa`** — `application-identifier`,
  `com.apple.developer.team-identifier`,
  `com.apple.private.security.no-sandbox`,
  `com.apple.private.security.storage.AppDataContainers`,
  `platform-application`.

Build metadata is in `dist/BUILD-INFO.txt`; checksums for all files including
the source archive are in `dist/SHA256SUMS.txt`.

## Not verified

- Installation on a physical iPhone.
- The real CoreTelephony subscription paths
  (`CoreTelephonyClient.getCurrentDataSubscriptionContextSync:` /
  `getSubscriptionInfoWithError:` and `CTXPCServiceSubscriptionContext.slotID`,
  plus the `CTTelephonyNetworkInfo.descriptors` / `dataServiceIdentifier`
  instance match). The UI path is covered with mocked demo data; the simulator
  has no CommCenter to exercise the private APIs. The user-supplied iOS
  screenshots showed the old public CTCarrier fallback returning `--` / `65535`;
  1.2.1 no longer uses that value when it is a placeholder.
- Real worse_query or hotd0g grants against
  `/private/var/mobile/Library/Carrier Bundles/BundleLinks` under a real
  provisioning profile. On the simulator the sandbox-escape calls are inactive
  by design and the DEBUG demo data marks worse_query as "available".
- The real carrier behaviour after reboot (operator name, data, VoLTE, etc.).

The compatibility notes in the README are taken from the public WQ Files
documentation (worse_query iOS 26–27.3 beta 1; hotd0g iOS 27 for `mobile/Library`)
and the simulator tests; they are not a real-device guarantee.
