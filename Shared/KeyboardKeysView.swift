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

    // Layout.layers is [Base, Shift, Numbers, Symbols, ABC, ABC-Shift].
    // lastLetterLayer remembers which letters layer (in whichever language)
    // to return to when the "123"/"ABC" key switches back out of numbers.
    private var layerIndex = 0
    private var lastLetterLayer = 0
    private var isNumbersMode: Bool { layerIndex == 2 || layerIndex == 3 }
    private var isABCMode: Bool { layerIndex == 4 || layerIndex == 5 }
    private let stack = UIStackView()
    private var deleteTimer: Timer?

    // MARK: word completion
    //
    // Tracked locally rather than read back from the text field (which
    // would need textDocumentProxy, something this view deliberately
    // doesn't know about — see the type comment above). That means it can
    // drift from reality if the user moves the cursor by tapping elsewhere
    // in the text or using arrow keys; a simple, self-contained tradeoff
    // for a from-scratch suggestion feature, same as most lightweight
    // keyboard implementations make.
    private var currentWord: String = "" {
        didSet { updateSuggestions() }
    }
    private let suggestionBar = UIStackView()
    private var suggestionButtons: [UIButton] = []
    private var dividers: [UIView] = []

    private var theme: Theme = Theme.current {
        didSet {
            guard theme != oldValue else { return }
            backgroundColor = theme.keyboardBackground
            suggestionButtons.forEach { $0.setTitleColor(theme.keyText, for: .normal) }
            dividers.forEach { $0.backgroundColor = theme.specialKeyBackground }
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

        suggestionBar.axis = .horizontal
        suggestionBar.distribution = .fillEqually
        suggestionBar.translatesAutoresizingMaskIntoConstraints = false
        for i in 0..<3 {
            let b = UIButton(type: .system)
            b.titleLabel?.font = .systemFont(ofSize: 15)
            b.titleLabel?.lineBreakMode = .byTruncatingTail
            b.setTitleColor(theme.keyText, for: .normal)
            b.accessibilityIdentifier = "suggestion-\(i)"
            b.addAction(UIAction { [weak self] _ in self?.tapSuggestion(at: i) }, for: .touchUpInside)
            suggestionButtons.append(b)
            suggestionBar.addArrangedSubview(b)
        }
        addSubview(suggestionBar)

        // Two hairline dividers between the 3 suggestion slots. Plain
        // frame-based views (not Auto Layout), positioned in layoutSubviews
        // below — simpler than fighting the stack view for a fixed-width
        // sliver between its fillEqually-sized slots.
        dividers = (0..<2).map { _ in
            let d = UIView()
            d.backgroundColor = theme.specialKeyBackground
            addSubview(d)
            return d
        }

        stack.axis = .vertical
        stack.distribution = .fillEqually
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            suggestionBar.leadingAnchor.constraint(equalTo: leadingAnchor),
            suggestionBar.trailingAnchor.constraint(equalTo: trailingAnchor),
            suggestionBar.topAnchor.constraint(equalTo: topAnchor),
            suggestionBar.heightAnchor.constraint(equalToConstant: 38),

            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 3),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -3),
            stack.topAnchor.constraint(equalTo: suggestionBar.bottomAnchor, constant: 4),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -4),
            // Sized for Numbers, the tallest layer (4 rows + the control
            // row = 5 arranged subviews, up from the original 4) added for
            // the independent-vowels completeness fix — a bit more generous
            // than Base/Shift (3 rows + control) strictly need, but that
            // just means slightly taller letter keys, not a downside. Plus
            // the 38pt + 4pt suggestion bar above it.
            heightAnchor.constraint(equalToConstant: 282 + 38 + 4),
        ])
        rebuild()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        for (i, divider) in dividers.enumerated() {
            let x = bounds.width * CGFloat(i + 1) / 3
            divider.frame = CGRect(x: x - 0.25, y: 6, width: 0.5, height: 38 - 12)
        }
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
        // Shrink instead of ellipsis-truncate: 2-codepoint compound keys
        // like "ាំ" or "ោះ" can be too wide for their column once rows got
        // wider (12 columns) to fit the completed character set, and a
        // key showing "…" instead of its actual glyph is a real bug, not a
        // cosmetic one — the user can't tell what they're about to type.
        b.titleLabel?.adjustsFontSizeToFitWidth = true
        b.titleLabel?.minimumScaleFactor = 0.5
        b.titleLabel?.lineBreakMode = .byClipping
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
            guard let self else { return }
            // Any letters key (Khmer or ABC) extends the word in progress;
            // Numbers/Symbols keys (digits, punctuation) start a new one,
            // same as a space would. (Suggestions only ever match Khmer
            // words, so typing ABC just means nothing matches — harmless.)
            if self.isNumbersMode {
                self.currentWord = ""
            } else {
                self.currentWord += s
            }
            self.onInsert?(s)
        }, for: .touchUpInside)
        return b
    }

    // MARK: word completion

    private func updateSuggestions() {
        let matches: [String]
        if currentWord.isEmpty {
            matches = []
        } else {
            matches = WordList.words.filter { $0.hasPrefix(currentWord) }
        }
        for (i, button) in suggestionButtons.enumerated() {
            let word = i < matches.count ? matches[i] : nil
            button.setTitle(word, for: .normal)
            button.isEnabled = word != nil
        }
    }

    private func tapSuggestion(at index: Int) {
        guard let word = suggestionButtons[index].title(for: .normal), !word.isEmpty else { return }
        for _ in currentWord {
            onDelete?()
        }
        onInsert?(word + " ")
        currentWord = ""
    }

    private func makeRow(_ keys: [UIView]) -> UIStackView {
        let r = UIStackView(arrangedSubviews: keys)
        r.axis = .horizontal
        r.distribution = .fillEqually
        r.spacing = 5
        return r
    }

    private func bottomRow() -> UIView {
        let isNumbers = isNumbersMode

        // "123" ↔ "ABC": switches between letters and numbers mode,
        // remembering which letters page (Khmer or ABC, Base or Shift) to
        // come back to. The "ABC" label here is Apple's own generic
        // "back to letters" convention — not specifically about the ABC
        // *language* layer below, which is a separate thing reached via
        // the globe key.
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

        // In letters mode (Khmer or ABC) this is Shift, toggling that
        // language's own Base/Shift pair; in numbers mode it becomes
        // "#+=" / "123" (toggles Numbers/Symbols) — same position and role
        // as the equivalent key on Apple's own keyboard.
        let toggle: UIButton
        if isNumbers {
            toggle = makeButton(layerIndex == 2 ? "#+=" : "123", dark: true)
            toggle.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
            toggle.accessibilityLabel = layerIndex == 2 ? "More symbols" : "Numbers"
        } else {
            toggle = makeIconButton(
                systemName: (layerIndex == 0 || layerIndex == 4) ? "shift" : "shift.fill",
                label: "Shift",
                identifier: "key-shift"
            )
        }
        toggle.accessibilityIdentifier = "key-shift"
        toggle.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            if self.isNumbersMode {
                self.layerIndex = self.layerIndex == 2 ? 3 : 2
            } else if self.isABCMode {
                self.layerIndex = self.layerIndex == 4 ? 5 : 4
                self.lastLetterLayer = self.layerIndex
            } else {
                self.layerIndex = self.layerIndex == 0 ? 1 : 0
                self.lastLetterLayer = self.layerIndex
            }
            self.rebuild()
        }, for: .touchUpInside)

        let globe = makeIconButton(systemName: "globe", label: "Next Keyboard", identifier: "key-globe")
        // .allTouchEvents still feeds the real touch event to
        // handleInputModeList (via onGlobeTouch) so switching to another
        // *installed* keyboard, or long-pressing for the system's keyboard
        // picker, keeps working exactly as Apple intends — that API needs
        // the live UIEvent, which only a UIControl target-action can give
        // it, not a plain gesture recognizer. .touchUpInside additionally
        // toggles this keyboard's own Khmer/ABC language, so a single tap
        // does something useful even with only this one keyboard installed.
        globe.addTarget(self, action: #selector(globeTouched(_:event:)), for: .allTouchEvents)
        globe.addAction(UIAction { [weak self] _ in self?.globeTapped() }, for: .touchUpInside)

        let space = makeButton("space")
        space.accessibilityIdentifier = "key-space"
        space.addAction(UIAction { [weak self] _ in
            self?.onInsert?(" ")
            self?.currentWord = ""
        }, for: .touchUpInside)

        let del = makeIconButton(systemName: "delete.left", label: "Delete", identifier: "key-delete")
        del.addTarget(self, action: #selector(deleteDown), for: .touchDown)
        del.addTarget(self, action: #selector(deleteUp),
                      for: [.touchUpInside, .touchUpOutside, .touchCancel])

        let ret = makeIconButton(systemName: "arrow.turn.down.left", label: "Return", identifier: "key-return")
        ret.addAction(UIAction { [weak self] _ in
            self?.onReturn?()
            self?.currentWord = ""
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

    /// Switches this keyboard's own language between Khmer and ABC
    /// (English), always landing on that language's Base (unshifted) layer.
    /// Independent of the "123" numbers toggle: tapping 123 from ABC comes
    /// back to ABC, same as it returns to Khmer from Khmer.
    private func globeTapped() {
        layerIndex = isABCMode ? 0 : 4
        lastLetterLayer = layerIndex
        currentWord = ""
        rebuild()
    }

    // MARK: delete with key repeat

    private func performDelete() {
        onDelete?()
        if !currentWord.isEmpty {
            currentWord.removeLast()
        }
    }

    @objc private func deleteDown() {
        performDelete()
        deleteTimer?.invalidate()
        deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self] _ in
            self?.deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.07, repeats: true) { _ in
                self?.performDelete()
            }
        }
    }

    @objc private func deleteUp() {
        deleteTimer?.invalidate()
        deleteTimer = nil
    }
}
