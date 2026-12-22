import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct ContentView: View {
    @EnvironmentObject private var model: CarrierSwitchModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var showSwitchConfirmation = false

    var body: some View {
        ZStack {
            AppBackground()

            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        header
                        statusBlock
                        bundleLockControl
                        slotSelector

                        if let status = model.status, !status.accessReady {
                            accessCard(status)
                        }

                        targetSection
                        checklistSection
                        actionSection
                        BackupSectionView()
                        diagnosticsLink
                        footer.id("page-bottom")
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 36)
                }
                .onAppear {
                    #if DEBUG
                    if ProcessInfo.processInfo.arguments.contains("--demo-scroll-bottom") {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
                            withAnimation(.easeInOut(duration: 0.55)) {
                                proxy.scrollTo("page-bottom", anchor: .bottom)
                            }
                        }
                    }
                    #endif
                }
            }
        }
        .fileImporter(
            isPresented: $model.showFolderPicker,
            allowedContentTypes: [.folder],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first { model.setCarrierFolder(url) }
            case .failure(let error):
                if (error as NSError).code != NSUserCancelledError {
                    model.alert = ModelAlert(title: "无法打开文件夹选择器",
                                             message: error.localizedDescription)
                }
            }
        }
        .alert(item: $model.alert) { alert in
            Alert(title: Text(alert.title),
                  message: Text(alert.message),
                  dismissButton: .default(Text("知道了")))
        }
        .sheet(item: $model.operationSummary) { summary in
            OperationSummaryView(summary: summary)
        }
        .sheet(isPresented: $model.showDiagnostics) {
            DiagnosticsView()
        }
        .sheet(isPresented: $model.showAllBackups) {
            AllBackupsView()
        }
        .onAppear { model.start() }
        .onChange(of: scenePhase) { phase in
            if phase == .active { model.refresh() }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(LinearGradient(colors: [Color.csAccent, Color.csTeal],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
            }
            .frame(width: 46, height: 46)
            .shadow(color: Color.csAccent.opacity(0.28), radius: 12, x: 0, y: 6)

            VStack(alignment: .leading, spacing: 2) {
                Text("CarrierSwitch")
                    .font(.system(size: 23, weight: .bold, design: .rounded))
                Text("双卡 · 运营商配置切换")
                    .font(.footnote)
                    .foregroundColor(Color.csMuted)
            }

            Spacer(minLength: 8)

        }
    }

    private var slotSelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("要修改哪张卡")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("只影响所选卡")
                    .font(.caption)
                    .foregroundColor(Color.csMuted)
            }

            HStack(spacing: 10) {
                SlotOptionCard(slot: .one,
                               descriptor: model.descriptor(for: .one),
                               isSelected: model.selectedSlot == .one) {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        model.selectSlot(.one)
                    }
                }
                SlotOptionCard(slot: .two,
                               descriptor: model.descriptor(for: .two),
                               isSelected: model.selectedSlot == .two) {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        model.selectSlot(.two)
                    }
                }
            }
            .disabled(model.isWorking)
            autoDetectionRow
        }
    }

    private var autoDetectionRow: some View {
        HStack(alignment: .center, spacing: 7) {
            Image(systemName: model.autoDetectedSlot == nil ? "info.circle.fill" : "checkmark.circle.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(model.autoDetectedSlot == nil ? Color.csMuted : Color.csGreen)
            Text(model.autoDetectionMessage)
                .font(.caption)
                .foregroundColor(Color.csMuted)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("auto-detection-message")
            Spacer(minLength: 4)
            if let detected = model.autoDetectedSlot, detected != model.selectedSlot {
                Button("用数据卡") {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        model.selectSlot(detected)
                    }
                }
                .font(.caption.weight(.semibold))
                .foregroundColor(Color.csAccent)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.csAccent.opacity(0.10)))
                .buttonStyle(CSPlainButtonStyle())
                .accessibilityIdentifier("use-data-slot")
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, 2)
    }

    private var diagnosticsLink: some View {
        Button {
            model.showDiagnostics = true
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(Color.csAccent.opacity(0.10))
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Color.csAccent)
                }
                .frame(width: 38, height: 38)

                VStack(alignment: .leading, spacing: 2) {
                    Text("信息与诊断")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.primary)
                    Text("查看访问通道、当前符号链接和日志")
                        .font(.caption)
                        .foregroundColor(Color.csMuted)
                }

                Spacer(minLength: 4)

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Color.csMuted.opacity(0.7))
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.csCard)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.csCardStroke, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(CSPlainButtonStyle())
        .accessibilityIdentifier("diagnostics-button")
    }

    @ViewBuilder
    private var statusBlock: some View {
        if let status = model.status {
            VStack(alignment: .leading, spacing: 14) {
                StatusHeroCard(status: status,
                               current: model.currentDescriptor,
                               selected: model.selectedDescriptor,
                               selectedTarget: model.selectedTarget,
                               isCurrentTargetSelected: model.isCurrentTargetSelected,
                               slotTitle: model.selectedSlot.title)
                HStack(spacing: 6) {
                    Image(systemName: "bolt.horizontal.circle.fill")
                        .foregroundColor(status.worseQueryAvailable ? Color.csAccent : Color.csMuted)
                    Text(model.accessRouteSummary)
                    Spacer(minLength: 0)
                }
                .font(.caption2.weight(.medium))
                .foregroundColor(Color.csMuted)
                .padding(.horizontal, 4)
                .padding(.top, 6)
                .accessibilityIdentifier("route-summary")
            }
        } else {
            Card {
                HStack(spacing: 12) {
                    ProgressView()
                        .tint(Color.csAccent)
                    Text("正在读取 \(model.selectedSlot.title) 的 \(model.selectedSlot.linkName)…")
                        .font(.subheadline)
                        .foregroundColor(Color.csMuted)
                }
            }
        }
    }

    private var bundleLockControl: some View {
        let ready = model.status?.accessReady ?? false
        let locked = model.isDirectoryLocked
        let open = !locked
        let mode = model.status?.directoryModeString ?? "—"
        return Card(padding: 16) {
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill((open ? Color.csGreen : Color.csOrange).opacity(0.12))
                    Image(systemName: open ? "lock.open.fill" : "lock.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(open ? Color.csGreen : Color.csOrange)
                }
                .frame(width: 38, height: 38)

                VStack(alignment: .leading, spacing: 3) {
                    Text("BundleLinks 总开关")
                        .font(.subheadline.weight(.semibold))
                    Text(ready
                         ? (locked ? "已锁定 \(mode) · 打开后才能开始切卡"
                                   : "已解锁 \(mode) · 可以开始切卡")
                         : "文件访问就绪后可操作")
                        .font(.caption)
                        .foregroundColor(Color.csMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 4)

                Toggle("", isOn: Binding(
                    get: { !model.isDirectoryLocked },
                    set: { model.setBundleLinksLocked(!$0) }
                ))
                .labelsHidden()
                .tint(Color.csGreen)
                .disabled(!ready || model.isWorking || model.isRefreshing)
                .accessibilityLabel("BundleLinks 总开关")
                .accessibilityIdentifier("bundlelinks-lock-toggle")
            }
        }
        .opacity(ready ? 1 : 0.6)
    }

    private func accessCard(_ status: CSWorkspaceStatus) -> some View {
        Card(padding: 16) {
            VStack(alignment: .leading, spacing: 13) {
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.csOrange.opacity(0.14))
                        Image(systemName: "folder.badge.gearshape")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(Color.csOrange)
                    }
                    .frame(width: 40, height: 40)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(model.accessBannerTitle)
                            .font(.subheadline.weight(.semibold))
                        Text(model.accessBannerMessage)
                            .font(.caption)
                            .foregroundColor(Color.csMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                HStack(spacing: 10) {
                    Button {
                        model.showFolderPicker = true
                    } label: {
                        Label("选择中转文件夹", systemImage: "folder")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color.csAccent)
                            )
                    }
                    .buttonStyle(CSPlainButtonStyle())

                    Button {
                        model.refresh()
                    } label: {
                        Label("重新检测", systemImage: "arrow.clockwise")
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(Color.csAccent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(CSPlainButtonStyle())
                    .disabled(model.isRefreshing)
                }

                if let error = status.accessError {
                    Text(error)
                        .font(.caption2)
                        .foregroundColor(Color.csMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var targetSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeading("切换目标", subtitle: "选择 \(model.selectedSlot.title) 要指向的 Carrier Bundle")

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                      alignment: .leading, spacing: 12) {
                ForEach(CarrierTarget.allCases) { target in
                    TargetOptionCard(target: target,
                                     isSelected: model.selectedTarget == target) {
                        withAnimation(.easeInOut(duration: 0.16)) {
                            model.selectTarget(target)
                        }
                    }
                }
            }

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 12))
                    .foregroundColor(Color.csAccent)
                    .padding(.top, 1)
                Text("CMCC / CMHK / CTM 对应内地、香港、澳门运营商配置。原方案第 12 步建议高通基带优先选 NonPublicNetwork。")
                    .font(.caption)
                    .foregroundColor(Color.csMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 2)
        }
    }

    private var checklistSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeading("切换前确认", subtitle: "双卡和蜂窝数据线路需要在系统设置中手动完成")

            Card(padding: 0) {
                VStack(spacing: 0) {
                    ChecklistRow(isOn: $model.acceptsSlot,
                                 title: "已确认要修改 \(model.selectedSlot.title)",
                                 subtitle: "只会修改 \(model.selectedSlot.linkName)，不会动另一张卡",
                                 identifier: "check-slot")
                    Divider().padding(.leading, 50)
                    ChecklistRow(isOn: $model.acceptsDataLine,
                                 title: "\(model.selectedSlot.title) 已设为蜂窝数据卡",
                                 subtitle: "设置 → 蜂窝网络 → 蜂窝数据，选择要作为蜂窝数据卡的 SIM",
                                 identifier: "check-data")
                    Divider().padding(.leading, 50)
                    ChecklistRow(isOn: $model.acceptsRestart,
                                 title: "已了解切换后需要重启 iPhone",
                                 subtitle: "重启后新配置才会生效；可在本页恢复备份",
                                 identifier: "check-restart")

                    Divider().padding(.leading, 50)
                    Button {
                        model.alert = ModelAlert(
                            title: "查看蜂窝网络设置路径",
                            message: "打开 设置 → 蜂窝网络 → 蜂窝数据，确认 \(model.selectedSlot.title) 的 SIM 已设为蜂窝数据卡后，再回来完成切换。"
                        )
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "gearshape.fill")
                            Text("查看蜂窝网络设置路径")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Color.csMuted.opacity(0.7))
                        }
                        .font(.footnote.weight(.medium))
                        .foregroundColor(Color.csAccent)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(CSPlainButtonStyle())
                }
            }
        }
    }

    private var actionSection: some View {
        VStack(spacing: 12) {
            Card(padding: 16) {
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(Color.csGreen.opacity(0.12))
                        Image(systemName: "lock.shield.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(Color.csGreen)
                    }
                    .frame(width: 38, height: 38)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("切换后锁定 BundleLinks")
                            .font(.subheadline.weight(.semibold))
                        Text("关闭全部写入位（0555），对应原方案第 10 步。若 App 之后无法解锁，请先在文件管理器把权限改回 0755。")
                            .font(.caption)
                            .foregroundColor(Color.csMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 4)

                    Toggle("", isOn: Binding(
                        get: { model.lockAfterSwitch },
                        set: { model.setLockAfterSwitch($0) }
                    ))
                    .labelsHidden()
                    .tint(Color.csGreen)
                    .accessibilityIdentifier("lock-after-switch-toggle")
                }
            }
            .opacity(model.isWorking ? 0.6 : 1)

            Button {
                showSwitchConfirmation = true
            } label: {
                HStack(spacing: 10) {
                    if model.isWorking {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Image(systemName: model.isCurrentTargetSelected ? "checkmark.seal.fill" : "arrow.triangle.2.circlepath")
                            .font(.system(size: 17, weight: .bold))
                    }
                    Text(model.switchButtonTitle)
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                    Spacer(minLength: 0)
                    if model.canSwitch {
                        Image(systemName: "arrow.right")
                            .font(.system(size: 13, weight: .bold))
                            .opacity(0.8)
                    }
                }
                .foregroundColor(.white)
                .padding(.horizontal, 20)
                .frame(height: 58)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(LinearGradient(colors: [model.selectedTarget.accent,
                                                      model.selectedTarget.secondaryAccent],
                                             startPoint: .leading, endPoint: .trailing))
                )
                .shadow(color: model.selectedTarget.accent.opacity(model.canSwitch ? 0.27 : 0),
                        radius: 16, x: 0, y: 8)
            }
            .buttonStyle(CSPlainButtonStyle())
            .disabled(!model.canSwitch)
            .opacity(model.canSwitch ? 1 : 0.46)
            .accessibilityIdentifier("switch-button")
            .alert("确认切换？", isPresented: $showSwitchConfirmation) {
                Button("取消", role: .cancel) {}
                Button("备份并切换") { model.performSwitch() }
            } message: {
                Text(switchConfirmationMessage)
            }

            Text("会先备份 \(model.selectedSlot.title) 当前的 \(model.selectedSlot.linkName)；恢复入口就在下方。")
                .font(.caption)
                .foregroundColor(Color.csMuted)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }

    private var switchConfirmationMessage: String {
        var lines: [String] = []
        lines.append("将把 \(model.selectedSlot.title) 的 \(model.selectedSlot.linkName) 从 \(model.currentDescriptor.fullName)（\(model.currentDescriptor.code)）改为 \(model.selectedDescriptor.fullName)（\(model.selectedDescriptor.code)）。")
        lines.append("当前链接会保存为备份，并取代这张卡之前的自动备份。")
        if model.lockAfterSwitch {
            lines.append("成功后会把 BundleLinks 目录权限设为 0555（关闭写入）。")
        }
        lines.append("重启 iPhone 后才会使用新配置。")
        return lines.joined(separator: "\n\n")
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            Divider().padding(.vertical, 2)

            Text("免责声明：外卡测速专项，出问题自己解决，别找任何人。")
                .font(.caption.weight(.semibold))
                .foregroundColor(Color.csOrange)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("disclaimer")

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 11))
                    .foregroundColor(Color.csOrange)
                    .padding(.top, 1)
                Text("只修改所选 \(model.selectedSlot.title) 的 \(model.selectedSlot.linkName) 符号链接。不会动另一张卡的链接，也不会自动设置双卡的数据线路。")
                    .font(.caption)
                    .foregroundColor(Color.csMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text("/var/mobile/Library/Carrier Bundles/BundleLinks")
                .font(.system(size: 10, weight: .regular, design: .monospaced))
                .foregroundColor(Color.csMuted.opacity(0.8))
        }
    }
}

