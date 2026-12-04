import UIKit

enum Theme {
    static let keyboardBackground = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.10, green: 0.10, blue: 0.11, alpha: 1)
            : UIColor(red: 0.93, green: 0.94, blue: 0.96, alpha: 1)
    }

    static let keyBackground = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.23, green: 0.23, blue: 0.25, alpha: 1)
            : UIColor.white
    }

    static let keyPressed = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.34, green: 0.34, blue: 0.37, alpha: 1)
            : UIColor(red: 0.84, green: 0.86, blue: 0.90, alpha: 1)
    }

    static let functionKey = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.17, green: 0.17, blue: 0.19, alpha: 1)
            : UIColor(red: 0.80, green: 0.82, blue: 0.86, alpha: 1)
    }

    static let functionKeyPressed = UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.28, green: 0.28, blue: 0.31, alpha: 1)
            : UIColor(red: 0.71, green: 0.74, blue: 0.79, alpha: 1)
    }

    static let accent = UIColor(red: 0.16, green: 0.47, blue: 0.98, alpha: 1)
    static let accentPressed = UIColor(red: 0.10, green: 0.36, blue: 0.82, alpha: 1)
    static let destructive = UIColor(red: 0.95, green: 0.30, blue: 0.26, alpha: 1)

    static let keyText = UIColor.label
    static let secondaryText = UIColor.secondaryLabel

    static let corner: CGFloat = 8
    static let barHeight: CGFloat = 46
    static let rowSpacing: CGFloat = 6
    static let keySpacing: CGFloat = 6
    static let sideInset: CGFloat = 5

    static let keyFont = UIFont.systemFont(ofSize: 21, weight: .regular)
    static let dualFont = UIFont.systemFont(ofSize: 17, weight: .regular)
    static let functionFont = UIFont.systemFont(ofSize: 15, weight: .medium)
    static let candidateFont = UIFont.systemFont(ofSize: 19, weight: .regular)
}
