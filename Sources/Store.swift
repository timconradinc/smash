import Foundation

/// A hidden window's real place, saved before it is parked so it can be put
/// back after a crash. Window titles are deliberately not saved.
struct ParkedWindow: Codable, Equatable {
    let pid: Int32
    let bundle: String
    let frame: CGRect
}

struct ParkedStore {
    let url: URL

    static var standard: ParkedStore {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("smash", isDirectory: true)
        return ParkedStore(url: folder.appendingPathComponent("parked.json"))
    }

    func load() -> [ParkedWindow] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([ParkedWindow].self, from: data)) ?? []
    }

    func save(_ windows: [ParkedWindow]) {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(windows) { try? data.write(to: url, options: .atomic) }
    }
}

/// Finds the saved record for a parked window found after a restart: the same
/// process and size first, then the same application and size.
func bestMatch(pid: Int32, bundle: String, size: CGSize, in saved: [ParkedWindow]) -> ParkedWindow? {
    saved.first { $0.pid == pid && $0.frame.size == size }
        ?? saved.first { !bundle.isEmpty && $0.bundle == bundle && $0.frame.size == size }
}
