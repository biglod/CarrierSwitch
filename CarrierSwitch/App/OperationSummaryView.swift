import SwiftUI

struct OperationSummaryView: View {
    let summary: OperationSummary
    @Environment(\.dismiss) private var dismiss

    private var isRestore: Bool {
        summary.kind == .restored
    }

    private var accent: Color {
        isRestore ? Color.csTeal : Color.csGreen
    }

    var body: some View {
        ZStack {
            AppBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    Spacer(minLength: 18)

                    ZStack {
                        Circle()
                            .fill(accent.opacity(0.13))
                            .frame(width: 92, height: 92)
                        Circle()
                            .fill(LinearGradient(colors: [accent, Color.csTeal],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 70, height: 70)
                            .shadow(color: accent.opacity(0.35), radius: 16, x: 0, y: 8)
                        Image(systemName: isRestore ? "arrow.uturn.backward" : "checkmark")
                            .font(.system(size: 30, weight: .heavy))
                            .foregroundColor(.white)
                    }

                    VStack(spacing: 8) {
                        Text(summary.title)
                            .font(.system(size: 29, weight: .bold, design: .rounded))
                        Text(summary.message)
                            .font(.subheadline)
                            .foregroundColor(Color.csMuted)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Card(padding: 18) {
                        VStack(alignment: .leading, spacing: 13) {
                            summaryValue(label: isRestore ? "恢复前" : "切换前",
                                         value: summary.before,
                                         emphasized: false)

                            HStack {
                                Spacer()
                                Image(systemName: "arrow.down")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(Color.csMuted.opacity(0.55))
                                Spacer()
                            }

                            summaryValue(label: isRestore ? "恢复后" : "切换后",
                                         value: summary.after,
                                         emphasized: true)

                            Divider()

                            HStack(spacing: 8) {
                                Image(systemName: "lock.fill")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(Color.csMuted)
                                Text("BundleLinks 目录权限")
                                    .font(.caption)
                                    .foregroundColor(Color.csMuted)
                                Spacer(minLength: 8)
                                Text(summary.directoryModeAfter)
                                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            }

                            if let backupName = summary.backupName {
                                Divider()
                                HStack(alignment: .top, spacing: 8) {
                                    Image(systemName: isRestore ? "clock.arrow.circlepath" : "archivebox.fill")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundColor(Color.csMuted)
                                        .padding(.top, 2)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(isRestore ? "已使用的备份" : "已保存备份")
                                            .font(.caption)
                                            .foregroundColor(Color.csMuted)
                                        Text(backupName)
                                            .font(.system(size: 10, weight: .regular, design: .monospaced))
                                            .foregroundColor(.secondary)
                                            .lineLimit(2)
                                            .truncationMode(.middle)
                                    }
                                }
                            }

                            if let savedCurrentAs = summary.savedCurrentAs {
                                Divider()
                                HStack(alignment: .top, spacing: 8) {
                                    Image(systemName: "tray.and.arrow.down.fill")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundColor(Color.csMuted)
                                        .padding(.top, 2)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("已保留恢复前的链接")
                                            .font(.caption)
                                            .foregroundColor(Color.csMuted)
                                        Text(savedCurrentAs)
                                            .font(.system(size: 10, weight: .regular, design: .monospaced))
                                            .foregroundColor(.secondary)
                                            .lineLimit(2)
                                            .truncationMode(.middle)
                                    }
                                }
                            }
                        }
                    }

                    if !summary.warnings.isEmpty {
                        Card(padding: 15) {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.system(size: 13))
                                    .foregroundColor(Color.csOrange)
                                    .padding(.top, 1)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("注意事项")
                                        .font(.subheadline.weight(.semibold))
                                    Text(summary.warnings.joined(separator: "\n"))
                                        .font(.caption)
                                        .foregroundColor(Color.csMuted)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "power")
                            .font(.system(size: 13, weight: .bold))
                        Text("重启 iPhone 后生效")
                            .font(.subheadline.weight(.semibold))
                    }
                    .foregroundColor(Color.csAccent)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(Capsule().fill(Color.csAccent.opacity(0.10)))

                    Button {
                        dismiss()
                    } label: {
                        Text("完成")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(
                                RoundedRectangle(cornerRadius: 17, style: .continuous)
                                    .fill(LinearGradient(colors: [Color.csAccent, Color.csTeal],
                                                         startPoint: .leading, endPoint: .trailing))
                            )
                    }
                    .buttonStyle(CSPlainButtonStyle())
                    .padding(.top, 2)

                    Spacer(minLength: 12)
                }
                .padding(.horizontal, 22)
                .padding(.top, 8)
            }
        }
    }

    private func summaryValue(label: String, value: String, emphasized: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundColor(Color.csMuted)
                .frame(width: 44, alignment: .leading)
            Text(value)
                .font(.system(size: emphasized ? 18 : 16,
                              weight: emphasized ? .bold : .semibold,
                              design: .rounded))
                .foregroundColor(emphasized ? .primary : Color.csMuted)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
            Spacer(minLength: 0)
        }
    }
}
