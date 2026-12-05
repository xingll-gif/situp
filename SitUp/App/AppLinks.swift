import Foundation
import UIKit

enum AppLinks {
    /// 跳到本 App 的系统设置页（通知权限）。
    static func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
