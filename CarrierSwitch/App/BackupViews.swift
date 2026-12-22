import SwiftUI

struct RestorePrompt: Identifiable {
    let id = UUID()
    let name: String
    let target: String
    let originalDirectoryMode: UInt32
}

struct BackupSectionView: View {
    @EnvironmentObject private var model: CarrierSwitchModel
    @State private var restorePrompt: RestorePrompt?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeading("备份与恢复", subtitle: "每张卡只保留最新一份自动备份")

            Card(padding: 16) {
                VStack(alignment: .leading, spacing: 14) {
                    if let record = model.backupRecord, let item = model.activeBackup {
                        activeBackupRow(record: record, item: item)
                    } else {
                        HStack(alignment: .top, spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(Color.csTeal.opacity(0.12))
                                Image(systemName: "arrow.uturn.backward")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(Color.csTeal)
                            }
                            .frame(width: 38, height: 38)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(model.backups.isEmpty ? "还没有备份" : "没有最近一次的备份记录")
                                    .font(.subheadline.weight(.semibold))
                                Text(model.backups.isEmpty
                                     ? "切换时会自动把当前的符号链接保存为备份。"
                                     : "可以在全部历史备份里选择一份恢复。")
                                    .font(.caption)
                                    .foregroundColor(Color.csMuted)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    if !model.backups.isEmpty {
                        Divider()
                        Button {
                            model.showAllBackups = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "clock.arrow.circlepath")
                                Text("查看全部历史备份（\(model.backups.count)）")
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 11, weight: .bold))
                            }
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(Color.csAccent)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(CSPlainButtonStyle())
                        .accessibilityIdentifier("all-backups-button")
                    }
                }
            }
        }
        .alert(item: $restorePrompt) { prompt in
            Alert(
                title: Text("恢复这个备份？"),
                message: Text(restoreConfirmationMessage(prompt)),
                primaryButton: .cancel(Text("取消")),
                secondaryButton: .default(Text("恢复")) {
                    model.restoreBackup(named: prompt.name)
                }
            )
        }
    }

    private func activeBackupRow(record: BackupRecord, item: CSBackupItem) -> some View {
        let descriptor = CarrierDescriptor.describe(item.target)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(Color.csTeal.opacity(0.12))
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Color.csTeal)
                }
                .frame(width: 38, height: 38)

                VStack(alignment: .leading, spacing: 3) {
                    Text("恢复到 \(descriptor.fullName)")
                        .font(.subheadline.weight(.semibold))
                    Text("上一次的配置 · \(descriptor.code) · 备份于 \(backupDate(record.createdAt))")
                        .font(.caption)
                        .foregroundColor(Color.csMuted)
                        .lineLimit(2)
                }

                Spacer(minLength: 4)

                Button {
                    restorePrompt = RestorePrompt(name: item.name,
                                                  target: item.target,
                                                  originalDirectoryMode: record.originalDirectoryMode)
                } label: {
                    Text("恢复")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(Color.csTeal)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.csTeal.opacity(0.12)))
                }
                .buttonStyle(CSPlainButtonStyle())
                .disabled(model.isWorking)
            }

            HStack(spacing: 6) {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 10))
                Text(record.name)
                    .font(.system(size: 10, weight: .regular, design: .monospaced))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .foregroundColor(Color.csMuted.opacity(0.85))
        }
    }

    private func backupDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_Hans_CN")
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: date)
    }

    private func restoreConfirmationMessage(_ prompt: RestorePrompt) -> String {
        let descriptor = CarrierDescriptor.describe(prompt.target)
        let mode = String(format: "%04o", prompt.originalDirectoryMode)
        return "\(model.selectedSlot.title) 的 \(model.selectedSlot.linkName) 将指向 \(descriptor.fullName)（\(descriptor.code)）。\n\n当前链接会另存为备份，并取代这张卡之前的自动备份。完成后 BundleLinks 的权限会恢复为 \(mode)。\n\n重启 iPhone 后生效。"
    }
}

/// One alert at a time: iOS 15 shows only the last `.alert(item:)` on a view.
private enum BackupListAlert: Identifiable {
    case restore(RestorePrompt)
    case delete(CSBackupItem)
    case cleanUp([CSBackupItem])
    case problem(ModelAlert)

    var id: String {
        switch self {
        case .restore(let prompt): return "restore-\(prompt.id)"
        case .delete(let item): return "delete-\(item.name)"
        case .cleanUp: return "clean-up"
        case .problem(let alert): return "problem-\(alert.id)"
        }
    }
}

struct AllBackupsView: View {
    @EnvironmentObject private var model: CarrierSwitchModel
    @Environment(\.dismiss) private var dismiss
    @State private var activeAlert: BackupListAlert?

