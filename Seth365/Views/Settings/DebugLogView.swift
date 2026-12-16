//
//  DebugLogView.swift
//  Seth365
//
//  调试日志查看页面
//

import SwiftUI
#if os(macOS)
import AppKit
#endif

/// 调试日志查看页面
struct DebugLogView: View {
    @ObservedObject private var logService = DebugLogService.shared
    @State private var selectedLevel: LogLevel?
    @State private var showShareSheet = false
    @State private var exportedText = ""

    var filteredLogs: [LogEntry] {
        if let level = selectedLevel {
            return logService.logs.filter { $0.level == level }
        }
        return logService.logs
    }

    var body: some View {
        VStack(spacing: 0) {
            // 筛选器
            filterBar

            // 日志列表
            if filteredLogs.isEmpty {
                emptyState
            } else {
                logList
            }
        }
        .navigationTitle("运行日志")
        .inlineNavigationTitle()
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button(action: shareLog) {
                        Label("导出日志", systemImage: "square.and.arrow.up")
                    }

                    Button(role: .destructive, action: clearLogs) {
                        Label("清除日志", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        #if os(iOS)
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(items: [exportedText])
        }
        #endif
    }

    // MARK: - 筛选栏

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                LogFilterChip(title: "全部", isSelected: selectedLevel == nil) {
                    selectedLevel = nil
                }

                LogFilterChip(title: "✅ 成功", isSelected: selectedLevel == .success) {
                    selectedLevel = .success
                }

                LogFilterChip(title: "⚠️ 警告", isSelected: selectedLevel == .warning) {
                    selectedLevel = .warning
                }

                LogFilterChip(title: "❌ 错误", isSelected: selectedLevel == .error) {
                    selectedLevel = .error
                }

                LogFilterChip(title: "ℹ️ 信息", isSelected: selectedLevel == .info) {
                    selectedLevel = .info
                }

                LogFilterChip(title: "🔍 调试", isSelected: selectedLevel == .debug) {
                    selectedLevel = .debug
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
        .background(Oracle.night)
    }

    // MARK: - 日志列表

    private var logList: some View {
        List {
            ForEach(filteredLogs) { entry in
                LogEntryRow(entry: entry)
                    .listRowBackground(Color.clear)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Oracle.night)
    }

    // MARK: - 空状态

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.text")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text("暂无日志")
                .font(.headline)
                .foregroundColor(.secondary)

            Text("运行快捷指令或使用 App 后会产生日志")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Oracle.night)
    }

    // MARK: - 操作

    private func shareLog() {
        exportedText = logService.exportLogs()
        #if os(iOS)
        showShareSheet = true
        #else
        // macOS 没有分享面板：直接拷进剪贴板
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(exportedText, forType: .string)
        #endif
    }

    private func clearLogs() {
        logService.clearLogs()
    }
}

// MARK: - 日志筛选按钮

private struct LogFilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(isSelected ? .semibold : .regular)
                .padding(.horizontal, 12)
                .frame(minHeight: 44) // 确保最小触摸目标 44pt
                .lineLimit(1)
                .background(isSelected ? Oracle.gold : Color.white.opacity(0.08))
                .foregroundColor(isSelected ? Oracle.onGold : Oracle.inkSoft)
                .cornerRadius(22)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 日志条目行

private struct LogEntryRow: View {
    let entry: LogEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(entry.level.rawValue)
                Text(entry.source)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(Oracle.gold)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Oracle.gold.opacity(0.12))
                    .cornerRadius(4)
                Spacer()
                Text(entry.formattedTime)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Text(entry.message)
                .font(.caption)
                .foregroundColor(.primary)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - 分享 Sheet

#if os(iOS)
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
#endif

#Preview {
    NavigationStack {
        DebugLogView()
    }
}
