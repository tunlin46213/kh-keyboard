import UIKit

/// The actual key-rendering UI, shared by the keyboard extension (where it is
/// the real system keyboard) and the host app (where it is used for an
/// in-app, no-setup-required preview). It knows nothing about
/// UIInputViewController or textDocumentProxy — callers wire up callbacks.
final class KeyboardKeysView: UIView {
    var onInsert: ((String) -> Void)?
    var onDelete: (() -> Void)?
    var onReturn: (() -> Void)?
    var onGlobeTouch: ((UIControl, UIEvent) -> Void)?

    // Layout.layers is [Base, Shift, Numbers, Symbols]. layerIndex >= 2 means
    // we're in "numbers mode"; lastLetterLayer remembers which of Base/Shift
    // to return to when the "123"/"ABC" key switches back out of it.
    private var layerIndex = 0
    private var lastLetterLayer = 0
    private let stack = UIStackView()
    private var deleteTimer: Timer?

    private var theme: Theme = Theme.current {
        didSet {
            guard theme != oldValue else { return }
            backgroundColor = theme.keyboardBackground
            rebuild()
        }
    }

    /// Called by a host that wants to change the theme live (the app's
    /// preview, on every theme-picker tap). The extension itself just reads
    /// `Theme.current` once at init — see the `theme` property above —
    /// since there's no live channel back from the app while it's running.
    func setTheme(_ newTheme: Theme) {
        theme = newTheme
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUp()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    private func setUp() {
        backgroundColor = theme.keyboardBackground
        stack.axis = .vertical
        stack.distribution = .fillEqually
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 3),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -3),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -4),
            // Sized for Numbers, the tallest layer (4 rows + the control
            // row = 5 arranged subviews, up from the original 4) added for
            // the independent-vowels completeness fix — a bit more generous
            // than Base/Shift (3 rows + control) strictly need, but that
            // just means slightly taller letter keys, not a downside.
            heightAnchor.constraint(equalToConstant: 282),
        ])
        rebuild()
    }

    private func rebuild() {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for row in Layout.layers[layerIndex].rows {
            stack.addArrangedSubview(makeRow(row.map { charKey($0) }))
        }
        stack.addArrangedSubview(bottomRow())
    }

    // MARK: key factories

    /// A letter/character key: shows its own glyph as text. Khmer text always
    /// renders fine through the system font, so plain text is the right
    /// choice here.
    private func makeButton(_ title: String, dark: Bool = false) -> UIButton {
        let b = baseButton(dark: dark)
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 22)
        b.setTitleColor(theme.keyText, for: .normal)
        return b
    }

    /// A special/control key (shift, globe, delete, return): uses an SF
    /// Symbol instead of a plain-text glyph like "⌫" or "⏎". Those Unicode
    /// symbols aren't guaranteed to have a glyph in every font/platform, so a
    /// vector system icon — the same approach Apple's own keyboard uses — is
    /// what actually renders reliably. `identifier` is a stable UI-test hook
    /// that doesn't change when the visible icon does (e.g. shift toggling
    /// between its two states); `label` is what VoiceOver reads aloud.
    private func makeIconButton(systemName: String, label: String, identifier: String, dark: Bool = true) -> UIButton {
        let b = baseButton(dark: dark)
        let config = UIImage.SymbolConfiguration(pointSize: 17, weight: .regular)
        b.setImage(UIImage(systemName: systemName, withConfiguration: config), for: .normal)
        b.tintColor = theme.keyText
        b.accessibilityLabel = label
        b.accessibilityIdentifier = identifier
        return b
    }

    private func baseButton(dark: Bool) -> UIButton {
        let b = UIButton(type: .system)
        b.backgroundColor = dark ? theme.specialKeyBackground : theme.keyBackground
        b.layer.cornerRadius = 5
        b.layer.shadowColor = UIColor.black.cgColor
        b.layer.shadowOpacity = 0.25
        b.layer.shadowOffset = CGSize(width: 0, height: 1)
        b.layer.shadowRadius = 0
        return b
    }

    private func charKey(_ s: String) -> UIButton {
        let b = makeButton(s)
        b.addAction(UIAction { [weak self] _ in
            self?.onInsert?(s)
        }, for: .touchUpInside)
        return b
    }

    private func makeRow(_ keys: [UIView]) -> UIStackView {
        let r = UIStackView(arrangedSubviews: keys)
        r.axis = .horizontal
        r.distribution = .fillEqually
        r.spacing = 5
        return r
    }

    private func bottomRow() -> UIView {
        let isNumbers = layerIndex >= 2

        // "123" ↔ "ABC": switches between letters and numbers mode,
        // remembering which letters page (Base/Shift) to come back to.
        let mode = makeButton(isNumbers ? "ABC" : "123", dark: true)
        mode.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        mode.accessibilityIdentifier = "key-mode"
        mode.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            if isNumbers {
                self.layerIndex = self.lastLetterLayer
            } else {
                self.lastLetterLayer = self.layerIndex
                self.layerIndex = 2
            }
            self.rebuild()
        }, for: .touchUpInside)

        // In letters mode this is Shift (toggles Base/Shift); in numbers
        // mode it becomes "#+=" / "123" (toggles Numbers/Symbols) — same
        // position and role as the equivalent key on Apple's own keyboard.
        let toggle: UIButton
        if isNumbers {
            toggle = makeButton(layerIndex == 2 ? "#+=" : "123", dark: true)
            toggle.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
            toggle.accessibilityLabel = layerIndex == 2 ? "More symbols" : "Numbers"
        } else {
            toggle = makeIconButton(
                systemName: layerIndex == 0 ? "shift" : "shift.fill",
                label: "Shift",
                identifier: "key-shift"
            )
        }
        toggle.accessibilityIdentifier = "key-shift"
        toggle.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            if self.layerIndex >= 2 {
                self.layerIndex = self.layerIndex == 2 ? 3 : 2
            } else {
                self.layerIndex = self.layerIndex == 0 ? 1 : 0
                self.lastLetterLayer = self.layerIndex
            }
            self.rebuild()
        }, for: .touchUpInside)

        let globe = makeIconButton(systemName: "globe", label: "Next Keyboard", identifier: "key-globe")
        globe.addTarget(self, action: #selector(globeTouched(_:event:)), for: .allTouchEvents)

        let space = makeButton("space")
        space.accessibilityIdentifier = "key-space"
        space.addAction(UIAction { [weak self] _ in
            self?.onInsert?(" ")
        }, for: .touchUpInside)

        let del = makeIconButton(systemName: "delete.left", label: "Delete", identifier: "key-delete")
        del.addTarget(self, action: #selector(deleteDown), for: .touchDown)
        del.addTarget(self, action: #selector(deleteUp),
                      for: [.touchUpInside, .touchUpOutside, .touchCancel])

        let ret = makeIconButton(systemName: "arrow.turn.down.left", label: "Return", identifier: "key-return")
        ret.addAction(UIAction { [weak self] _ in
            self?.onReturn?()
        }, for: .touchUpInside)

        let row = makeRow([mode, toggle, globe, space, del, ret])
        space.widthAnchor.constraint(equalTo: mode.widthAnchor, multiplier: 3).isActive = true
        row.distribution = .fill
        for v in [toggle, globe, del, ret] {
            v.widthAnchor.constraint(equalTo: mode.widthAnchor).isActive = true
        }
        return row
    }

    @objc private func globeTouched(_ sender: UIControl, event: UIEvent) {
        onGlobeTouch?(sender, event)
    }

    // MARK: delete with key repeat

    @objc private func deleteDown() {
        onDelete?()
        deleteTimer?.invalidate()
        deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self] _ in
            self?.deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.07, repeats: true) { _ in
                self?.onDelete?()
            }
        }
    }

    @objc private func deleteUp() {
        deleteTimer?.invalidate()
        deleteTimer = nil
    }
}
