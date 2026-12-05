import SwiftUI
import UIKit
import UniformTypeIdentifiers
import UserNotifications
import SitUpCore

struct SettingsView: View {
    @EnvironmentObject private var model: SitViewModel

    @State private var exportDocument: BackupDocument?
    @State private var isExporterPresented = false
    @State private var isImporterPresented = false
    @State private var isResetPresented = false

    var body: some View {
        NavigationStack {
            form
                .navigationTitle("设置")
        }
        .fileExporter(
            isPresented: $isExporterPresented,
            document: exportDocument,
            contentType: .json,
            defaultFilename: "situp-backup"
        ) { _ in }
        .fileImporter(
            isPresented: $isImporterPresented,
            allowedContentTypes: [.json]
        ) { result in
            handleImport(result)
        }
        .confirmationDialog(
            "清空所有记录？",
            isPresented: $isResetPresented,
            titleVisibility: .visible
        ) {
            Button("清空", role: .destructive) { model.resetAll() }
            Button("取消", role: .cancel) {}
        } message: {
            Text("会删除全部久坐记录，设置保留。此操作不可撤销。")
        }
        .alert("提示", isPresented: errorBinding) {
            Button("好", role: .cancel) { model.errorMessage = nil }
        } message: {
            Text(model.errorMessage ?? "")
        }
    }

    // MARK: - 表单

    private var form: some View {
        Form {
            Section("提醒") {
                Stepper(value: durationBinding, in: AppSettings.sitDurationRange, step: 5) {
                    settingRow("久坐时长", value: "\(model.settings.sitDurationMinutes) 分钟")
                }
                Stepper(value: maxNagsBinding, in: AppSettings.maxNagsRange) {
                    settingRow("超时重复提醒", value: model.settings.maxNags == 0 ? "关闭" : "\(model.settings.maxNags) 次")
                }
                Stepper(value: nagIntervalBinding, in: AppSettings.nagIntervalRange) {
                    settingRow("重复间隔", value: "\(model.settings.nagIntervalMinutes) 分钟")
                }
                Toggle("提示音", isOn: soundBinding)
            }

            Section("免打扰") {
                Toggle("启用免打扰时段", isOn: quietEnabledBinding)
                if model.settings.quietHoursEnabled {
                    Picker("开始", selection: quietStartBinding) {
                        ForEach(0...23, id: \.self) { hour in
                            Text(String(format: "%02d:00", hour)).tag(hour)
                        }
                    }
                    .pickerStyle(.menu)
                    Picker("结束", selection: quietEndBinding) {
                        ForEach(0...23, id: \.self) { hour in
                            Text(String(format: "%02d:00", hour)).tag(hour)
                        }
                    }
                    .pickerStyle(.menu)
                }
                Text("落在时段内的提醒会被跳过（不含你主动点的「5 分钟后再提醒」）。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("通知") {
                HStack {
                    Text("通知权限")
                    Spacer()
                    Text(authorizationStatusText)
                        .foregroundStyle(.secondary)
                }
                if model.authorizationStatus == .denied {
                    Button("去系统设置开启") {
                        AppLinks.openSystemSettings()
                    }
                }
                Button("发送测试通知") {
                    model.sendTestNotification()
                }
                Text("提醒由系统本地通知触发，不需要网络，也不会收集任何数据。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("数据") {
                Button("导出备份") { prepareExport() }
                Button("导入备份") { isImporterPresented = true }
                Button("清空所有记录", role: .destructive) { isResetPresented = true }
            }

            Section("关于") {
                HStack {
                    Text("版本")
                    Spacer()
                    Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")
                        .foregroundStyle(.secondary)
                }
                Text("久坐提醒 v1 · 全部数据仅保存在本机。\n免费 Apple ID 签名 7 天到期，请用 AltStore 自动续签，或重新用 Sideloadly 安装同一 .ipa（数据会保留）。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func settingRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - 绑定

    private var durationBinding: Binding<Int> {
        Binding(
            get: { model.settings.sitDurationMinutes },
            set: { value in model.updateSettings { $0.sitDurationMinutes = value } }
        )
    }

    private var maxNagsBinding: Binding<Int> {
        Binding(
            get: { model.settings.maxNags },
            set: { value in model.updateSettings { $0.maxNags = value } }
        )
    }

    private var nagIntervalBinding: Binding<Int> {
        Binding(
            get: { model.settings.nagIntervalMinutes },
            set: { value in model.updateSettings { $0.nagIntervalMinutes = value } }
        )
    }

    private var soundBinding: Binding<Bool> {
        Binding(
            get: { model.settings.soundEnabled },
            set: { value in model.updateSettings { $0.soundEnabled = value } }
        )
    }

    private var quietEnabledBinding: Binding<Bool> {
        Binding(
            get: { model.settings.quietHoursEnabled },
            set: { value in model.updateSettings { $0.quietHoursEnabled = value } }
        )
    }

    private var quietStartBinding: Binding<Int> {
        Binding(
            get: { model.settings.quietStartHour },
            set: { value in model.updateSettings { $0.quietStartHour = value } }
        )
    }

    private var quietEndBinding: Binding<Int> {
        Binding(
            get: { model.settings.quietEndHour },
            set: { value in model.updateSettings { $0.quietEndHour = value } }
        )
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { model.errorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    model.errorMessage = nil
                }
            }
        )
    }

    // MARK: - 其他

    private var authorizationStatusText: String {
        switch model.authorizationStatus {
        case .authorized:
            return "已开启"
        case .denied:
            return "已关闭"
        case .provisional:
            return "静默推送"
        case .ephemeral:
            return "临时授权"
        case .notDetermined:
            return "未设置"
        @unknown default:
            return "未知"
        }
    }

    private func prepareExport() {
        guard let data = model.makeBackupData() else {
            model.errorMessage = "生成备份失败"
            return
        }
        exportDocument = BackupDocument(data: data)
        isExporterPresented = true
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            let scoped = url.startAccessingSecurityScopedResource()
            defer {
                if scoped {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            do {
                let data = try Data(contentsOf: url)
                model.importBackup(data)
            } catch {
                model.errorMessage = "读取文件失败"
            }
        case .failure:
            model.errorMessage = "选择文件失败"
        }
    }
}
