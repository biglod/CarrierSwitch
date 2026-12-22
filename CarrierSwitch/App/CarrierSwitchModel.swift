import Foundation
import CoreTelephony
import Darwin
import SwiftUI
import UIKit

enum CarrierTarget: String, CaseIterable, Identifiable {
    case cmcc
    case cmhk
    case ctm
    case nonPublic

    var id: String { rawValue }

    /// iOS releases have used numeric folders and named bundles over time.
    /// Try the original numeric paths first, then the named iOS 27 layout.
    var candidatePaths: [String] {
        switch self {
        case .cmcc:
            return [CSCMCCBundlePath, CSCMCCNamedBundlePath]
        case .cmhk:
            return [CSCMHKBundlePath, CSCMHKNamedBundlePath]
        case .ctm:
            return [CSCTMBundlePath, CSCTMNamedBundlePath]
        case .nonPublic:
            return [CSNonPublicBundlePath]
        }
    }

    var path: String { candidatePaths[0] }

    static func from(path: String?) -> CarrierTarget? {
        guard var path, !path.isEmpty else { return nil }
        while path.count > 1 && path.hasSuffix("/") { path.removeLast() }
        let name = (path as NSString).lastPathComponent
        switch name {
        case "46000", "CMCC_cn.bundle":
            return .cmcc
        case "45412", "CMCC_hk.bundle":
            return .cmhk
        case "45501", "CTM_mo.bundle":
            return .ctm
        case "NonPublicNetwork.bundle":
            return .nonPublic
        default:
            return nil
        }
    }

    var title: String {
        switch self {
        case .cmcc: return "中国移动"
        case .cmhk: return "CMHK"
        case .ctm: return "CTM"
        case .nonPublic: return "NonPublic"
        }
    }

    var shortName: String {
        switch self {
        case .cmcc: return "CMCC"
        case .cmhk: return "CMHK"
        case .ctm: return "CTM"
        case .nonPublic: return "NonPublic"
        }
    }

    var code: String {
        switch self {
        case .cmcc: return "46000"
        case .cmhk: return "45412"
        case .ctm: return "45501"
        case .nonPublic: return "通用配置"
        }
    }

    var subtitle: String {
        switch self {
        case .cmcc: return "中国内地 · 标准配置"
        case .cmhk: return "中国移动香港"
        case .ctm: return "澳门电讯"
        case .nonPublic: return "高通基带优先 · 更通用"
        }
    }

    var iconName: String {
        switch self {
        case .cmcc: return "antenna.radiowaves.left.and.right"
        case .cmhk: return "building.2.fill"
        case .ctm: return "globe.asia.australia.fill"
        case .nonPublic: return "square.stack.3d.up.fill"
        }
    }

    var accent: Color {
        switch self {
        case .cmcc: return Color(red: 0.16, green: 0.45, blue: 0.98)
        case .cmhk: return Color(red: 0.86, green: 0.26, blue: 0.40)
        case .ctm: return Color(red: 0.00, green: 0.53, blue: 0.73)
        case .nonPublic: return Color(red: 0.38, green: 0.31, blue: 0.90)
        }
    }

    var secondaryAccent: Color {
        switch self {
        case .cmcc: return Color(red: 0.08, green: 0.68, blue: 0.76)
        case .cmhk: return Color(red: 0.96, green: 0.49, blue: 0.30)
        case .ctm: return Color(red: 0.12, green: 0.68, blue: 0.62)
        case .nonPublic: return Color(red: 0.14, green: 0.68, blue: 0.62)
        }
    }
}

enum CarrierSlot: Int, CaseIterable, Identifiable {
    case one = 1
    case two = 2

    var id: Int { rawValue }
    var title: String { "卡\(rawValue)" }
    var linkName: String {
        switch self {
        case .one: return CSCarrier1LinkName
        case .two: return CSCarrier2LinkName
        }
    }
}

struct CarrierDescriptor {
    let shortName: String
    let fullName: String
    let code: String
    let iconName: String

    static let unknown = CarrierDescriptor(
        shortName: "未知配置",
        fullName: "尚未识别",
        code: "未检测",
        iconName: "questionmark.circle"
    )

    static func from(target: CarrierTarget) -> CarrierDescriptor {
        switch target {
        case .cmcc:
            return CarrierDescriptor(shortName: "CMCC", fullName: "中国移动", code: "46000", iconName: target.iconName)
        case .cmhk:
            return CarrierDescriptor(shortName: "CMHK", fullName: "CMHK", code: "45412", iconName: target.iconName)
        case .ctm:
            return CarrierDescriptor(shortName: "CTM", fullName: "CTM", code: "45501", iconName: target.iconName)
        case .nonPublic:
            return CarrierDescriptor(shortName: "NonPublic", fullName: "NonPublicNetwork", code: "通用配置", iconName: target.iconName)
        }
    }

    private static func normalized(_ path: String) -> String {
        var value = path
        while value.count > 1 && value.hasSuffix("/") { value.removeLast() }
        return value
    }

