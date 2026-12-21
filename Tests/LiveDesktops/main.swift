import Cocoa
setvbuf(stdout, nil, _IONBF, 0)

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

// Helper mode: one sample window, like any other application.
if let index = CommandLine.arguments.firstIndex(of: "--sample"), CommandLine.arguments.count > index + 2 {
    let x = Double(CommandLine.arguments[index + 2]) ?? 120
    app.setActivationPolicy(.regular) // a normal application, as smash expects
    let window = NSWindow(contentRect: NSRect(x: x, y: 160, width: 300, height: 140),
                          styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.title = CommandLine.arguments[index + 1]
    window.orderFront(nil)
    app.run()
}

// Test mode: two samples, one desktop each, driven through DesktopManager.
let names = [UUID().uuidString, UUID().uuidString]
let helpers = names.enumerated().map { index, name -> Process in
    let process = Process()
    process.executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
    process.arguments = ["--sample", name, "\(120 + index * 360)"]
    return process
}
let storeURL = FileManager.default.temporaryDirectory.appendingPathComponent("smash-desktops-\(names[0]).json")
let manager = DesktopManager(store: ParkedStore(url: storeURL))

func fail(_ message: String) -> Never {
    print("FAILED: \(message)")
    manager.restoreEverything()
    helpers.forEach { $0.terminate() }
    try? FileManager.default.removeItem(at: storeURL)
    exit(1)
}
func main<T>(_ work: () -> T) -> T { DispatchQueue.main.sync(execute: work) }
func settle() { manager.queue.sync {} }
func frames() -> [String: CGRect] {
    var result = [String: CGRect]()
    for window in discover().windows where names.contains(window.title) { result[window.title] = window.frame }
    return result
}
/// Never let the test manage anyone else's windows.
func ownOnly(_ snapshot: Snapshot) -> Snapshot {
    var own = snapshot
    own.windows = snapshot.windows.filter { names.contains($0.title) }
    return own
}
func refs(_ snapshot: Snapshot) -> [String: WindowRef] {
    var result = [String: WindowRef]()
    for window in snapshot.windows where names.contains(window.title) { result[window.title] = window.ref }
    return result
}

func run() {
    var scan = ownOnly(discover())
    for _ in 0..<40 where refs(scan).count < 2 { Thread.sleep(forTimeInterval: 0.25); scan = ownOnly(discover()) }
    guard scan.windows.count == 2, scan.windows.allSatisfy(\.managed) else { fail("expected exactly the two managed sample windows: \(scan.windows.map(\.title))") }
    let found = refs(scan)
    guard found.count == 2, let a = found[names[0]], let b = found[names[1]] else { fail("samples not detected") }
    let start = frames()
    let screens = screenFrames()

    // Both start on desktop 1. Put B on a new desktop: it is parked, A stays.
    let second: Int = main {
        manager.reconcile(scan, scannedAt: manager.generation)
        let id = manager.desktops.newDesktop(named: "Sample B")
        manager.desktops.add(b, to: id)
        return id
    }
    main { manager.switchTo(second) }; settle()
    main { manager.switchTo(1) }; settle()
    var now = frames()
    guard now[names[0]] == start[names[0]], let parkedB = now[names[1]], isParked(parkedB, screens: screens) else { fail("desktop 1 wrong: \(now)") }
    print("Desktop 1 shows A, B parked")

    // Switch to B's desktop: B returns exactly, A is parked.
    let began = Date()
    main { manager.switchTo(second) }; settle()
    let took = Int(Date().timeIntervalSince(began) * 1000)
    now = frames()
    guard now[names[1]] == start[names[1]], let parkedA = now[names[0]], isParked(parkedA, screens: screens) else { fail("desktop 2 wrong: \(now)") }
    let saved = ParkedStore(url: storeURL).load(); guard saved.map(\.frame) == [start[names[0]]!] else { fail("parked record not saved: \(saved)") }
    print("Desktop 2 shows B, A parked and saved (\(took) ms)")

    // A scan while switched must not pull parked windows back.
    let rescan = ownOnly(discover())
    main { manager.reconcile(rescan, scannedAt: manager.generation) }
    guard main({ manager.desktops.desktop(of: a) }) == 1 else { fail("rescan moved A") }
    print("Rescan kept A on desktop 1")

    // Dragging a parked window back brings it to the current desktop.
    guard Mover.move(a, to: start[names[0]]!.origin) else { fail("manual move refused") }
    let dragged = ownOnly(discover())
    main { manager.reconcile(dragged, scannedAt: manager.generation) }; settle()
    guard main({ manager.desktops.desktop(of: a) }) == second, ParkedStore(url: storeURL).load().isEmpty else { fail("brought-back window not adopted") }
    print("Brought-back window joined the current desktop")

    // Quit: everything back on screen.
    main { manager.move(a, to: 1) }; settle()
    guard let movedA = frames()[names[0]], isParked(movedA, screens: screens) else { fail("move to desktop 1 did not park A") }
    print("Moved A to desktop 1 (parked)")

    // Moving to a desktop that no longer exists leaves the window where it is.
    main { manager.move(b, to: 999) }; settle()
    guard frames()[names[1]] == start[names[1]], main({ manager.desktops.desktop(of: b) }) == second else {
        fail("move to a missing desktop hid B: \(frames())")
    }
    print("Move to a missing desktop ignored")

    // Show All brings back a parked window even when the model lists it as on screen.
    main { manager.desktops.add(a, to: second); manager.showAll() }; settle()
    now = frames()
    guard now[names[0]] == start[names[0]], now[names[1]] == start[names[1]] else { fail("show all: \(now)") }
    print("Show All restored every parked window")

    // A minimized window is never parked, so it must keep its desktop when another is shown.
    func minimize(_ ref: WindowRef, _ on: Bool) -> Bool {
        AXUIElementSetAttributeValue(ref.element, kAXMinimizedAttribute as CFString, on ? kCFBooleanTrue : kCFBooleanFalse)
        for _ in 0..<40 {
            if read(ref.element, kAXMinimizedAttribute) as? Bool == on { Thread.sleep(forTimeInterval: 0.5); return true }
            Thread.sleep(forTimeInterval: 0.1)
        }
        return false
    }
    guard minimize(a, true) else { fail("could not minimize A") }
    let third: Int = main {
        let id = manager.desktops.newDesktop(named: "Sample B again")
        manager.desktops.add(b, to: id)
        return id
    }
    main { manager.switchTo(third) }; settle()
    let minimizedScan = ownOnly(discover())
    main { manager.reconcile(minimizedScan, scannedAt: manager.generation) }
    let kept = main { manager.desktops.desktop(of: a) }
    guard minimize(a, false) else { fail("could not restore A") }
    guard kept == 1 else { fail("minimized A moved to desktop \(kept.map(String.init) ?? "none")") }
    main { manager.switchTo(1) }; settle()
    print("Minimized window kept its desktop")

    // A scan taken before a move must not undo it when it arrives afterwards.
    let staleScan = ownOnly(discover())
    let staleGeneration = main { manager.generation }
    main { manager.move(a, to: third) }; settle()
    main { manager.reconcile(staleScan, scannedAt: staleGeneration) }; settle()
    guard main({ manager.desktops.desktop(of: a) }) == third, let movedAway = frames()[names[0]],
          isParked(movedAway, screens: screens) else { fail("stale scan undid the move of A") }
    print("Stale scan ignored after a move")
    main { manager.switchTo(1) }; settle()
    main { manager.switchTo(second) }; settle()
    main { manager.restoreEverything() }
    now = frames()
    guard now[names[0]] == start[names[0]], now[names[1]] == start[names[1]] else { fail("quit restore: \(now)") }
    guard main({ manager.desktops.desktops.map(\.id) }) == [1] else { fail("desktops not reset") }
    print("Quit restored every window")

    helpers.forEach { $0.terminate(); $0.waitUntilExit() }
    try? FileManager.default.removeItem(at: storeURL)
    print("PASSED")
    exit(0)
}

for helper in helpers { do { try helper.run() } catch { fail("could not start helper: \(error)") } }
let observer = NotificationCenter.default.addObserver(forName: NSApplication.didFinishLaunchingNotification,
    object: app, queue: .main) { _ in DispatchQueue.global().async { run() } }
app.run()
