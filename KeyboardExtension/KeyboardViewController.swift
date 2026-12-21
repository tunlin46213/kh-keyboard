import UIKit

final class KeyboardViewController: UIInputViewController {
    private var layerIndex = 0
    private let stack = UIStackView()
    private var deleteTimer: Timer?

    override func viewDidLoad() {
        super.viewDidLoad()
        stack.axis = .vertical
        stack.distribution = .fillEqually
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 3),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -3),
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 8),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -4),
            view.heightAnchor.constraint(equalToConstant: 226),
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
            self?.textDocumentProxy.insertText(s)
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
        globe.addTarget(self, action: #selector(handleInputModeList(from:with:)),
                        for: .allTouchEvents)

        let space = makeButton("space")
        space.addAction(UIAction { [weak self] _ in
            self?.textDocumentProxy.insertText(" ")
        }, for: .touchUpInside)

        let del = makeButton("⌫", dark: true)
        del.addTarget(self, action: #selector(deleteDown), for: .touchDown)
        del.addTarget(self, action: #selector(deleteUp),
                      for: [.touchUpInside, .touchUpOutside, .touchCancel])

        let ret = makeButton("⏎", dark: true)
        ret.addAction(UIAction { [weak self] _ in
            self?.textDocumentProxy.insertText("\n")
        }, for: .touchUpInside)

        let row = makeRow([shift, globe, space, del, ret])
        // space gets more room
        space.widthAnchor.constraint(equalTo: shift.widthAnchor, multiplier: 3).isActive = true
        row.distribution = .fill
        for v in [globe, del, ret] {
            v.widthAnchor.constraint(equalTo: shift.widthAnchor).isActive = true
        }
        return row
    }

    // MARK: delete with key repeat

    @objc private func deleteDown() {
        textDocumentProxy.deleteBackward()
        deleteTimer?.invalidate()
        deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self] _ in
            self?.deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.07, repeats: true) { _ in
                self?.textDocumentProxy.deleteBackward()
            }
        }
    }

    @objc private func deleteUp() {
        deleteTimer?.invalidate()
        deleteTimer = nil
    }
}
