import UIKit

enum Haptics {
    private static let light = UIImpactFeedbackGenerator(style: .light)

    static func prepare() {
        light.prepare()
    }

    static func tap() {
        light.impactOccurred()
    }
}
