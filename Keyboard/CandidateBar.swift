import UIKit

final class CandidateBar: UIView {
    private let languageButton = UIButton(type: .system)
    private let composingLabel = UILabel()
    private let scrollView = UIScrollView()
    private let stack = UIStackView()
    private let micButton = UIButton(type: .system)
    private let clipboardButton = UIButton(type: .system)
    private let dismissButton = UIButton(type: .system)
    private let layoutButton = UIButton(type: .system)
    private var candidateButtons: [UIButton] = []
    private var listening = false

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
        backgroundColor = .clear

        languageButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        languageButton.setTitleColor(Theme.accent, for: .normal)
        languageButton.addTarget(self, action: #selector(languageTapped), for: .touchUpInside)
        addSubview(languageButton)

        composingLabel.font = UIFont.systemFont(ofSize: 13, weight: .regular)
        composingLabel.textColor = Theme.secondaryText
        composingLabel.lineBreakMode = .byTruncatingTail
        composingLabel.isHidden = true
        addSubview(composingLabel)

        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.alwaysBounceVertical = false
        scrollView.alwaysBounceHorizontal = false
        addSubview(scrollView)

        stack.axis = .horizontal
        stack.alignment = .fill
        stack.spacing = 17
        stack.translatesAutoresizingMaskIntoConstraints = true
        scrollView.addSubview(stack)

        configureIconButton(micButton, name: "mic.fill", action: #selector(micTapped))
        configureIconButton(clipboardButton, name: "doc.on.clipboard", action: #selector(clipboardTapped))
        configureIconButton(dismissButton, name: "keyboard.chevron.compact.down", action: #selector(dismissTapped))
        configureIconButton(layoutButton, name: "square.grid.3x2", action: #selector(layoutTapped))
        micButton.tintColor = Theme.keyText
        clipboardButton.tintColor = Theme.keyText
        dismissButton.tintColor = Theme.keyText
        layoutButton.tintColor = Theme.accent
    }

    private func configureIconButton(_ button: UIButton, name: String, action: Selector) {
        let config = UIImage.SymbolConfiguration(pointSize: 16, weight: .regular)
        button.setImage(UIImage(systemName: name, withConfiguration: config), for: .normal)
        button.addTarget(self, action: action, for: .touchUpInside)
        addSubview(button)
    }

    func update(language: String,
                composing: String,
                candidates: [Candidate],
                listening: Bool,
                voiceText: String) {
        languageButton.setTitle(language, for: .normal)
        self.listening = listening

        let config = UIImage.SymbolConfiguration(pointSize: 16, weight: .regular)
        micButton.setImage(UIImage(systemName: listening ? "stop.fill" : "mic.fill",
                                   withConfiguration: config), for: .normal)
        micButton.tintColor = listening ? Theme.destructive : Theme.keyText

        if listening {
            composingLabel.text = voiceText.isEmpty ? "正在听…" : voiceText
            composingLabel.textColor = Theme.secondaryText
        } else {
            composingLabel.text = composing
            composingLabel.textColor = Theme.secondaryText
        }
        composingLabel.isHidden = (composingLabel.text ?? "").isEmpty

        rebuildCandidates(listening ? [] : candidates)
        setNeedsLayout()
    }

    private func rebuildCandidates(_ candidates: [Candidate]) {
        for view in stack.arrangedSubviews {
            stack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        candidateButtons.removeAll()

        for (index, candidate) in candidates.enumerated() {
            let button = UIButton(type: .system)
            button.setTitle(candidate.text, for: .normal)
            button.titleLabel?.font = Theme.candidateFont
            button.setTitleColor(Theme.keyText, for: .normal)
            button.tag = index
            button.addTarget(self, action: #selector(candidateTapped(_:)), for: .touchUpInside)
            stack.addArrangedSubview(button)
            candidateButtons.append(button)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let height = bounds.height
        guard height > 0 else { return }

        let buttonSize: CGFloat = 34
        let buttonY = (height - buttonSize) / 2

        languageButton.frame = CGRect(x: 3, y: buttonY, width: 38, height: buttonSize)

        var rightEdge = bounds.width - 3
        for button in [dismissButton, clipboardButton, micButton, layoutButton] {
            button.frame = CGRect(x: rightEdge - buttonSize, y: buttonY, width: buttonSize, height: buttonSize)
            rightEdge -= buttonSize + 1
        }

        var cursor: CGFloat = 44
        let maxLabelWidth: CGFloat = listening ? 150 : 96

        if !composingLabel.isHidden {
            let wanted = composingLabel.intrinsicContentSize.width + 4
            let width = min(maxLabelWidth, max(0, wanted))
            composingLabel.frame = CGRect(x: cursor, y: 0, width: width, height: height)
            cursor += width + 4
        } else {
            composingLabel.frame = .zero
        }

        let scrollWidth = max(0, rightEdge - cursor)
        scrollView.frame = CGRect(x: cursor, y: 2, width: scrollWidth, height: height - 4)

        let needed = stack.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).width
        stack.frame = CGRect(x: 0,
                             y: 0,
                             width: max(scrollView.bounds.width, needed),
                             height: scrollView.bounds.height)
        scrollView.contentSize = stack.frame.size
    }

    @objc private func languageTapped() {
        onLanguage?()
    }

    @objc private func candidateTapped(_ sender: UIButton) {
        onCandidate?(sender.tag)
    }

    @objc private func micTapped() {
        onMic?()
    }

    @objc private func clipboardTapped() {
        onClipboard?()
    }

    @objc private func dismissTapped() {
        onDismiss?()
    }

    @objc private func layoutTapped() {
        onLayout?()
    }
}
