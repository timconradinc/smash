import Cocoa

let marker = UUID().uuidString
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let frame = NSRect(x: 120, y: 120, width: 320, height: 150)
let window = NSWindow(contentRect: frame, styleMask: [.titled, .closable], backing: .buffered, defer: false)
window.isReleasedWhenClosed = false
window.title = marker
window.orderFront(nil)
let initial = window.frame
func verifyWindow() {
    func found() -> Bool {
        let scan = discover(excluding: -1)
        precondition(scan.trusted)
        return scan.windows.contains { $0.title == marker && $0.role == "AXWindow" }
    }
    let visible = found()
    DispatchQueue.main.sync {
        precondition(window.frame == initial)
        window.close()
    }
    let removed = !found()
    print("Sample detected: \(visible), frame unchanged, removed: \(removed)")
    exit(visible && removed ? 0 : 1)
}
// Begin only once AppKit has finished launching and can serve AX requests.
let observer = NotificationCenter.default.addObserver(forName: NSApplication.didFinishLaunchingNotification,
    object: app, queue: .main) { _ in
    DispatchQueue.global().async { verifyWindow() }
}
app.run()
