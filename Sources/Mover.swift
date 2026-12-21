import Cocoa

/// Moves, hides and focuses other applications' windows through the public
/// Accessibility interface.
enum Mover {
    static func frame(_ ref: WindowRef) -> CGRect? { windowFrame(ref.element) }

    @discardableResult
    static func move(_ ref: WindowRef, to point: CGPoint) -> Bool {
        var origin = point
        guard let value = AXValueCreate(.cgPoint, &origin) else { return false }
        return AXUIElementSetAttributeValue(ref.element, kAXPositionAttribute as CFString, value) == .success
    }

    /// Full-screen and minimized windows are left alone.
    static func isManageable(_ ref: WindowRef) -> Bool {
        let fullScreen = read(ref.element, "AXFullScreen") as? Bool ?? false
        let minimized = read(ref.element, kAXMinimizedAttribute) as? Bool ?? false
        return !fullScreen && !minimized
    }

    static func focus(_ ref: WindowRef) {
        AXUIElementSetAttributeValue(ref.element, kAXMainAttribute as CFString, kCFBooleanTrue)
        AXUIElementPerformAction(ref.element, kAXRaiseAction as CFString)
        NSRunningApplication(processIdentifier: ref.pid)?.activate()
    }

    /// The window the user is working in, if smash can see it.
    static func focusedWindow() -> WindowRef? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        let root = AXUIElementCreateApplication(app.processIdentifier)
        guard let value = read(root, kAXFocusedWindowAttribute), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return WindowRef(element: value as! AXUIElement, pid: app.processIdentifier)
    }
}

/// After a crash, puts back every window still sitting in the parking corner,
/// using the saved record when one matches. Returns how many were moved.
@discardableResult
func recoverParked(store: ParkedStore, excluding pid: pid_t = getpid()) -> Int {
    let saved = store.load()
    let screens = screenFrames()
    guard let main = screens.first else { return 0 }
    var restored = 0
    for window in discover(excluding: pid).windows {
        guard let ref = window.ref, let frame = window.frame, isParked(frame, screens: screens) else { continue }
        let record = bestMatch(pid: ref.pid, bundle: window.bundle, size: frame.size, in: saved)
        let fallback = CGPoint(x: main.midX - frame.width / 2, y: max(main.minY + 40, main.midY - frame.height / 2))
        if Mover.move(ref, to: record?.frame.origin ?? fallback) { restored += 1 }
    }
    store.save([])
    return restored
}
