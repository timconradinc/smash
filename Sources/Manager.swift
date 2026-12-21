import Cocoa

/// Keeps smash's desktops in step with the real windows. The desktop model is
/// changed on the main thread; every Accessibility call runs on one serial queue
/// so scans and moves never overlap.
final class DesktopManager {
    var desktops = DesktopSet<WindowRef>()
    let queue = DispatchQueue(label: "smash.windows", qos: .userInitiated)
    private let store: ParkedStore
    private var records = [WindowRef: ParkedWindow]()   // queue only
    private var lastFocus = [Int: WindowRef]()          // queue only
    private var info = [WindowRef: WindowInfo]()
    private(set) var generation = 0
    private var followPausedUntil = Date.distantPast

    init(store: ParkedStore = .standard) { self.store = store }

    /// Brings the model up to date with a finished scan. Main thread.
    func reconcile(_ snapshot: Snapshot, scannedAt scanGeneration: Int) {
        let screens = screenFrames()
        var seen = Set<WindowRef>()
        for window in snapshot.windows {
            guard let ref = window.ref else { continue }
            // A known window stays known while it is listed, even if it stops looking
            // like a standard window: macOS reports minimized windows as dialogs.
            seen.insert(ref)
            guard let desktop = desktops.desktop(of: ref) else {
                if window.managed {
                    info[ref] = window
                    desktops.add(ref, to: desktops.current)
                }
                continue
            }
            info[ref] = window
            // A hidden window that is no longer parked was brought back by the user:
            // it joins the desktop being viewed. Skip scans older than the last switch.
            if desktop != desktops.current, scanGeneration == generation,
               broughtBack(window.frame, minimized: window.minimized, fullScreen: window.fullScreen, screens: screens) {
                desktops.add(ref, to: desktops.current)
                queue.async { self.forget(ref) }
            }
        }
        let known = desktops.desktops.flatMap(\.windows)
        for ref in closedWindows(known: known, seen: seen, unreadable: snapshot.unreadable, pid: \.pid) {
            desktops.remove(ref)
            info[ref] = nil
            queue.async { self.forget(ref) }
        }
    }

    /// Shows a desktop, hiding the windows of the one being left. Main thread.
    func switchTo(_ id: Int, focusing wanted: WindowRef? = nil) {
        let previous = desktops.current
        guard let plan = desktops.switchTo(id), previous != id else { return }
        generation += 1
        followPausedUntil = Date().addingTimeInterval(1)
        let details = info
        queue.async {
            if let focused = Mover.focusedWindow(), plan.park.contains(focused) { self.lastFocus[previous] = focused }
            for ref in plan.park { self.park(ref, details[ref]) }
            for ref in plan.show { self.unpark(ref) }
            let target = wanted ?? self.lastFocus[id].flatMap { plan.show.contains($0) ? $0 : nil } ?? plan.show.first
            if let target { Mover.focus(target) }
        }
    }

    /// Sends the window in front to another desktop, or to a new one named after its application.
    func moveFrontWindow(to id: Int?) {
        queue.async {
            guard let ref = Mover.focusedWindow() else { return }
            let app = NSRunningApplication(processIdentifier: ref.pid)?.localizedName ?? "Desktop"
            DispatchQueue.main.async { self.move(ref, to: id, naming: app) }
        }
    }

    /// Moves a managed window to a desktop, or to a new one with the given name,
    /// which is then shown. Windows smash does not manage, and desktops that have
    /// since been removed, are ignored. Main thread.
    func move(_ ref: WindowRef, to id: Int?, naming name: String = "Desktop") {
        guard desktops.desktop(of: ref) != nil else { return }
        let target = id ?? desktops.newDesktop(named: name)
        guard desktops.add(ref, to: target) else { return }
        generation += 1 // scans taken before the move must not undo it
        if id == nil {
            switchTo(target, focusing: ref)
        } else if target != desktops.current {
            let details = info[ref]
            queue.async { self.park(ref, details) }
        } else {
            queue.async { self.unpark(ref) }
        }
    }

    /// When the user switches to an application whose window is on another
    /// desktop, show that desktop. Main thread.
    func follow(_ app: NSRunningApplication) {
        guard Date() > followPausedUntil, app.processIdentifier != getpid() else { return }
        queue.async {
            guard let ref = Mover.focusedWindow(), ref.pid == app.processIdentifier else { return }
            DispatchQueue.main.async {
                if let id = self.desktops.desktop(of: ref), id != self.desktops.current { self.switchTo(id, focusing: ref) }
            }
        }
    }

    /// Emergency reset: every window back on screen, all on desktop 1. Main thread.
    /// Every saved window is put back, not only those the model lists as hidden,
    /// so a window parked by mistake is recovered too.
    func showAll() {
        _ = desktops.showAll()
        generation += 1
        queue.async { for ref in Array(self.records.keys) { self.unpark(ref) } }
    }

    /// Puts every parked window back before smash exits. Blocks until done.
    func restoreEverything() {
        _ = desktops.showAll()
        queue.sync {
            for ref in Array(records.keys) { unpark(ref) }
            store.save([])
        }
    }

    /// Recovery after a crash: unpark anything left in the corner. Queue only.
    func recover() { recoverParked(store: store) }

    // MARK: Queue-only helpers

    private func park(_ ref: WindowRef, _ window: WindowInfo?) {
        guard Mover.isManageable(ref), let frame = Mover.frame(ref) else { return }
        if records[ref] == nil, !isParked(frame, screens: screenFrames()) {
            records[ref] = ParkedWindow(pid: ref.pid, bundle: window?.bundle ?? "", frame: frame)
            store.save(Array(records.values))
        }
        Mover.move(ref, to: parkPoint(screens: screenFrames()))
    }

    private func unpark(_ ref: WindowRef) {
        guard let record = records[ref] else { return }
        Mover.move(ref, to: record.frame.origin)
        forget(ref)
    }

    private func forget(_ ref: WindowRef) {
        guard records.removeValue(forKey: ref) != nil else { return }
        store.save(Array(records.values))
    }
}
