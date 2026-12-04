import UIKit

final class ClipboardStore {
    static let shared = ClipboardStore()
    private let key = "simplekey.clipboard.history.v1"
    private let limit = 20

    func history() -> [String] {
        UserDefaults.standard.stringArray(forKey: key) ?? []
    }

    func add(_ text: String) {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        var items = history()
        items.removeAll { $0 == value }
        items.insert(value, at: 0)
        if items.count > limit {
            items.removeLast(items.count - limit)
        }
        UserDefaults.standard.set(items, forKey: key)
    }

    func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}

final class ClipboardPanel: UIView, UITableViewDataSource, UITableViewDelegate {
    private let titleLabel = UILabel()
    private let closeButton = UIButton(type: .system)
    private let clearButton = UIButton(type: .system)
    private let pasteButton = UIButton(type: .system)
    private let hintLabel = UILabel()
    private let tableView = UITableView(frame: .zero, style: .plain)

    private var current: String?
    private var items: [String] = []
    private var fullAccess = true

    var onInsert: ((String) -> Void)?
    var onClear: (() -> Void)?
    var onClose: (() -> Void)?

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
        layer.cornerRadius = 14
        layer.cornerCurve = .continuous
        layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.12
        layer.shadowRadius = 12
        layer.shadowOffset = CGSize(width: 0, height: -3)

        titleLabel.text = "剪贴板"
        titleLabel.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        titleLabel.textColor = Theme.keyText
        addSubview(titleLabel)

        closeButton.setTitle("完成", for: .normal)
        closeButton.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        closeButton.setTitleColor(Theme.accent, for: .normal)
        closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        addSubview(closeButton)

        clearButton.setTitle("清空历史", for: .normal)
        clearButton.titleLabel?.font = UIFont.systemFont(ofSize: 13, weight: .regular)
        clearButton.setTitleColor(Theme.secondaryText, for: .normal)
        clearButton.addTarget(self, action: #selector(clearTapped), for: .touchUpInside)
        addSubview(clearButton)

        pasteButton.contentHorizontalAlignment = .left
        pasteButton.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .regular)
        pasteButton.titleLabel?.lineBreakMode = .byTruncatingTail
        pasteButton.setTitleColor(Theme.keyText, for: .normal)
        pasteButton.backgroundColor = Theme.keyBackground
        pasteButton.layer.cornerRadius = 9
        pasteButton.layer.cornerCurve = .continuous
        pasteButton.contentEdgeInsets = UIEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        pasteButton.addTarget(self, action: #selector(pasteTapped), for: .touchUpInside)
        addSubview(pasteButton)

        hintLabel.font = UIFont.systemFont(ofSize: 13, weight: .regular)
        hintLabel.textColor = Theme.secondaryText
        hintLabel.numberOfLines = 2
        hintLabel.textAlignment = .center
        hintLabel.text = "需要「允许完全访问」才能读取剪贴板。\n设置 → 通用 → 键盘 → 简键 → 允许完全访问"
        hintLabel.isHidden = true
        addSubview(hintLabel)

        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = .clear
        tableView.separatorInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        tableView.rowHeight = 42
        tableView.tableFooterView = UIView()
        addSubview(tableView)
    }

    func show(current: String?, history: [String], fullAccess: Bool) {
        self.current = current
        self.items = history
        self.fullAccess = fullAccess
        if let current = current, !current.isEmpty {
            let preview = current.replacingOccurrences(of: "\n", with: " ")
            pasteButton.setTitle("粘贴剪贴板：\(preview)", for: .normal)
            pasteButton.isEnabled = true
            pasteButton.alpha = 1
        } else {
            pasteButton.setTitle(fullAccess ? "剪贴板为空" : "无法读取剪贴板", for: .normal)
            pasteButton.isEnabled = false
            pasteButton.alpha = 0.55
        }
        hintLabel.isHidden = fullAccess
        tableView.isHidden = !fullAccess
        tableView.reloadData()
        setNeedsLayout()
    }

    private func refresh() {
        show(current: current, history: ClipboardStore.shared.history(), fullAccess: fullAccess)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = bounds.width
        titleLabel.frame = CGRect(x: 16, y: 12, width: 100, height: 24)
        closeButton.frame = CGRect(x: width - 58, y: 10, width: 48, height: 28)
        clearButton.frame = CGRect(x: width - 140, y: 12, width: 74, height: 24)
        pasteButton.frame = CGRect(x: 12, y: 44, width: width - 24, height: 38)

        let listTop: CGFloat = 92
        if fullAccess {
            tableView.frame = CGRect(x: 0, y: listTop, width: width, height: max(0, bounds.height - listTop - 8))
            hintLabel.frame = .zero
        } else {
            tableView.frame = .zero
            hintLabel.frame = CGRect(x: 24, y: listTop, width: width - 48, height: 70)
        }
    }

    @objc private func closeTapped() {
        onClose?()
    }

    @objc private func clearTapped() {
        ClipboardStore.shared.clear()
        items = []
        onClear?()
        refresh()
    }

    @objc private func pasteTapped() {
        guard let text = current, !text.isEmpty else { return }
        ClipboardStore.shared.add(text)
        onInsert?(text)
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        items.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        cell.backgroundColor = .clear
        cell.textLabel?.font = UIFont.systemFont(ofSize: 15, weight: .regular)
        cell.textLabel?.textColor = Theme.keyText
        cell.textLabel?.lineBreakMode = .byTruncatingTail
        cell.textLabel?.text = items[indexPath.row].replacingOccurrences(of: "\n", with: " ")
        cell.selectionStyle = .none
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: false)
        let text = items[indexPath.row]
        ClipboardStore.shared.add(text)
        onInsert?(text)
    }
}
