import UIKit

struct KeyboardState {
    var mode: KeyboardMode
    var shift: Bool
    var candidates: [Candidate]
    var composing: String
    var listening: Bool
    var voiceText: String
    var returnLabel: String
    var symbolPage: Int
}

final class KeyboardView: UIView {
    let candidateBar = CandidateBar()
    private let keysView = KeysView()

    var onAction: ((KeyAction) -> Void)?
    var onLanguage: (() -> Void)?
    var onCandidate: ((Int) -> Void)?
    var onMic: (() -> Void)?
    var onClipboard: (() -> Void)?
    var onDismiss: (() -> Void)?
    var onLayout: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        backgroundColor = Theme.keyboardBackground
        addSubview(candidateBar)
        addSubview(keysView)

        candidateBar.onLanguage = { [weak self] in self?.onLanguage?() }
        candidateBar.onCandidate = { [weak self] index in self?.onCandidate?(index) }
        candidateBar.onMic = { [weak self] in self?.onMic?() }
        candidateBar.onClipboard = { [weak self] in self?.onClipboard?() }
        candidateBar.onDismiss = { [weak self] in self?.onDismiss?() }
        candidateBar.onLayout = { [weak self] in self?.onLayout?() }
        keysView.onAction = { [weak self] action in self?.onAction?(action) }
    }

    func render(_ state: KeyboardState) {
        let language = state.mode == .english ? "英" : "中"
        candidateBar.update(language: language,
                            composing: state.composing,
                            candidates: state.candidates,
                            listening: state.listening,
                            voiceText: state.voiceText)
        keysView.render(rows: LayoutBuilder.rows(mode: state.mode,
                                                  symbolPage: state.symbolPage,
                                                  returnLabel: state.returnLabel,
                                                  shift: state.shift))
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let bar = Theme.barHeight
        candidateBar.frame = CGRect(x: 0, y: 2, width: bounds.width, height: bar)
        keysView.frame = CGRect(x: 0, y: bar + 4, width: bounds.width, height: max(0, bounds.height - bar - 4))
    }
}

final class KeysView: UIView {
    private var rows: [[KeyModel]] = []
    private var rowButtons: [[KeyButton]] = []
    private var signature = ""
    var onAction: ((KeyAction) -> Void)?

    func render(rows: [[KeyModel]]) {
        let newSignature = rows.map { row in
            row.map { "\($0.title)#\($0.image ?? "")#\($0.weight)#\(String(describing: $0.style))" }
                .joined(separator: ",")
        }.joined(separator: ";")

        self.rows = rows
        guard newSignature != signature else { return }
        signature = newSignature
        rebuild()
    }

    private func rebuild() {
        for row in rowButtons {
            for button in row {
                button.removeFromSuperview()
            }
        }

        rowButtons = rows.map { row in
            row.map { model in
                let button = KeyButton(frame: .zero)
                button.configure(model) { [weak self] action in
                    self?.onAction?(action)
                }
                addSubview(button)
                return button
            }
        }
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard !rows.isEmpty, bounds.width > 0, bounds.height > 0 else { return }

        let inset = Theme.sideInset
        let spacing = Theme.rowSpacing
        let count = CGFloat(rows.count)
        let usableHeight = bounds.height - inset * 2 - spacing * (count - 1)
        let rowHeight = max(0, usableHeight / count)
        guard rowHeight > 0 else { return }

        var y = inset
        for (rowIndex, row) in rows.enumerated() {
            let available = bounds.width - inset * 2 - Theme.keySpacing * CGFloat(max(0, row.count - 1))
            let totalWeight = row.reduce(CGFloat(0)) { $0 + $1.weight }
            guard totalWeight > 0 else { continue }
            var x = inset
            for (index, model) in row.enumerated() {
                let width = available * model.weight / totalWeight
                if rowIndex < rowButtons.count, index < rowButtons[rowIndex].count {
                    rowButtons[rowIndex][index].frame = CGRect(x: x, y: y, width: width, height: rowHeight)
                }
                x += width + Theme.keySpacing
            }
            y += rowHeight + spacing
        }
    }
}
