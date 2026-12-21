import Cocoa
setvbuf(stdout, nil, _IONBF, 0)

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

// Helper mode: show one sample window, like any other application would.
if let index = CommandLine.arguments.firstIndex(of: "--sample"), CommandLine.arguments.count > index + 1 {
    let window = NSWindow(contentRect: NSRect(x: 120, y: 120, width: 320, height: 150),
                          styleMask: [.titled, .closable], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.title = CommandLine.arguments[index + 1]
    window.orderFront(nil)
    app.run()
}

// Test mode: drive the sample from a separate process, as smash drives other apps.
let marker = UUID().uuidString
let helper = Process()
helper.executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
helper.arguments = ["--sample", marker]

func sample() -> WindowInfo? {
    let scan = discover()
    precondition(scan.trusted, "Accessibility access needed")
    return scan.windows.first { $0.title == marker && $0.role == "AXWindow" }
}

func fail(_ message: String) -> Never {
    print("FAILED: \(message)")
    helper.terminate()
    exit(1)
}

func verifyWindow() {
    var found: WindowInfo?
    for _ in 0..<40 where found == nil {
        found = sample()
        if found == nil { Thread.sleep(forTimeInterval: 0.25) }
    }
    guard let found, let ref = found.ref, let start = found.frame else { fail("sample not detected") }
    guard sample()?.frame == start else { fail("discovery changed the frame") }
    print("Sample detected, frame unchanged")

    // Park: only a one-pixel strip may remain on screen.
    let screens = screenFrames()
    let target = parkPoint(screens: screens)
    let began = Date()
    guard Mover.move(ref, to: target) else { fail("move refused") }
    guard let parked = Mover.frame(ref) else { fail("no frame after parking") }
    let visible = screens.map { $0.intersection(parked) }.filter { !$0.isNull }
    let width = visible.map(\.width).max() ?? 0, height = visible.map(\.height).max() ?? 0
    print("Parked at \(parked.origin) (target \(target)) in \(Int(Date().timeIntervalSince(began) * 1000)) ms, visible strip \(width) × \(height) pt")
    guard isParked(parked, screens: screens), width <= 2, height <= 60 else { fail("not parked: \(parked)") }

    // Unpark: back to exactly where it was.
    guard Mover.move(ref, to: start.origin), Mover.frame(ref) == start else { fail("did not return: \(String(describing: Mover.frame(ref)))") }
    print("Unparked to original frame")

    // Crash recovery: a parked window with a saved record is put back on the next launch.
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("smash-live-\(marker).json")
    let store = ParkedStore(url: url)
    store.save([ParkedWindow(pid: helper.processIdentifier, bundle: "", frame: start)])
    guard Mover.move(ref, to: target) else { fail("second park refused") }
    let restored = recoverParked(store: store)
    try? FileManager.default.removeItem(at: url)
    guard restored >= 1, Mover.frame(ref) == start, store.load().isEmpty else { fail("recovery: \(restored) restored, frame \(String(describing: Mover.frame(ref)))") }
    print("Recovered after simulated crash")

    helper.terminate()
    helper.waitUntilExit()
    Thread.sleep(forTimeInterval: 0.5)
    let removed = sample() == nil
    print("Removed: \(removed)")
    exit(removed ? 0 : 1)
}

do { try helper.run() } catch { print("FAILED: could not start helper: \(error)"); exit(1) }
// Begin only once AppKit has finished launching, so running applications stay current.
let observer = NotificationCenter.default.addObserver(forName: NSApplication.didFinishLaunchingNotification,
    object: app, queue: .main) { _ in
    DispatchQueue.global().async { verifyWindow() }
}
app.run()