    static func describe(_ target: String?) -> CarrierDescriptor {
        guard let target, !target.isEmpty else { return .unknown }
        let name = (normalized(target) as NSString).lastPathComponent
        switch name {
        case "46000", "CMCC_cn.bundle":
            return from(target: .cmcc)
        case "45412", "CMCC_hk.bundle":
            return from(target: .cmhk)
        case "45501", "CTM_mo.bundle":
            return from(target: .ctm)
        case "NonPublicNetwork.bundle":
            return from(target: .nonPublic)
        default:
            let display = name.isEmpty ? "未知配置" : name
            return CarrierDescriptor(shortName: display, fullName: display, code: "路径", iconName: "link")
        }
    }
}

struct BackupRecord: Codable, Equatable {
    let name: String
    let target: String
    let originalDirectoryMode: UInt32
    let createdAt: Date
    let slot: Int
}

private struct LegacyBackupRecord: Decodable {
    let name: String
    let target: String
    let originalDirectoryMode: UInt32
    let createdAt: Date
}

struct ModelAlert: Identifiable {
    let id = UUID()
    let title: String
    let message: String
}

struct OperationSummary: Identifiable {
    enum Kind: Equatable {
        case switched
        case restored
    }

    let id = UUID()
    let kind: Kind
    let title: String
    let message: String
    let before: String
    let after: String
    let backupName: String?
    let savedCurrentAs: String?
    let warnings: [String]
    let directoryModeAfter: String
}

private enum DefaultsKey {
    static let backupRecords = "carrierswitch.backupRecords.v2"
    static let legacyBackupRecord = "carrierswitch.backupRecord.v1"
    static let selectedTarget = "carrierswitch.selectedTarget.v1"
    static let selectedSlot = "carrierswitch.selectedSlot.v1"
    static let lockAfterSwitch = "carrierswitch.lockAfterSwitch.v1"
}

final class CarrierSwitchModel: ObservableObject {
    @Published private(set) var status: CSWorkspaceStatus?
    @Published private(set) var isRefreshing = false
    @Published private(set) var isWorking = false
    @Published private(set) var backupRecords: [BackupRecord] = []
    @Published private(set) var selectedSlot: CarrierSlot = .one
    @Published private(set) var autoDetectedSlot: CarrierSlot?
    @Published private(set) var autoDetectionMessage = "正在识别当前蜂窝数据卡…"
    @Published private(set) var autoDetectionDetail = ""
    @Published var selectedTarget: CarrierTarget = .nonPublic
    @Published var acceptsSlot = false
    @Published var acceptsDataLine = false
    @Published var acceptsRestart = false
    @Published var lockAfterSwitch = true
    @Published var alert: ModelAlert?
    @Published var operationSummary: OperationSummary?
    @Published var showDiagnostics = false
    @Published var showAllBackups = false
    @Published var showFolderPicker = false

    let isDemoMode: Bool

    private let defaults = UserDefaults.standard
    private let directory = CSCarrierBundleLinksPath
    private let telephonyInfo = CTTelephonyNetworkInfo()
    private var didStart = false
    private var didRunDiagnosticSwitch = false
    private var statusBySlot: [Int: CSWorkspaceStatus] = [:]
    private var slotWasManuallySelected = false
    /// Bumped by every write so a refresh that started earlier is discarded.
    private var writeGeneration = 0

    init() {
        let processArguments = ProcessInfo.processInfo.arguments
        #if DEBUG
        isDemoMode = processArguments.contains("--demo-ready") || processArguments.contains("--demo-needs-access")
        #else
        isDemoMode = false
        #endif

        if !isDemoMode {
            if let savedTarget = defaults.string(forKey: DefaultsKey.selectedTarget),
               let target = CarrierTarget(rawValue: savedTarget) {
                selectedTarget = target
            }
            if let savedSlot = CarrierSlot(rawValue: defaults.integer(forKey: DefaultsKey.selectedSlot)) {
                selectedSlot = savedSlot
            }
            if defaults.object(forKey: DefaultsKey.lockAfterSwitch) != nil {
                lockAfterSwitch = defaults.bool(forKey: DefaultsKey.lockAfterSwitch)
            }
            if let data = defaults.data(forKey: DefaultsKey.backupRecords),
               let records = try? JSONDecoder().decode([BackupRecord].self, from: data) {
                backupRecords = records
            } else if let data = defaults.data(forKey: DefaultsKey.legacyBackupRecord),
                      let legacy = try? JSONDecoder().decode(LegacyBackupRecord.self, from: data) {
                let migrated = BackupRecord(name: legacy.name, target: legacy.target,
                                            originalDirectoryMode: legacy.originalDirectoryMode,
                                            createdAt: legacy.createdAt, slot: 1)
                backupRecords = [migrated]
                saveBackupRecords()
            }
        }

        #if DEBUG
        if isDemoMode {
            installDemoStatus(needsAccess: processArguments.contains("--demo-needs-access"),
                              arguments: processArguments)
        }
        #endif
    }

    // MARK: - Derived view state

    var currentDescriptor: CarrierDescriptor {
        CarrierDescriptor.describe(status?.linkTarget)
    }

    var selectedDescriptor: CarrierDescriptor {
        CarrierDescriptor.from(target: selectedTarget)
    }

