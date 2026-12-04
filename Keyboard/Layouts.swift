import UIKit

enum KeyboardMode: Equatable {
    case chinese14
    case chinese26
    case english
    case numbers
    case symbols
}

enum KeyStyle {
    case normal
    case function
    case accent
}

enum KeyAction: Equatable {
    case letter(String)
    case chineseKey(Int)
    case insert(String)
    case delete
    case space
    case ret
    case shift
    case language
    case letters
    case mode(KeyboardMode)
    case symbolPage(Int)
    case mic
    case clipboard
    case dismiss
}

struct KeyModel {
    let title: String
    let image: String?
    let action: KeyAction
    let weight: CGFloat
    let style: KeyStyle
    let isSmall: Bool

    init(_ title: String,
         image: String? = nil,
         action: KeyAction,
         weight: CGFloat = 1,
         style: KeyStyle = .normal,
         small: Bool = false) {
        self.title = title
        self.image = image
        self.action = action
        self.weight = weight
        self.style = style
        self.isSmall = small
    }
}

enum LayoutBuilder {
    static func rows(mode: KeyboardMode,
                     symbolPage: Int,
                     returnLabel: String,
                     shift: Bool) -> [[KeyModel]] {
        switch mode {
        case .chinese14:
            return twoKeyRows() + [bottomRow(returnLabel: returnLabel)]
        case .chinese26:
            return qwertyRows(returnLabel: returnLabel, shift: shift, english: false)
        case .english:
            return qwertyRows(returnLabel: returnLabel, shift: shift, english: true)
        case .numbers:
            return numberRows(returnLabel: returnLabel)
        case .symbols:
            return symbolRows(page: symbolPage, returnLabel: returnLabel)
        }
    }

    // MARK: - 14 key

    private static func twoKeyRows() -> [[KeyModel]] {
        var offset = 0
        var result: [[KeyModel]] = []
        for row in TwoKeyLayout.rows {
            var models: [KeyModel] = []
            for letters in row {
                let title = letters.map { String($0) }.joined(separator: " ")
                models.append(KeyModel(title,
                                       action: .chineseKey(offset),
                                       weight: 1,
                                       small: true))
                offset += 1
            }
            result.append(models)
        }
        return result
    }

    // MARK: - 26 key

    private static func qwertyRows(returnLabel: String, shift: Bool, english: Bool) -> [[KeyModel]] {
        let rows = ["qwertyuiop", "asdfghjkl", "zxcvbnm"]
        var result: [[KeyModel]] = []

        for (index, row) in rows.enumerated() {
            var models: [KeyModel] = []
            if index == 2 {
                models.append(KeyModel("", image: shift ? "shift.fill" : "shift",
                                       action: .shift, weight: 1.35, style: .function))
            }
            for ch in row {
                let letter = String(ch)
                let shown = shift ? letter.uppercased() : letter
                models.append(KeyModel(shown, action: .letter(letter)))
            }
            if index == 2 {
                models.append(KeyModel("", image: "delete.left",
                                       action: .delete, weight: 1.35, style: .function))
            }
            result.append(models)
        }

        var bottom: [KeyModel] = []
        bottom.append(KeyModel("123", action: .mode(.numbers), weight: 1.25, style: .function, small: true))
        bottom.append(KeyModel("符号", action: .mode(.symbols), weight: 1.25, style: .function, small: true))
        bottom.append(KeyModel(english ? "," : "，", action: .insert(english ? "," : "，"), weight: 0.9, style: .function))
        bottom.append(KeyModel("空格", action: .space, weight: 4.0, style: .function, small: true))
        bottom.append(KeyModel(english ? "." : "。", action: .insert(english ? "." : "。"), weight: 0.9, style: .function))
        bottom.append(KeyModel(returnLabel, action: .ret, weight: 1.7, style: .accent, small: true))
        result.append(bottom)
        return result
    }

    // MARK: - Numbers

    private static func numberRows(returnLabel: String) -> [[KeyModel]] {
        let rows = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], [".", "0", "-"]]
        var result: [[KeyModel]] = rows.map { row in
            row.map { KeyModel($0, action: .insert($0), weight: 1) }
        }
        result.append([
            KeyModel("ABC", action: .letters, weight: 1.2, style: .function, small: true),
            KeyModel("符号", action: .mode(.symbols), weight: 1.2, style: .function, small: true),
            KeyModel("空格", action: .space, weight: 2.2, style: .function, small: true),
            KeyModel("", image: "delete.left", action: .delete, weight: 1.2, style: .function),
            KeyModel(returnLabel, action: .ret, weight: 1.7, style: .accent, small: true),
        ])
        return result
    }

    // MARK: - Symbols

    private static func symbolRows(page: Int, returnLabel: String) -> [[KeyModel]] {
        let pages: [[[String]]] = [
            [
                ["，", "。", "？", "！", "、"],
                ["；", "：", "“", "”", "‘"],
                ["’", "（", "）", "《", "》"],
                ["【", "】", "…", "—", "·"],
            ],
            [
                ["￥", "$", "€", "£", "%"],
                ["&", "*", "+", "=", "/"],
                ["\\", "|", "<", ">", "~"],
                ["^", "_", "[", "]", "{"],
            ],
        ]
        let safePage = max(0, min(page, pages.count - 1))
        var result: [[KeyModel]] = pages[safePage].map { row in
            row.map { KeyModel($0, action: .insert($0), weight: 1) }
        }

        let pageAction = KeyModel(safePage == 0 ? "更多" : "返回",
                                  action: .symbolPage(safePage == 0 ? 1 : 0),
                                  weight: 1,
                                  style: .function,
                                  small: true)
        if var last = result.last {
            last[last.count - 1] = pageAction
            result[result.count - 1] = last
        }

        result.append([
            KeyModel("123", action: .mode(.numbers), weight: 1.1, style: .function, small: true),
            KeyModel("ABC", action: .letters, weight: 1.1, style: .function, small: true),
            KeyModel("空格", action: .space, weight: 2.2, style: .function, small: true),
            KeyModel("", image: "delete.left", action: .delete, weight: 1.1, style: .function),
            KeyModel(returnLabel, action: .ret, weight: 1.7, style: .accent, small: true),
        ])
        return result
    }

    // MARK: - Shared bottom row (14 key)

    private static func bottomRow(returnLabel: String) -> [KeyModel] {
        var row: [KeyModel] = []
        row.append(KeyModel("123", action: .mode(.numbers), weight: 1.1, style: .function, small: true))
        row.append(KeyModel("符号", action: .mode(.symbols), weight: 1.1, style: .function, small: true))
        row.append(KeyModel("空格", action: .space, weight: 2.8, style: .function, small: true))
        row.append(KeyModel("。", action: .insert("。"), weight: 0.9, style: .function))
        row.append(KeyModel("", image: "delete.left", action: .delete, weight: 1.2, style: .function))
        row.append(KeyModel(returnLabel, action: .ret, weight: 1.7, style: .accent, small: true))
        return row
    }
}
