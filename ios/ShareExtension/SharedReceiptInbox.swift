import Foundation

struct SharedReceiptInbox {
    private struct Receipt: Codable {
        let storedName: String
        let mimeType: String
        let fileName: String
        let extraFileCount: Int
    }

    private static let group = "group.br.com.skillo.deduzai"
    private let files = FileManager.default
    private let directory: URL

    init(directory: URL) {
        self.directory = directory
    }

    init() throws {
        guard let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: Self.group
        ) else {
            throw CocoaError(.fileNoSuchFile)
        }
        self.init(directory: container.appendingPathComponent("shared_intake", isDirectory: true))
    }

    func stage(_ source: URL, mimeType: String, fileName: String, extraFileCount: Int) throws {
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        let id = UUID().uuidString
        let ext = source.pathExtension
        let storedName = "\(id).attachment\(ext.isEmpty ? "" : ".\(ext)")"
        let attachment = directory.appendingPathComponent(storedName)
        let manifest = directory.appendingPathComponent("\(id).json")
        do {
            try files.copyItem(at: source, to: attachment)
            let receipt = Receipt(
                storedName: storedName,
                mimeType: mimeType,
                fileName: fileName,
                extraFileCount: extraFileCount
            )
            try JSONEncoder().encode(receipt).write(to: manifest, options: .atomic)
        } catch {
            try? files.removeItem(at: attachment)
            throw error
        }
    }

    func takeNext() -> [String: Any]? {
        let properties: Set<URLResourceKey> = [.creationDateKey]
        guard let entries = try? files.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: Array(properties), options: .skipsHiddenFiles
        ) else { return nil }

        let manifests = entries
            .filter { $0.pathExtension == "json" && UUID(uuidString: $0.deletingPathExtension().lastPathComponent) != nil }
            .sorted { left, right in
                let first = try? left.resourceValues(forKeys: properties).creationDate
                let second = try? right.resourceValues(forKeys: properties).creationDate
                return (first ?? .distantPast) < (second ?? .distantPast)
            }
        for manifest in manifests {
            let claimed = manifest.appendingPathExtension("claimed")
            do {
                try files.moveItem(at: manifest, to: claimed)
            } catch {
                continue
            }
            defer { try? files.removeItem(at: claimed) }
            guard let data = try? Data(contentsOf: claimed),
                  let receipt = try? JSONDecoder().decode(Receipt.self, from: data),
                  receipt.storedName == URL(fileURLWithPath: receipt.storedName).lastPathComponent
            else { return ["error": "unreadable"] }

            return [
                "path": directory.appendingPathComponent(receipt.storedName).path,
                "mimeType": receipt.mimeType,
                "fileName": receipt.fileName,
                "extraFileCount": receipt.extraFileCount,
            ]
        }
        return nil
    }
}