    func descriptor(for slot: CarrierSlot) -> CarrierDescriptor {
        CarrierDescriptor.describe(statusBySlot[slot.rawValue]?.linkTarget)
    }

    var isCurrentTargetSelected: Bool {
        guard let current = status?.linkTarget else { return false }
        let normalized = current.hasSuffix("/") ? String(current.dropLast()) : current
        return selectedTarget.candidatePaths.contains(normalized)
    }

    var prerequisitesMet: Bool {
        acceptsSlot && acceptsDataLine && acceptsRestart
    }

    var canSwitch: Bool {
        guard let status else { return false }
        return status.accessReady && status.linkKind == .symbolicLink && prerequisitesMet &&
            !isCurrentTargetSelected && !isWorking && !isDirectoryLocked
    }

    var isDirectoryLocked: Bool {
        guard let status, status.directoryReadable else { return false }
        return status.directoryMode & 0o222 == 0
    }

    var backups: [CSBackupItem] {
        status?.backups ?? []
    }

    var backupRecord: BackupRecord? {
        backupRecords.first(where: { $0.slot == selectedSlot.rawValue })
    }

    var activeBackup: CSBackupItem? {
        guard let record = backupRecord else { return nil }
        return backups.first(where: { $0.name == record.name })
    }

    var switchButtonTitle: String {
        if isWorking { return "正在处理…" }
        if let status, !status.accessReady { return "需要文件访问权限" }
        if isCurrentTargetSelected { return "当前已是此配置" }
        if isDirectoryLocked { return "请先打开上方总开关" }
        if !prerequisitesMet { return "请先完成上方确认" }
        return "备份并切换到 \(selectedTarget.shortName)"
    }

    var accessBannerTitle: String {
        guard let status else { return "正在读取文件状态" }
        if !status.directoryExists { return "找不到 BundleLinks 目录" }
        return "尚未取得文件访问权限"
    }

    var accessBannerMessage: String {
        guard let status else { return "正在确认 \(selectedSlot.title) 的 \(selectedSlot.linkName)。" }
        if !status.directoryExists {
            return "请确认设备已插入 SIM 卡且系统已生成 Carrier Bundles 目录。"
        }
        return "App 会自动尝试 worse_query 与 hotd0g。若 hotd0g 需要中转，请选择一个“我的 iPhone”里的文件夹；App 不会修改或上传它。"
    }

    var accessRouteSummary: String {
        guard let status else { return "访问通道检测中" }
        if status.worseQueryAvailable {
            return status.accessReady ? "双通道就绪：worse_query 优先 · hotd0g 回退"
                                      : "worse_query 已启用 · hotd0g 回退"
        }
        return "hotd0g 通道 · worse_query 当前不可用"
    }

    // MARK: - Automatic data-line detection

    private func targetForCarrier(mcc: String?, mnc: String?, name: String?) -> CarrierTarget? {
        let mccDigits = (mcc ?? "").filter(\.isNumber)
        var mncDigits = (mnc ?? "").filter(\.isNumber)
        if mncDigits.count == 1 { mncDigits = "0" + mncDigits }

        if mccDigits == "460" && ["00", "02", "04", "07", "08"].contains(mncDigits) {
            return .cmcc
        }
        if mccDigits == "454" && ["12", "13"].contains(mncDigits) {
            return .cmhk
        }
        if mccDigits == "455" && ["01", "04"].contains(mncDigits) {
            return .ctm
        }

        // Some iOS versions return placeholder PLMNs and only a display name.
        let normalized = (name ?? "").uppercased()
        if normalized.contains("CMHK") || normalized.contains("PEOPLES") ||
            normalized.contains("CHINA MOBILE HONG KONG") {
            return .cmhk
        }
        if normalized.contains("CTM") || normalized.contains("COMPANHIA DE TELECOMUNICA") {
            return .ctm
        }
        if normalized.contains("CMCC") || normalized.contains("CHINA MOBILE") ||
            normalized.contains("中国移动") {
            return .cmcc
        }
        return nil
    }

    private func applyTelephonyDetection(_ result: [String: Any]) {
        let slotNumber = (result["slot"] as? NSNumber)?.intValue ?? 0
        let source = result["source"] as? String ?? ""
        let detail = result["detail"] as? String ?? ""
        autoDetectionDetail = detail.isEmpty ? source : "\(source): \(detail)"

        if let slot = CarrierSlot(rawValue: slotNumber) {
            let descriptor = descriptor(for: slot)
            autoDetectedSlot = slot
            autoDetectionMessage = "当前蜂窝数据卡：\(slot.title) · \(descriptor.shortName)（自动识别）"
            applyAutoSelectedSlotIfNeeded()
            return
        }

        if applyPublicCarrierFallback() { return }
        autoDetectedSlot = nil
        autoDetectionMessage = "未能自动识别当前蜂窝数据卡；请手动选择要修改的卡。"
    }

