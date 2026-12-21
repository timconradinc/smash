import Cocoa

/// smash's own desktops. Desktop 1 holds whatever was open at launch and is
/// never removed. Other desktops disappear once empty and not being viewed.
struct DesktopSet<Key: Hashable> {
    struct Desktop: Equatable {
        let id: Int
        var name: String
        var windows: [Key]
    }

    private(set) var desktops = [Desktop(id: 1, name: "Desktop 1", windows: [])]
    private(set) var current = 1
    private var nextID = 2

    func desktop(of key: Key) -> Int? {
        desktops.first { $0.windows.contains(key) }?.id
    }

    /// Windows that belong to desktops other than the one being viewed.
    var hidden: [Key] {
        desktops.filter { $0.id != current }.flatMap(\.windows)
    }

    /// Position in the list, used by the Control-Option-number shortcuts.
    func number(of id: Int) -> Int? {
        desktops.firstIndex { $0.id == id }.map { $0 + 1 }
    }

    func id(atNumber number: Int) -> Int? {
        desktops.indices.contains(number - 1) ? desktops[number - 1].id : nil
    }

    mutating func newDesktop(named name: String) -> Int {
        let id = nextID
        nextID += 1
        desktops.append(Desktop(id: id, name: name, windows: []))
        return id
    }

    /// Puts a window on a desktop, taking it off any other one. Returns false,
    /// changing nothing, if the desktop does not exist.
    @discardableResult
    mutating func add(_ key: Key, to id: Int) -> Bool {
        guard let target = desktops.firstIndex(where: { $0.id == id }) else { return false }
        for index in desktops.indices { desktops[index].windows.removeAll { $0 == key } }
        desktops[target].windows.append(key)
        pruneEmpty()
        return true
    }

    /// Forgets a window that has closed.
    mutating func remove(_ key: Key) {
        for index in desktops.indices { desktops[index].windows.removeAll { $0 == key } }
        pruneEmpty()
    }

    /// Returns which windows to hide and which to show, or nil for an unknown desktop.
    mutating func switchTo(_ id: Int) -> (park: [Key], show: [Key])? {
        guard let target = desktops.first(where: { $0.id == id }) else { return nil }
        guard id != current else { return ([], []) }
        let park = desktops.first { $0.id == current }?.windows ?? []
        current = id
        pruneEmpty()
        return (park, target.windows)
    }

    /// Emergency reset: every window goes to desktop 1. Returns the windows to show.
    mutating func showAll() -> [Key] {
        let shown = hidden
        let everything = desktops.flatMap(\.windows)
        desktops = [Desktop(id: 1, name: desktops[0].name, windows: everything)]
        current = 1
        return shown
    }

    private mutating func pruneEmpty() {
        desktops.removeAll { $0.id != 1 && $0.id != current && $0.windows.isEmpty }
    }
}

/// Windows the model knows that a scan shows have closed. A window of an
/// application whose window list could not be read is kept: the application
/// may only be busy, and dropping the window would lose where to put it back.
func closedWindows<Key: Hashable>(known: [Key], seen: Set<Key>, unreadable: Set<pid_t>,
                                  pid: (Key) -> pid_t) -> [Key] {
    known.filter { !seen.contains($0) && !unreadable.contains(pid($0)) }
}

/// Whether a window on a hidden desktop was put back on screen by the user.
/// Minimized and full-screen windows are never parked, so their position says nothing.
func broughtBack(_ frame: CGRect?, minimized: Bool, fullScreen: Bool, screens: [CGRect]) -> Bool {
    guard let frame, !minimized, !fullScreen else { return false }
    return !isParked(frame, screens: screens)
}

/// An Accessibility window reference that can be used as a dictionary key.
struct WindowRef: Hashable {
    let element: AXUIElement
    let pid: pid_t

    static func == (a: WindowRef, b: WindowRef) -> Bool { CFEqual(a.element, b.element) }
    func hash(into hasher: inout Hasher) { hasher.combine(CFHash(element)) }
}

/// Display frames in Accessibility coordinates: origin at the top left of the
/// main display, y growing downward. Safe to call from any thread.
func screenFrames() -> [CGRect] {
    var count: UInt32 = 0
    guard CGGetActiveDisplayList(0, nil, &count) == .success, count > 0 else { return [] }
    var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
    guard CGGetActiveDisplayList(count, &ids, &count) == .success else { return [] }
    let main = CGMainDisplayID()
    return ids.sorted { ($0 == main ? 0 : 1) < ($1 == main ? 0 : 1) }.map { CGDisplayBounds($0) }
}

/// Where hidden windows go: one point inside the bottom-right corner of all screens,
/// so only a one-pixel strip remains visible.
func parkPoint(screens: [CGRect]) -> CGPoint {
    let all = screens.dropFirst().reduce(screens.first ?? .zero) { $0.union($1) }
    return CGPoint(x: all.maxX - 1, y: all.maxY - 1)
}

/// macOS keeps a window's title bar on screen vertically, so a parked window
/// shows as a strip one point wide and as tall as its title bar. Only the
/// horizontal position tells whether it is parked.
func isParked(_ frame: CGRect, screens: [CGRect]) -> Bool {
    frame.minX >= parkPoint(screens: screens).x - 2
}
