import UIKit

final class KeyButton: UIButton {
    private(set) var action: KeyAction = .dismiss
    private var onTrigger: ((KeyAction) -> Void)?
    private var repeatTimer: Timer?
    private var style: KeyStyle = .normal

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    deinit {
        repeatTimer?.invalidate()
    }

    private func setup() {
        layer.cornerRadius = Theme.corner
        layer.cornerCurve = .continuous
        titleLabel?.font = Theme.keyFont
        titleLabel?.adjustsFontSizeToFitWidth = true
        titleLabel?.minimumScaleFactor = 0.55
        titleLabel?.textAlignment = .center
        setTitleColor(Theme.keyText, for: .normal)
        tintColor = Theme.keyText
        adjustsImageWhenHighlighted = false
        isMultipleTouchEnabled = false

        addTarget(self, action: #selector(handleTouchDown), for: .touchDown)
        addTarget(self, action: #selector(handleTouchUpInside), for: .touchUpInside)
        addTarget(self, action: #selector(handleTouchCancelled), for: [.touchUpOutside, .touchCancel])
    }

    func configure(_ model: KeyModel, trigger: @escaping (KeyAction) -> Void) {
        action = model.action
        onTrigger = trigger
        style = model.style
        backgroundColor = background(for: model.style)

        if let imageName = model.image {
            setImage(UIImage(systemName: imageName), for: .normal)
            setTitle(nil, for: .normal)
            tintColor = model.style == .accent ? .white : Theme.keyText
            let config = UIImage.SymbolConfiguration(pointSize: 17, weight: .regular)
            setPreferredSymbolConfiguration(config, forImageIn: .normal)
            imageView?.contentMode = .scaleAspectFit
        } else {
            setImage(nil, for: .normal)
            setTitle(model.title, for: .normal)
            if model.title.contains(" ") {
                titleLabel?.font = Theme.dualFont
            } else if model.isSmall {
                titleLabel?.font = Theme.functionFont
            } else {
                titleLabel?.font = Theme.keyFont
            }
            setTitleColor(model.style == .accent ? .white : Theme.keyText, for: .normal)
        }

        if model.title == "空格" || model.title == "换行" || model.title == "搜索" || model.title == "发送" {
            titleLabel?.font = Theme.functionFont
        }
        accessibilityLabel = model.title.isEmpty ? (model.image ?? "") : model.title
    }

    private func background(for style: KeyStyle) -> UIColor {
        switch style {
        case .normal: return Theme.keyBackground
        case .function: return Theme.functionKey
        case .accent: return Theme.accent
        }
    }

    private func pressedBackground(for style: KeyStyle) -> UIColor {
        switch style {
        case .normal: return Theme.keyPressed
        case .function: return Theme.functionKeyPressed
        case .accent: return Theme.accentPressed
        }
    }

    @objc private func handleTouchDown() {
        backgroundColor = pressedBackground(for: style)
        Haptics.tap()
        UIView.animate(withDuration: 0.05) {
            self.transform = CGAffineTransform(scaleX: 0.97, y: 0.97)
        }
        if action == .delete {
            trigger()
            startRepeat()
        }
    }

    @objc private func handleTouchUpInside() {
        stopRepeat()
        resetVisual()
        if action != .delete {
            trigger()
        }
    }

    @objc private func handleTouchCancelled() {
        stopRepeat()
        resetVisual()
    }

    private func trigger() {
        onTrigger?(action)
    }

    private func resetVisual() {
        backgroundColor = background(for: style)
        UIView.animate(withDuration: 0.08) {
            self.transform = .identity
        }
    }

    private func startRepeat() {
        stopRepeat()
        let timer = Timer(timeInterval: 0.085, repeats: true) { [weak self] _ in
            self?.trigger()
        }
        timer.fireDate = Date().addingTimeInterval(0.42)
        RunLoop.main.add(timer, forMode: .common)
        repeatTimer = timer
    }

    private func stopRepeat() {
        repeatTimer?.invalidate()
        repeatTimer = nil
    }
}
