import UIKit

final class KeyboardViewController: UIInputViewController {
    private lazy var keysView: KeyboardKeysView = {
        let v = KeyboardKeysView()
        v.onInsert = { [weak self] s in self?.textDocumentProxy.insertText(s) }
        v.onDelete = { [weak self] in self?.textDocumentProxy.deleteBackward() }
        v.onReturn = { [weak self] in self?.textDocumentProxy.insertText("\n") }
        v.onGlobeTouch = { [weak self] sender, event in
            self?.handleInputModeList(from: sender, with: event)
        }
        return v
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        keysView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(keysView)
        NSLayoutConstraint.activate([
            keysView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            keysView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            keysView.topAnchor.constraint(equalTo: view.topAnchor),
            keysView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }
}