    var body: some View {
        NavigationView {
            ZStack {
                AppBackground()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        if model.backups.isEmpty {
                            emptyState
                        } else {
                            Text("只显示 \(model.selectedSlot.title) 的 \(model.selectedSlot.linkName) 备份。自动备份只保留最新一份，手工备份不会被自动清理。删除备份不影响当前配置。恢复时，当前配置会另存为新的自动备份。重启 iPhone 后生效。")
                                .font(.footnote)
                                .foregroundColor(Color.csMuted)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.horizontal, 2)

                            if !model.oldAutomaticBackups.isEmpty {
                                cleanUpButton
                            }

                            ForEach(model.backups, id: \.name) { item in
                                backupRow(item)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
            }
            .navigationTitle("全部历史备份")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                        .foregroundColor(Color.csAccent)
                }
            }
        }
        .navigationViewStyle(.stack)
        .alert(item: $activeAlert) { alert in
            switch alert {
            case .restore(let prompt): return restoreAlert(prompt)
            case .delete(let item): return deleteAlert(item)
            case .cleanUp(let items): return cleanUpAlert(items)
            case .problem(let problem):
                return Alert(title: Text(problem.title),
                             message: Text(problem.message),
                             dismissButton: .default(Text("知道了")))
            }
        }
    }

    private func restoreAlert(_ prompt: RestorePrompt) -> Alert {
        let descriptor = CarrierDescriptor.describe(prompt.target)
        return Alert(
            title: Text("恢复这个备份？"),
            message: Text("\(model.selectedSlot.title) 的 \(model.selectedSlot.linkName) 将指向 \(descriptor.fullName)（\(descriptor.code)）。\n\n当前链接会另存为备份，并取代这张卡之前的自动备份。重启 iPhone 后生效。"),
            primaryButton: .cancel(Text("取消")),
            secondaryButton: .default(Text("恢复")) {
                let name = prompt.name
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                    model.restoreBackup(named: name)
                }
            }
        )
    }

    private func deleteAlert(_ item: CSBackupItem) -> Alert {
        let descriptor = CarrierDescriptor.describe(item.target)
        var message = "将删除 \(model.selectedSlot.title) 指向 \(descriptor.fullName)（\(descriptor.code)）的备份，删除后无法找回。当前配置不受影响。"
        if model.backups.count == 1 {
            message += "\n\n这是这张卡仅剩的一份备份。"
        }
        return Alert(
            title: Text("删除这个备份？"),
            message: Text(message),
            primaryButton: .cancel(Text("取消")),
            secondaryButton: .destructive(Text("删除")) { delete([item]) }
        )
    }

    private func cleanUpAlert(_ items: [CSBackupItem]) -> Alert {
        Alert(
            title: Text("删除 \(items.count) 份旧的自动备份？"),
            message: Text("\(model.selectedSlot.title) 只保留最新一份自动备份，删除后无法找回。手工备份和当前配置不受影响。"),
            primaryButton: .cancel(Text("取消")),
            secondaryButton: .destructive(Text("删除")) { delete(items) }
        )
    }

    private func delete(_ items: [CSBackupItem]) {
        model.deleteBackups(named: items.map(\.name)) { problem in
            guard let problem else { return }
            // Wait until the confirmation is gone, or the next alert is dropped.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                activeAlert = .problem(problem)
            }
        }
    }

    private var cleanUpButton: some View {
        Button {
            activeAlert = .cleanUp(model.oldAutomaticBackups)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "trash")
                Text("删除旧的自动备份（\(model.oldAutomaticBackups.count)）")
                Spacer()
            }
            .font(.subheadline.weight(.semibold))
            .foregroundColor(.red)
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.red.opacity(0.10)))
            .contentShape(Rectangle())
        }
        .buttonStyle(CSPlainButtonStyle())
        .accessibilityIdentifier("delete-old-backups-button")
        .disabled(model.isWorking)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 33, weight: .medium))
                .foregroundColor(Color.csMuted.opacity(0.55))
            Text("还没有历史备份")
                .font(.headline)
            Text("切换一次后，所选卡原来的 \(model.selectedSlot.linkName) 符号链接会出现在这里。")
                .font(.footnote)
                .foregroundColor(Color.csMuted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 80)
        .padding(.horizontal, 28)
    }

    private func backupRow(_ item: CSBackupItem) -> some View {
        let descriptor = CarrierDescriptor.describe(item.target)
        let isCurrentRecord = model.backupRecord?.name == item.name
        return Card(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(Color.csAccent.opacity(0.10))
                        Image(systemName: descriptor.iconName)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(Color.csAccent)
                    }
                    .frame(width: 38, height: 38)

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(descriptor.fullName)
                                .font(.subheadline.weight(.semibold))
                            if isCurrentRecord {
                                Text("应用备份")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(Color.csTeal)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(Color.csTeal.opacity(0.11)))
                            } else if !item.automatic {
                                Text("手工备份")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(Color.csMuted)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(Color.csMuted.opacity(0.12)))
                            }
                        }
                        Text("指向 · \(descriptor.code)")
                            .font(.caption)
                            .foregroundColor(Color.csMuted)
                    }

                    Spacer(minLength: 4)
                }

                Text(item.name)
                    .font(.system(size: 10, weight: .regular, design: .monospaced))
                    .foregroundColor(Color.csMuted.opacity(0.9))
                    .lineLimit(2)
                    .truncationMode(.middle)

                HStack {
                    Text(item.target)
                        .font(.system(size: 10, weight: .regular, design: .monospaced))
                        .foregroundColor(Color.csMuted.opacity(0.8))
                        .lineLimit(2)
                        .truncationMode(.middle)
                    Spacer(minLength: 8)
                    Button {
                        activeAlert = .delete(item)
                    } label: {
                        Text("删除")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.red)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(Color.red.opacity(0.10)))
                    }
                    .buttonStyle(CSPlainButtonStyle())
                    .accessibilityIdentifier("delete-backup-button")
                    .disabled(model.isWorking)
                    Button {
                        activeAlert = .restore(RestorePrompt(
                            name: item.name,
                            target: item.target,
                            originalDirectoryMode: isCurrentRecord ? (model.backupRecord?.originalDirectoryMode ?? 0o755) : 0o755
                        ))
                    } label: {
                        Text("恢复")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(Color.csAccent))
                    }
                    .buttonStyle(CSPlainButtonStyle())
                    .accessibilityIdentifier("restore-backup-button")
                    .disabled(model.isWorking)
                }
            }
        }
    }
}