private struct StatusHeroCard: View {
    let status: CSWorkspaceStatus
    let current: CarrierDescriptor
    let selected: CarrierDescriptor
    let selectedTarget: CarrierTarget
    let isCurrentTargetSelected: Bool
    let slotTitle: String

    private var isLocked: Bool {
        status.directoryReadable && status.directoryMode & 0o222 == 0
    }

    private var pillText: String {
        guard status.accessReady else { return "未就绪" }
        guard status.linkKind == .symbolicLink else {
            return status.linkKind == .missing ? "链接缺失" : "链接异常"
        }
        if isCurrentTargetSelected { return "已生效" }
        return "符号链接正常"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "simcard.fill")
                    .font(.system(size: 11, weight: .bold))
                Text("\(slotTitle) · 当前指向")
                    .font(.caption.weight(.semibold))
                Spacer(minLength: 8)
                HStack(spacing: 5) {
                    StatusDot(color: status.accessReady && status.linkKind == .symbolicLink ? .white : Color(hex: 0xffd18a))
                    Text(pillText)
                        .font(.caption2.weight(.semibold))
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.white.opacity(0.15)))
            }
            .foregroundColor(.white.opacity(0.9))

            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(current.shortName)
                        .font(.system(size: 34, weight: .heavy, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.62)
                    Text(current.code)
                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                        .foregroundColor(.white.opacity(0.7))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .layoutPriority(1)

                Image(systemName: isCurrentTargetSelected ? "checkmark.circle.fill" : "arrow.right")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white.opacity(0.55))

                VStack(alignment: .trailing, spacing: 3) {
                    Text(isCurrentTargetSelected ? "已是当前配置" : "准备切换至")
                        .font(.caption2.weight(.medium))
                        .foregroundColor(.white.opacity(0.66))
                        .lineLimit(1)
                    Text(selected.shortName)
                        .font(.system(size: 25, weight: .bold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.62)
                    Text(selected.code)
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundColor(.white.opacity(0.7))
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                .layoutPriority(1)
            }

            Rectangle()
                .fill(Color.white.opacity(0.18))
                .frame(height: 1)

            HStack(spacing: 6) {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 10, weight: .semibold))
                Text(status.linkName)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                Image(systemName: isLocked ? "lock.fill" : "lock.open.fill")
                    .font(.system(size: 10, weight: .semibold))
                Text(status.directoryModeString)
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
            }
            .foregroundColor(.white.opacity(0.72))
        }
        .padding(20)
        .background(
            ZStack {
                LinearGradient(colors: [selectedTarget.accent, selectedTarget.secondaryAccent],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Circle()
                    .fill(Color.white.opacity(0.10))
                    .frame(width: 220, height: 220)
                    .offset(x: 140, y: -110)
                Circle()
                    .fill(Color.black.opacity(0.06))
                    .frame(width: 150, height: 150)
                    .offset(x: -160, y: 130)
            }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        )
        .shadow(color: selectedTarget.accent.opacity(0.24), radius: 20, x: 0, y: 10)
        .foregroundColor(.white)
    }
}

