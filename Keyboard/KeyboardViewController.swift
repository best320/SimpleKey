import UIKit

final class KeyboardViewController: UIInputViewController {
    private let keyboardView = KeyboardView()
    private let speech = SpeechDictation()
    private let composerQueue = DispatchQueue(label: "simplekey.composer", qos: .userInteractive)

    private var heightConstraint: NSLayoutConstraint?
    private var appliedHeight: CGFloat = 0

    private var mode: KeyboardMode = .chinese14
    private var lastLetterMode: KeyboardMode = .chinese14
    private var returnMode: KeyboardMode = .chinese14
    private var symbolPage = 0
    private var shift = false
    private var composingKeys: [Int] = []
    private var composingLetters: [Character] = []
    private var candidates: [Candidate] = []
    private var generation = 0
    private var voiceText = ""
    private var clipboardPanel: ClipboardPanel?

    private var isComposing: Bool {
        !composingKeys.isEmpty || !composingLetters.isEmpty
    }

    private var composingText: String {
        if mode == .chinese26, !composingLetters.isEmpty {
            return String(composingLetters)
        }
        return ""
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = Theme.keyboardBackground
        keyboardView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(keyboardView)
        NSLayoutConstraint.activate([
            keyboardView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            keyboardView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            keyboardView.topAnchor.constraint(equalTo: view.topAnchor),
            keyboardView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])

        let constraint = view.heightAnchor.constraint(equalToConstant: preferredHeight(for: mode))
        constraint.priority = UILayoutPriority(999)
        constraint.isActive = true
        heightConstraint = constraint
        appliedHeight = preferredHeight(for: mode)

        keyboardView.onAction = { [weak self] action in self?.handle(action) }
        keyboardView.onLanguage = { [weak self] in self?.toggleLanguage() }
        keyboardView.onCandidate = { [weak self] index in self?.selectCandidate(index) }
        keyboardView.onMic = { [weak self] in self?.toggleVoice() }
        keyboardView.onClipboard = { [weak self] in self?.toggleClipboard() }
        keyboardView.onDismiss = { [weak self] in self?.advanceToNextInputMode() }
        keyboardView.onLayout = { [weak self] in self?.toggleLayout() }

        speech.onPartial = { [weak self] text in
            guard let self = self else { return }
            self.voiceText = text
            self.render()
        }
        speech.onFinal = { [weak self] text in
            guard let self = self else { return }
            self.commitComposition()
            self.textDocumentProxy.insertText(text)
            self.voiceText = ""
            self.render()
        }
        speech.onState = { [weak self] state in
            guard let self = self else { return }
            if case let .error(message) = state {
                self.voiceText = ""
                self.showMessage(message)
            }
            self.render()
        }

        Haptics.prepare()

        DispatchQueue.global(qos: .userInitiated).async {
            Lexicon.shared.loadIfNeeded()
            DispatchQueue.main.async {
                if self.isComposing {
                    self.refreshCandidates()
                } else {
                    self.render()
                }
            }
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        render()
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        render()
    }

    // MARK: - Rendering

    private func render() {
        keyboardView.render(KeyboardState(mode: mode,
                                          shift: shift,
                                          candidates: candidates,
                                          composing: composingText,
                                          listening: speech.isListening,
                                          voiceText: voiceText,
                                          returnLabel: returnKeyLabel(),
                                          symbolPage: symbolPage))
        updateHeightIfNeeded()
    }

    private func preferredHeight(for mode: KeyboardMode) -> CGFloat {
        switch mode {
        case .numbers, .symbols:
            return 324
        default:
            return 278
        }
    }

    private func updateHeightIfNeeded() {
        let wanted = preferredHeight(for: mode)
        guard abs(wanted - appliedHeight) > 0.5 else { return }
        appliedHeight = wanted
        heightConstraint?.constant = wanted
        view.setNeedsLayout()
    }

    private func returnKeyLabel() -> String {
        switch textDocumentProxy.returnKeyType ?? .default {
        case .go: return "前往"
        case .search: return "搜索"
        case .send: return "发送"
        case .next: return "下一项"
        case .done: return "完成"
        case .join: return "加入"
        case .route: return "路线"
        case .emergencyCall: return "紧急"
        case .continue: return "继续"
        default: return "换行"
        }
    }

    // MARK: - Key handling

    private func handle(_ action: KeyAction) {
        switch action {
        case .letter(let letter):
            if mode == .english {
                insertEnglish(letter)
            } else if mode == .chinese26 {
                composingLetters.append(Character(letter))
                refreshCandidates()
            }

        case .chineseKey(let index):
            guard mode == .chinese14 else { return }
            composingKeys.append(index)
            refreshCandidates()

        case .insert(let text):
            commitComposition()
            textDocumentProxy.insertText(text)
            if mode == .symbols {
                mode = returnMode
                symbolPage = 0
            }
            render()

        case .delete:
            if isComposing {
                if !composingKeys.isEmpty {
                    composingKeys.removeLast()
                } else if !composingLetters.isEmpty {
                    composingLetters.removeLast()
                }
                refreshCandidates()
            } else {
                textDocumentProxy.deleteBackward()
            }

        case .space:
            if isComposing {
                commitTopCandidate()
            } else {
                textDocumentProxy.insertText(" ")
            }

        case .ret:
            commitComposition()
            textDocumentProxy.insertText("\n")
            render()

        case .shift:
            shift.toggle()
            render()

        case .language:
            toggleLanguage()

        case .letters:
            commitComposition()
            mode = returnMode
            shift = false
            clearComposition()
            render()

        case .mode(let newMode):
            commitComposition()
            if newMode == .symbols { symbolPage = 0 }
            if (newMode == .numbers || newMode == .symbols) && (mode != .numbers && mode != .symbols) {
                returnMode = mode
            }
            if newMode == .chinese14 || newMode == .chinese26 {
                lastLetterMode = newMode
            }
            mode = newMode
            shift = false
            clearComposition()
            render()

        case .symbolPage(let page):
            symbolPage = page
            mode = .symbols
            render()

        case .mic:
            toggleVoice()

        case .clipboard:
            toggleClipboard()

        case .dismiss:
            advanceToNextInputMode()
        }
    }

    private func insertEnglish(_ letter: String) {
        var text = letter
        if shift {
            text = text.uppercased()
            shift = false
        }
        textDocumentProxy.insertText(text)
        render()
    }

    private func toggleLanguage() {
        commitComposition()
        if mode == .english {
            mode = lastLetterMode
        } else if mode == .numbers || mode == .symbols {
            mode = (returnMode == .english) ? lastLetterMode : .english
            shift = false
        } else {
            lastLetterMode = mode
            mode = .english
            shift = false
        }
        clearComposition()
        render()
    }

    private func toggleLayout() {
        commitComposition()
        switch mode {
        case .chinese14:
            mode = .chinese26
            lastLetterMode = .chinese26
        case .chinese26:
            mode = .chinese14
            lastLetterMode = .chinese14
        case .english:
            mode = lastLetterMode
        case .numbers, .symbols:
            mode = (lastLetterMode == .chinese26) ? .chinese14 : .chinese26
            lastLetterMode = mode
        }
        shift = false
        clearComposition()
        render()
    }

    // MARK: - Composition

    private func refreshCandidates() {
        guard isComposing else {
            candidates = []
            render()
            return
        }

        generation += 1
        let token = generation
        let mode = self.mode
        let keys = composingKeys
        let letters = String(composingLetters)

        render()

        composerQueue.async { [weak self] in
            let composer = PinyinComposer()
            let result: [Candidate]
            if mode == .chinese14 {
                result = composer.candidates(keyIndices: keys)
            } else {
                result = composer.candidates(letters: letters)
            }
            DispatchQueue.main.async {
                guard let self = self, token == self.generation else { return }
                self.candidates = result
                self.render()
            }
        }
    }

    private func selectCandidate(_ index: Int) {
        guard index >= 0, index < candidates.count else { return }
        commit(candidates[index].text)
    }

    private func commitTopCandidate() {
        if let first = candidates.first {
            commit(first.text)
            return
        }
        guard isComposing else { return }
        let composer = PinyinComposer()
        let result: [Candidate]
        if mode == .chinese14 {
            result = composer.candidates(keyIndices: composingKeys)
        } else {
            result = composer.candidates(letters: String(composingLetters))
        }
        if let first = result.first {
            commit(first.text)
        } else {
            clearComposition()
            render()
        }
    }

    private func commit(_ text: String) {
        textDocumentProxy.insertText(text)
        clearComposition()
        render()
    }

    private func commitComposition() {
        guard isComposing else { return }
        if let first = candidates.first {
            textDocumentProxy.insertText(first.text)
        } else {
            let composer = PinyinComposer()
            let result: [Candidate]
            if mode == .chinese14 {
                result = composer.candidates(keyIndices: composingKeys)
            } else {
                result = composer.candidates(letters: String(composingLetters))
            }
            if let first = result.first {
                textDocumentProxy.insertText(first.text)
            }
        }
        clearComposition()
    }

    private func clearComposition() {
        generation += 1
        composingKeys.removeAll()
        composingLetters.removeAll()
        candidates = []
    }

    // MARK: - Clipboard

    private func toggleClipboard() {
        if clipboardPanel != nil {
            hideClipboard()
            return
        }

        let panel = ClipboardPanel(frame: .zero)
        panel.autoresizingMask = [.flexibleWidth, .flexibleTopMargin]
        panel.onInsert = { [weak self] text in
            guard let self = self else { return }
            self.commitComposition()
            self.textDocumentProxy.insertText(text)
            self.hideClipboard()
        }
        panel.onClear = {
            ClipboardStore.shared.clear()
        }
        panel.onClose = { [weak self] in
            self?.hideClipboard()
        }

        let height: CGFloat = 252
        panel.frame = CGRect(x: 0,
                             y: view.bounds.height,
                             width: view.bounds.width,
                             height: height)
        view.addSubview(panel)
        clipboardPanel = panel

        let current = hasFullAccess ? UIPasteboard.general.string : nil
        panel.show(current: current,
                   history: ClipboardStore.shared.history(),
                   fullAccess: hasFullAccess)

        UIView.animate(withDuration: 0.22) {
            panel.frame.origin.y = self.view.bounds.height - height
        }
    }

    private func hideClipboard() {
        guard let panel = clipboardPanel else { return }
        clipboardPanel = nil
        UIView.animate(withDuration: 0.18, animations: {
            panel.frame.origin.y = self.view.bounds.height
        }, completion: { _ in
            panel.removeFromSuperview()
        })
    }

    // MARK: - Voice

    private func toggleVoice() {
        if speech.isListening {
            speech.stop()
            return
        }

        guard SpeechDictation.isAuthorized else {
            showMessage("请先打开「简键」App，允许麦克风和语音识别。")
            return
        }

        commitComposition()
        voiceText = ""
        speech.start(locale: mode == .english ? "en-US" : "zh-CN")
    }

    // MARK: - Alerts

    private func showMessage(_ message: String) {
        guard presentedViewController == nil else { return }
        let alert = UIAlertController(title: "简键", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "好", style: .default, handler: nil))
        present(alert, animated: true, completion: nil)
    }
}
