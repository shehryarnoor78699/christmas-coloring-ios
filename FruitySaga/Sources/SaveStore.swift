import Foundation

final class SaveStore {
    static let keys: Set<String> = [
        "sugar-rush-odyssey-v2",
        "sugar-rush-audio-v1",
        "fruity_saga_v2_monetization"
    ]
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var snapshot: [String: String] {
        Dictionary(uniqueKeysWithValues: Self.keys.compactMap { key in
            defaults.string(forKey: "fruity." + key).map { (key, $0) }
        })
    }

    @discardableResult
    func save(key: String, value: String?) -> Bool {
        guard Self.keys.contains(key) else { return false }
        if let value {
            guard value.utf8.count <= 2_000_000,
                  (try? JSONSerialization.jsonObject(with: Data(value.utf8))) != nil else {
                return false
            }
            defaults.set(value, forKey: "fruity." + key)
        } else {
            defaults.removeObject(forKey: "fruity." + key)
        }
        return true
    }
}

enum GamePolicy {
    static func bundled(_ url: URL, root: URL) -> Bool {
        guard url.isFileURL, url.host == nil || url.host == "" else { return false }
        let base = root.standardizedFileURL.resolvingSymlinksInPath().path + "/"
        let path = url.standardizedFileURL.resolvingSymlinksInPath().path
        return path.hasPrefix(base) && ["index.html", "privacy.html", "delete-data.html"].contains(url.lastPathComponent)
    }
}