private struct SlotOptionCard: View {
    let slot: CarrierSlot
    let descriptor: CarrierDescriptor
    let isSelected: Bool
    let action: () -> Void

    private var subline: String {
        descriptor.code == "未检测" ? "未检测" : descriptor.shortName
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(isSelected ? Color.csAccent.opacity(0.15) : Color.csMuted.opacity(0.10))
                    Image(systemName: "simcard.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(isSelected ? Color.csAccent : Color.csMuted)
                }
                .frame(width: 34, height: 34)

                VStack(alignment: .leading, spacing: 1) {
                    Text(slot.title)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    Text(subline)
                        .font(.caption2.weight(.medium))
                        .foregroundColor(isSelected ? Color.csAccent : Color.csMuted)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(isSelected ? Color.csAccent : Color.csMuted.opacity(0.35))
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .fill(isSelected ? Color.csAccent.opacity(0.10) : Color.csCard)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .strokeBorder(isSelected ? Color.csAccent.opacity(0.85) : Color.csCardStroke,
                                  lineWidth: isSelected ? 1.6 : 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(CSPlainButtonStyle())
        .accessibilityLabel("\(slot.title)，\(subline)")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityIdentifier("slot-\(slot.rawValue)")
    }
}

private struct TargetOptionCard: View {
    let target: CarrierTarget
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 11) {
                HStack {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(target.accent.opacity(0.13))
                        Image(systemName: target.iconName)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(target.accent)
                    }
                    .frame(width: 38, height: 38)

                    Spacer()

                    ZStack {
                        Circle()
                            .strokeBorder(isSelected ? target.accent : Color.csMuted.opacity(0.35), lineWidth: 1.5)
                            .frame(width: 22, height: 22)
                        if isSelected {
                            Circle()
                                .fill(target.accent)
                                .frame(width: 22, height: 22)
                            Image(systemName: "checkmark")
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundColor(.white)
                        }
                    }
                }

                Text(target.title)
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)

