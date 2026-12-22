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

    private var layerIndex = 0
    private let stack = UIStackView()
    private var deleteTimer: Timer?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUp()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setUp()
    }

    private func setUp() {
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
            heightAnchor.constraint(equalToConstant: 226),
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

    private func makeButton(_ title: String, dark: Bool = false) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 22)
        b.setTitleColor(.label, for: .normal)
        b.backgroundColor = dark ? .systemGray3 : .systemBackground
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
        let shift = makeButton(layerIndex == 0 ? "⇧" : "⇩", dark: true)
        shift.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.layerIndex = (self.layerIndex + 1) % Layout.layers.count
            self.rebuild()
        }, for: .touchUpInside)

        let globe = makeButton("🌐", dark: true)
        globe.addTarget(self, action: #selector(globeTouched(_:event:)), for: .allTouchEvents)

        let space = makeButton("space")
        space.addAction(UIAction { [weak self] _ in
            self?.onInsert?(" ")
        }, for: .touchUpInside)

        let del = makeButton("⌫", dark: true)
        del.addTarget(self, action: #selector(deleteDown), for: .touchDown)
        del.addTarget(self, action: #selector(deleteUp),
                      for: [.touchUpInside, .touchUpOutside, .touchCancel])

        let ret = makeButton("⏎", dark: true)
        ret.addAction(UIAction { [weak self] _ in
            self?.onReturn?()
        }, for: .touchUpInside)

        let row = makeRow([shift, globe, space, del, ret])
        space.widthAnchor.constraint(equalTo: shift.widthAnchor, multiplier: 3).isActive = true
        row.distribution = .fill
        for v in [globe, del, ret] {
            v.widthAnchor.constraint(equalTo: shift.widthAnchor).isActive = true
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
