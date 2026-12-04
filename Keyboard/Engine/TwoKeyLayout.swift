import Foundation

/// The mainstream 14-key layout (5 + 5 + 4). Every key holds two letters,
/// exactly like 讯飞/搜狗 的 14 键布局。
enum TwoKeyLayout {
    static let rows: [[String]] = [
        ["qw", "er", "ty", "ui", "op"],
        ["as", "df", "gh", "jk", "l"],
        ["zx", "cv", "bn", "m"],
    ]

    static let keys: [String] = rows.flatMap { $0 }

    static func letters(at index: Int) -> [Character] {
        guard index >= 0, index < keys.count else { return [] }
        return Array(keys[index])
    }

    static func keyLabel(at index: Int) -> String {
        guard index >= 0, index < keys.count else { return "" }
        return keys[index]
    }
}