                Text(target.code)
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundColor(target.accent)
                    .lineLimit(1)

                Text(target.subtitle)
                    .font(.caption2)
                    .foregroundColor(Color.csMuted)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 154, alignment: .topLeading)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Color.csCard)
                    if isSelected {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(LinearGradient(colors: [target.accent.opacity(0.14), target.accent.opacity(0.025)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                    }
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(isSelected ? target.accent.opacity(0.9) : Color.csCardStroke,
                                  lineWidth: isSelected ? 1.7 : 1)
            )
            .shadow(color: Color.black.opacity(isSelected ? 0.06 : 0.025),
                    radius: 12, x: 0, y: 5)
        }
        .buttonStyle(CSPlainButtonStyle())
        .accessibilityLabel("\(target.title)，\(target.subtitle)")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityIdentifier("target-\(target.rawValue)")
    }
}

private struct ChecklistRow: View {
    @Binding var isOn: Bool
    let title: String
    let subtitle: String
    let identifier: String

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                isOn.toggle()
            }
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(isOn ? Color.csAccent : Color.csMuted.opacity(0.55))

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(Color.csMuted)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(CSPlainButtonStyle())
        .accessibilityLabel(title)
        .accessibilityValue(isOn ? "已确认" : "未确认")
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
        .accessibilityIdentifier(identifier)
    }
}