    /// Before iOS 16.4 CTCarrier returned real carrier identity. Modern iOS
    /// returns placeholders (`--`, 65535), which are rejected here.
    private func applyPublicCarrierFallback() -> Bool {
        guard let serviceID = telephonyInfo.dataServiceIdentifier,
              let providers = telephonyInfo.serviceSubscriberCellularProviders,
              let carrier = providers[serviceID] else { return false }

        let mcc = carrier.mobileCountryCode ?? ""
        let mnc = carrier.mobileNetworkCode ?? ""
        let displayName = (carrier.carrierName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if mcc == "65535" || mnc == "65535" || displayName == "--" || displayName.isEmpty {
            return false
        }
        guard let activeTarget = targetForCarrier(mcc: mcc, mnc: mnc, name: displayName) else {
            autoDetectedSlot = nil
            autoDetectionMessage = "当前数据卡是 \(displayName)，不在支持的目标内；请手动选择卡槽。"
            return true
        }

        let matches = CarrierSlot.allCases.filter {
            CarrierTarget.from(path: statusBySlot[$0.rawValue]?.linkTarget) == activeTarget
        }
        if matches.count == 1 {
            let slot = matches[0]
            autoDetectedSlot = slot
            autoDetectionMessage = "当前蜂窝数据卡：\(slot.title) · \(activeTarget.shortName)（自动识别）"
            applyAutoSelectedSlotIfNeeded()
        } else {
            autoDetectedSlot = nil
            autoDetectionMessage = "当前蜂窝数据卡是 \(activeTarget.shortName)，但无法匹配到唯一的卡槽；请手动选择。"
        }
        return true
    }

    private func setSelectedSlot(_ slot: CarrierSlot) {
        selectedSlot = slot
        status = statusBySlot[slot.rawValue]
        acceptsSlot = false
        acceptsDataLine = false
        acceptsRestart = false
        if !isDemoMode { defaults.set(slot.rawValue, forKey: DefaultsKey.selectedSlot) }
    }

    private func applyAutoSelectedSlotIfNeeded() {
        guard !slotWasManuallySelected, !isWorking, let detected = autoDetectedSlot,
              detected != selectedSlot else { return }
        setSelectedSlot(detected)
    }

    // MARK: - Lifecycle and refresh

    func start() {
        if didStart { return }
        didStart = true
        #if DEBUG
        if isDemoMode {
            if ProcessInfo.processInfo.arguments.contains("--demo-diagnostics") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
                    self?.showDiagnostics = true
                }
            }
            if ProcessInfo.processInfo.arguments.contains("--demo-all-backups") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
                    self?.showAllBackups = true
                }
            }
            if ProcessInfo.processInfo.arguments.contains("--demo-auto-switch") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
                    self?.performSwitch()
                }
            }
            return
        }
        #endif
        refresh()
    }

    func refresh() {
        if isDemoMode || isRefreshing || isWorking { return }
        isRefreshing = true
        let path = directory
        let generation = writeGeneration
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let first = CSInspectWorkspace(path, CSCarrier1LinkName)
            let second = CSInspectWorkspace(path, CSCarrier2LinkName)
            let telephony = CSDetectActiveDataSlot()
            DispatchQueue.main.async {
                guard let self else { return }
                self.isRefreshing = false
                guard generation == self.writeGeneration else {
                    // Read before or during a write: adopting it would drop
                    // the backup record that write just saved.
                    self.refresh()
                    return
                }
                self.adopt([1: first, 2: second])
                self.applyTelephonyDetection(telephony)
                self.persistDiagnostics()
                self.runDiagnosticSwitchIfRequested()
            }
        }
    }

    private func runDiagnosticSwitchIfRequested() {
        let arguments = ProcessInfo.processInfo.arguments
        guard !isDemoMode, !didRunDiagnosticSwitch,
              arguments.contains("--diagnostic-try-switch") || arguments.contains("--diagnostic-try-switch-lock"),
              !isRefreshing, status?.accessReady == true else { return }
        didRunDiagnosticSwitch = true
        acceptsSlot = true
        acceptsDataLine = true
        acceptsRestart = true
        setLockAfterSwitch(arguments.contains("--diagnostic-try-switch-lock"))
        performSwitch()
    }

    private func adopt(_ nextStatuses: [Int: CSWorkspaceStatus]) {
        statusBySlot = nextStatuses
        status = nextStatuses[selectedSlot.rawValue] ?? nextStatuses[1] ?? nextStatuses[2]

        let survivors = backupRecords.filter { record in
            guard let slotStatus = nextStatuses[record.slot], slotStatus.accessReady else { return true }
            return slotStatus.backups.contains(where: { $0.name == record.name })
        }
        if survivors.count != backupRecords.count {
            backupRecords = survivors
            saveBackupRecords()
        }

    }

    private func applyStatus(_ newStatus: CSWorkspaceStatus?, slot: CarrierSlot) {
        if let newStatus {
            statusBySlot[slot.rawValue] = newStatus
        }
        if selectedSlot == slot {
            status = newStatus
        }
    }

    // MARK: - User choices

    func selectSlot(_ slot: CarrierSlot) {
        guard !isWorking else { return }
        slotWasManuallySelected = true
        guard slot != selectedSlot else { return }
        setSelectedSlot(slot)
    }

    func selectTarget(_ target: CarrierTarget) {
        selectedTarget = target
        if !isDemoMode { defaults.set(target.rawValue, forKey: DefaultsKey.selectedTarget) }
    }

    func setLockAfterSwitch(_ value: Bool) {
        lockAfterSwitch = value
        if !isDemoMode { defaults.set(value, forKey: DefaultsKey.lockAfterSwitch) }
    }

    /// The automatic backup that a cleanup keeps: the recorded one, else the
    /// newest in the list, which the engine sorts by age.
    private var newestAutomaticBackup: CSBackupItem? {
        let automatic = backups.filter { $0.automatic }
        return automatic.first(where: { $0.name == backupRecord?.name }) ?? automatic.first
    }

    /// Automatic backups older than the newest one, left by earlier versions
    /// or by a cleanup that failed.
    var oldAutomaticBackups: [CSBackupItem] {
        guard let newest = newestAutomaticBackup else { return [] }
        return backups.filter { $0.automatic && $0.name != newest.name }
    }

    /// Manual lock/unlock used around a carrier switch. It only changes the
    /// permission of BundleLinks; it never edits a CarrierNBundle link.
    func setBundleLinksLocked(_ locked: Bool) {
        guard !isWorking, !isRefreshing, let status, status.accessReady else { return }
        guard isDirectoryLocked != locked else { return }
        #if DEBUG
        if isDemoMode {
            mutateDemoMode(locked ? 0o555 : 0o755)
            return
        }
        #endif

        let slot = selectedSlot
        isWorking = true
        writeGeneration += 1
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = CSSetBundleLinksLocked(self?.directory ?? CSCarrierBundleLinksPath,
                                                locked,
                                                slot.linkName)
            DispatchQueue.main.async {
                guard let self else { return }
                self.isWorking = false
                if let nextStatus = result.status {
                    self.applyStatus(nextStatus, slot: slot)
                }
                if !result.ok {
                    self.alert = ModelAlert(title: locked ? "锁定失败" : "解锁失败",
                                            message: result.message)
                }
                self.refresh()
            }
        }
    }

    // MARK: - Switching

    func performSwitch() {
        guard canSwitch else { return }
        let target = selectedTarget
        let slot = selectedSlot
        let backup = nextBackupName(slot: slot)
        #if DEBUG
        if isDemoMode {
            simulateSwitch(to: target, backupName: backup)
            return
        }
        #endif
        let lock = lockAfterSwitch
        isWorking = true
        writeGeneration += 1
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = CSSwitchLinkToCandidates(self?.directory ?? CSCarrierBundleLinksPath,
                                                   slot.linkName,
                                                   target.candidatePaths,
                                                   backup,
                                                   lock)
            DispatchQueue.main.async {
                guard let self else { return }
                self.isWorking = false
                self.applyStatus(result.status, slot: slot)
                if result.ok {
                    // The engine keeps one automatic backup, so the record
                    // always follows the newest one.
                    if let backupName = result.backupName,
                       let previousTarget = result.previousTarget {
                        let record = BackupRecord(
                            name: backupName,
                            target: previousTarget,
                            originalDirectoryMode: result.directoryModeBefore,
                            createdAt: Date(),
                            slot: slot.rawValue
                        )
                        self.replaceBackupRecord(record)
                    }
                    self.operationSummary = self.summary(from: result, kind: .switched, slot: slot)
                    self.refresh()
                } else {
                    self.alert = ModelAlert(title: "切换失败", message: self.failureMessage(from: result))
                    self.persistDiagnostics()
                    self.refresh()
                }
            }
        }
    }

    private func nextBackupName(slot: CarrierSlot) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let suffix = String(UUID().uuidString.prefix(6))
        return "\(slot.linkName).carrierswitch-\(formatter.string(from: Date()))-\(suffix).bak"
    }

    private func replaceBackupRecord(_ record: BackupRecord) {
        backupRecords.removeAll(where: { $0.slot == record.slot })
        backupRecords.append(record)
        saveBackupRecords()
    }

    private func saveBackupRecords() {
        if !isDemoMode, let data = try? JSONEncoder().encode(backupRecords) {
            defaults.set(data, forKey: DefaultsKey.backupRecords)
        }
    }

    // MARK: - Restoring

    func restoreBackup(named name: String) {
        guard let item = backups.first(where: { $0.name == name }), !isWorking else { return }
        let slot = selectedSlot
        let record = backupRecord
        let mode = record?.name == name ? record?.originalDirectoryMode ?? 0o755 : 0o755
        #if DEBUG
        if isDemoMode {
            simulateRestore(name: name, target: item.target)
            return
        }
        #endif
        isWorking = true
        writeGeneration += 1
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = CSRestoreBackup(self?.directory ?? CSCarrierBundleLinksPath,
                                         slot.linkName, name, mode)
            DispatchQueue.main.async {
                guard let self else { return }
                self.isWorking = false
                self.applyStatus(result.status, slot: slot)
                if result.ok {
                    // The link that was just replaced is now the only
                    // automatic backup. Without one, refresh() drops a record
                    // whose file is gone.
                    if let savedName = result.savedCurrentAs,
                       let previousTarget = result.previousTarget {
                        self.replaceBackupRecord(BackupRecord(
                            name: savedName,
                            target: previousTarget,
                            originalDirectoryMode: result.directoryModeAfter,
                            createdAt: Date(),
                            slot: slot.rawValue
                        ))
                    }
                    self.operationSummary = self.summary(from: result, kind: .restored, slot: slot)
                    self.refresh()
                } else {
                    self.alert = ModelAlert(title: "恢复失败", message: self.failureMessage(from: result))
                    self.refresh()
                }
            }
        }
    }

    // MARK: - Deleting backups

    /// Deletes backups of the selected slot. The backup list is a sheet, where
    /// an alert on the main page can't show, so problems go to `completion`.
    func deleteBackups(named names: [String], completion: @escaping (ModelAlert?) -> Void) {
        guard !names.isEmpty, !isWorking else { return }
        let slot = selectedSlot
        #if DEBUG
        if isDemoMode {
            simulateDelete(names: names)
            completion(nil)
            return
        }
        #endif
        isWorking = true
        writeGeneration += 1
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = CSDeleteBackups(self?.directory ?? CSCarrierBundleLinksPath,
                                         slot.linkName, names)
            DispatchQueue.main.async {
                guard let self else { return }
                self.isWorking = false
                self.applyStatus(result.status, slot: slot)
                self.refresh()
                if !result.ok {
                    completion(ModelAlert(title: "删除失败", message: self.failureMessage(from: result)))
                } else if !result.warnings.isEmpty {
                    completion(ModelAlert(title: result.message,
                                          message: result.warnings.joined(separator: "\n")))
                } else {
                    completion(nil)
                }
            }
        }
    }

    // MARK: - Access setup

    func setCarrierFolder(_ url: URL) {
        let accessed = url.startAccessingSecurityScopedResource()
        let accepted = wq_hotdog_set_carrier_url(url)
        if accessed { url.stopAccessingSecurityScopedResource() }
        if accepted {
            wq_hotdog_reset()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                self?.refresh()
            }
        } else {
            alert = ModelAlert(
                title: "无法使用这个文件夹",
                message: "请选择“我的 iPhone”里的普通文件夹（不要选 iCloud 云盘外的系统目录）。建议新建一个名为 CarrierSwitch 的文件夹。"
            )
        }
    }

    var diagnosticsText: String {
        var lines: [String] = []
        lines.append("CarrierSwitch 诊断")
        lines.append("iOS \(UIDevice.current.systemVersion) · \(UIDevice.current.model)")
        if let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
           let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String {
            lines.append("App \(version) (\(build))")
        }
        lines.append("")
        lines.append("BundleLinks: \(CSCarrierBundleLinksPath)")
        lines.append("slot: \(selectedSlot.title) · \(selectedSlot.linkName)")
        lines.append("autoDetection: \(autoDetectionMessage)")
        lines.append("autoDetectionDetail: \(autoDetectionDetail)")
        lines.append("dataServiceIdentifier: \(telephonyInfo.dataServiceIdentifier ?? "—")")
        if let status {
            lines.append("accessReady: \(status.accessReady)")
            lines.append("directoryMode: \(status.directoryModeString)")
            if let attributes = try? FileManager.default.attributesOfItem(atPath: CSCarrierBundleLinksPath),
               let owner = attributes[.ownerAccountID] as? NSNumber {
                lines.append("directoryOwner: uid=\(owner) · appUid=\(getuid())")
            } else {
                lines.append("directoryOwner: 无法读取 · appUid=\(getuid())")
            }
            var directoryStat = stat()
            if lstat(CSCarrierBundleLinksPath, &directoryStat) == 0 {
                lines.append("directoryFlags: \(directoryStat.st_flags)")
            }
            let linkPath = (CSCarrierBundleLinksPath as NSString).appendingPathComponent(selectedSlot.linkName)
            var linkStat = stat()
            if lstat(linkPath, &linkStat) == 0 {
                lines.append("linkOwner: uid=\(linkStat.st_uid) · flags: \(linkStat.st_flags)")
            }
            lines.append("linkKind: \(Self.linkKindText(status.linkKind))")
            lines.append("linkTarget: \(status.linkTarget ?? "—")")
            lines.append("targetConfirmed: \(status.linkTargetExists) · isDirectory: \(status.linkTargetIsDirectory)")
            lines.append("backups: \(status.backups.count)")
            lines.append("worseQueryAvailable: \(status.worseQueryAvailable)")
            lines.append("appGroup: \(status.appGroupIdentifier ?? "—")")
            lines.append("hotdogStatus: \(status.hotdogStatus)")
            lines.append("carrierState: \(Self.carrierStateText(status.hotdogCarrierState))")
            if let error = status.accessError { lines.append("accessError: \(error)") }
        } else {
            lines.append("status: 正在读取")
        }
        lines.append("")
        lines.append("— Access log (tail) —")
        let log = wq_log_text()
        if log.isEmpty {
            lines.append("(empty)")
        } else {
            lines.append(String(log.suffix(12000)))
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Helpers

    private func failureMessage(from result: CSOperationResult) -> String {
        var parts: [String] = [result.message]
        if result.rollbackAttempted {
            parts.append(result.rollbackSucceeded ? "已自动回滚，原链接保持或已恢复。" : "自动回滚没有完全成功，请先在本页确认当前链接。")
        }
        if !result.warnings.isEmpty {
            parts.append(result.warnings.joined(separator: "\n"))
        }
        if result.message.contains("无法临时解锁目录") {
            parts.append("当前 BundleLinks 是只读权限。请先用文件管理器把 /private/var/mobile/Library/Carrier Bundles/BundleLinks 的权限改回 0755（必要时把上级 Carrier Bundles 也设为 0755 并应用到子项），关闭「切换后锁定 BundleLinks」后再试。")
        }
        if let accessError = result.status?.accessError, accessError.count > 0, accessError != result.message {
            parts.append(accessError)
        }
        return parts.joined(separator: "\n\n")
    }

    /// Written after every refresh so a connected Mac can retrieve the exact
    /// auto-detection and access log without tapping through the UI.
    private func persistDiagnostics() {
        guard !isDemoMode,
              let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        var text = diagnosticsText
        if let alert {
            text += "\n\n— Last alert —\n\(alert.title)\n\(alert.message)\n"
        }
        try? text.write(to: documents.appendingPathComponent("CarrierSwitchDiagnostics.txt"),
                        atomically: true, encoding: .utf8)
    }

    private func summary(from result: CSOperationResult, kind: OperationSummary.Kind, slot: CarrierSlot) -> OperationSummary {
        let before = CarrierDescriptor.describe(result.previousTarget)
        let after = CarrierDescriptor.describe(result.resultingTarget)
        let title: String
        let message: String
        switch kind {
        case .switched:
            title = "切换完成"
            message = "\(slot.title) 的 \(slot.linkName) 已指向 \(after.fullName)。重启 iPhone 后才会使用新配置。"
        case .restored:
            title = "已恢复备份"
            message = "\(slot.title) 的 \(slot.linkName) 已恢复到之前的配置。重启 iPhone 后生效。"
        }
        return OperationSummary(
            kind: kind,
            title: title,
            message: message,
            before: "\(before.fullName) · \(before.code)",
            after: "\(after.fullName) · \(after.code)",
            backupName: result.backupName,
            savedCurrentAs: result.savedCurrentAs,
            warnings: result.warnings,
            directoryModeAfter: String(format: "%04o", result.directoryModeAfter)
        )
    }

    private static func linkKindText(_ kind: CSLinkKind) -> String {
        switch kind {
        case .missing: return "missing"
        case .symbolicLink: return "symbolicLink"
        case .directory: return "directory"
        case .regularFile: return "regularFile"
        default: return "other"
        }
    }

    private static func carrierStateText(_ state: Int) -> String {
        switch state {
        case 0: return "missing"
        case 1: return "unchecked"
        case 2: return "ready"
        default: return "unknown"
        }
    }

    // MARK: - Simulator-only demo data

    #if DEBUG
    private func makeDemoStatus(slot: CarrierSlot, target: String?, needsAccess: Bool) -> CSWorkspaceStatus {
        let status = CSWorkspaceStatus()
        status.linkName = slot.linkName
        status.directoryPath = directory
        status.directoryExists = true
        status.directoryReadable = !needsAccess
        status.accessReady = !needsAccess
        status.directoryMode = 0o755
        status.directoryModeString = "0755"
        status.linkKind = needsAccess ? .other : .symbolicLink
        status.linkTarget = needsAccess ? nil : target
        status.linkTargetExists = !needsAccess
        status.linkTargetIsDirectory = !needsAccess
        status.backups = []
        status.hotdogStatus = needsAccess ? "no FileProvider carrier; choose a folder under On My iPhone" : "hotd0g access ready (demo)"
        status.hotdogCarrierState = needsAccess ? 0 : 2
        status.worseQueryAvailable = true
        status.appGroupIdentifier = "group.com.aaron.carrierswitch"
        status.accessError = needsAccess ? "没有读取 BundleLinks 的权限（Operation not permitted）" : nil
        return status
    }

    private func installDemoStatus(needsAccess: Bool, arguments: [String]) {
        let first = makeDemoStatus(slot: .one,
                                   target: needsAccess ? nil : CSCMHKNamedBundlePath,
                                   needsAccess: needsAccess)
        let second = makeDemoStatus(slot: .two,
                                    target: needsAccess ? nil : CSCTMNamedBundlePath,
                                    needsAccess: needsAccess)

        if !needsAccess, arguments.contains("--demo-with-backup") {
            let item = CSBackupItem()
            item.name = "Carrier1Bundle.bundle.carrierswitch-20261219-162350-6D5431.bak"
            item.target = CSCMHKNamedBundlePath
            item.automatic = true
            first.linkTarget = CSCMCCNamedBundlePath
            first.backups = [item]
            first.directoryMode = 0o555
            first.directoryModeString = "0555"
            second.directoryMode = 0o555
            second.directoryModeString = "0555"
            let record = BackupRecord(name: item.name, target: item.target,
                                      originalDirectoryMode: 0o755, createdAt: Date(), slot: 1)
            backupRecords = [record]

            if arguments.contains("--demo-old-backups") {
                let old = CSBackupItem()
                old.name = "Carrier1Bundle.bundle.carrierswitch-20261210-092000-A1B2C3.bak"
                old.target = CSCTMNamedBundlePath
                old.automatic = true
                let manual = CSBackupItem()
                manual.name = "Carrier1Bundle.bundle.bak"
                manual.target = CSCMHKNamedBundlePath
                first.backups = [item, old, manual]
            }
        }

        statusBySlot = [1: first, 2: second]
        autoDetectionDetail = "demo · simulated CoreTelephony data-service result"
        if needsAccess {
            autoDetectedSlot = nil
            autoDetectionMessage = "尚未读到 Carrier 链接，无法自动匹配当前数据卡；请手动选择卡槽。"
        } else if arguments.contains("--demo-auto-data-slot2") {
            selectedSlot = .one
            autoDetectedSlot = .two
            autoDetectionMessage = "当前蜂窝数据卡：卡2 · CTM（自动识别）"
            slotWasManuallySelected = false
            applyAutoSelectedSlotIfNeeded()
        } else if arguments.contains("--demo-slot2") {
            selectedSlot = .two
            autoDetectedSlot = .two
            autoDetectionMessage = "当前蜂窝数据卡：卡2 · CTM（自动识别）"
            slotWasManuallySelected = true
        } else if arguments.contains("--demo-with-backup") {
            selectedSlot = .one
            autoDetectedSlot = .one
            autoDetectionMessage = "当前蜂窝数据卡：卡1 · CMCC（自动识别）"
        } else {
            selectedSlot = .one
            autoDetectedSlot = .one
            autoDetectionMessage = "当前蜂窝数据卡：卡1 · CMHK（自动识别）"
        }
        status = statusBySlot[selectedSlot.rawValue]
        acceptsSlot = true
        acceptsDataLine = true
        acceptsRestart = true
    }

    private func mutateDemoMode(_ mode: UInt32) {
        for status in statusBySlot.values {
            status.directoryMode = mode
            status.directoryModeString = String(format: "%04o", mode)
        }
        if let status { self.status = status }
    }

    private func simulateSwitch(to target: CarrierTarget, backupName: String) {
        let slot = selectedSlot
        let oldTarget = status?.linkTarget ?? ""
        isWorking = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) { [weak self] in
            guard let self, let status = self.status else { return }
            let item = CSBackupItem()
            item.name = backupName
            item.target = oldTarget
            item.automatic = true
            status.backups = [item]
            status.linkTarget = target.candidatePaths[0]
            status.linkTargetExists = true
            status.linkTargetIsDirectory = true
            status.linkKind = .symbolicLink
            if self.lockAfterSwitch { self.mutateDemoMode(0o555) }
            self.status = status
            self.statusBySlot[slot.rawValue] = status
            self.isWorking = false
            self.replaceBackupRecord(BackupRecord(name: backupName, target: oldTarget,
                                                  originalDirectoryMode: 0o755, createdAt: Date(),
                                                  slot: slot.rawValue))
            let before = CarrierDescriptor.describe(oldTarget)
            let after = CarrierDescriptor.from(target: target)
            self.operationSummary = OperationSummary(
                kind: .switched,
                title: "切换完成",
                message: "\(slot.title) 的 \(slot.linkName) 已指向 \(after.fullName)。重启 iPhone 后才会使用新配置。",
                before: "\(before.fullName) · \(before.code)",
                after: "\(after.fullName) · \(after.code)",
                backupName: backupName,
                savedCurrentAs: nil,
                warnings: [],
                directoryModeAfter: status.directoryModeString
            )
        }
    }

    private func simulateDelete(names: [String]) {
        guard let status else { return }
        status.backups = status.backups.filter { !names.contains($0.name) }
        self.status = status
        adopt(statusBySlot)
    }

    private func simulateRestore(name: String, target: String) {
        let slot = selectedSlot
        isWorking = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { [weak self] in
            guard let self, let status = self.status else { return }
            let oldTarget = status.linkTarget ?? ""
            status.linkTarget = target
            let replaced = CSBackupItem()
            replaced.name = "\(slot.linkName).carrierswitch.replaced-demo.bak"
            replaced.target = oldTarget
            replaced.automatic = true
            status.backups = [replaced]
            self.mutateDemoMode(0o755)
            self.status = status
            self.statusBySlot[slot.rawValue] = status
            self.isWorking = false
            self.replaceBackupRecord(BackupRecord(name: replaced.name, target: oldTarget,
                                                  originalDirectoryMode: 0o755, createdAt: Date(),
                                                  slot: slot.rawValue))
            let before = CarrierDescriptor.describe(oldTarget)
            let after = CarrierDescriptor.describe(target)
            self.operationSummary = OperationSummary(
                kind: .restored,
                title: "已恢复备份",
                message: "\(slot.title) 的 \(slot.linkName) 已恢复到之前的配置。重启 iPhone 后生效。",
                before: "\(before.fullName) · \(before.code)",
                after: "\(after.fullName) · \(after.code)",
                backupName: name,
                savedCurrentAs: replaced.name,
                warnings: [],
                directoryModeAfter: status.directoryModeString
            )
        }
    }
    #endif
}
