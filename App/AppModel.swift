import SwiftUI
import UIKit

final class AppModel: ObservableObject {
    @Published var voiceAuthorized: Bool = SpeechDictation.isAuthorized

    func refreshPermissions() {
        voiceAuthorized = SpeechDictation.isAuthorized
    }

    func requestVoicePermissions() {
        SpeechDictation().requestPermissions { [weak self] _ in
            DispatchQueue.main.async {
                self?.refreshPermissions()
            }
        }
    }

    func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    func openKeyboardSettings() {
        guard let url = URL(string: "App-Prefs:root=General&path=Keyboard/KEYBOARDS") else {
            openAppSettings()
            return
        }
        UIApplication.shared.open(url, options: [:]) { [weak self] success in
            if !success {
                self?.openAppSettings()
            }
        }
    }
}
