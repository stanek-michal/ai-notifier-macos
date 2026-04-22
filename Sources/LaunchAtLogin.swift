import Foundation
import ServiceManagement

enum LaunchAtLogin {
    static func set(_ enabled: Bool) {
        let service = SMAppService.mainApp
        do {
            if enabled {
                if service.status != .enabled {
                    try service.register()
                }
            } else {
                if service.status == .enabled {
                    try service.unregister()
                }
            }
        } catch {
            AppLogger.error("LaunchAtLogin toggle failed: \(error)")
        }
    }
}
