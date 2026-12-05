import UIKit
import UniformTypeIdentifiers

final class ShareViewController: UIViewController {
    private var started = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(indicator)
        NSLayoutConstraint.activate([
            indicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            indicator.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
        indicator.startAnimating()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !started else { return }
        started = true

        let items = extensionContext?.inputItems.compactMap { $0 as? NSExtensionItem } ?? []
        let attachments = items.flatMap { $0.attachments ?? [] }
        for provider in attachments {
            guard let type = provider.registeredTypeIdentifiers
                .compactMap({ UTType($0) })
                .first(where: { $0.conforms(to: .pdf) || $0.conforms(to: .image) })
            else { continue }

            provider.loadFileRepresentation(forTypeIdentifier: type.identifier) { [weak self] url, _ in
                let staged: Bool
                if let url {
                    let detectedType = UTType(filenameExtension: url.pathExtension) ?? type
                    let mimeType = type.conforms(to: .pdf)
                        ? "application/pdf"
                        : (detectedType.preferredMIMEType ?? "image/*")
                    let name = provider.suggestedName ?? url.lastPathComponent
                    do {
                        try SharedReceiptInbox().stage(
                            url, mimeType: mimeType, fileName: name, extraFileCount: attachments.count - 1
                        )
                        staged = true
                    } catch {
                        staged = false
                    }
                } else {
                    staged = false
                }
                DispatchQueue.main.async {
                    self?.finish(
                        title: staged ? "Comprovante recebido" : "Não foi possível copiar o comprovante",
                        message: staged ? "Abra o DeduzAí para continuar a importação." : nil
                    )
                }
            }
            return
        }
        finish(title: "Formato não suportado", message: "Compartilhe uma imagem ou PDF.")
    }

    private func finish(title: String, message: String?) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Concluir", style: .default) { [weak self] _ in
            self?.extensionContext?.completeRequest(returningItems: nil)
        })
        present(alert, animated: true)
    }
}
