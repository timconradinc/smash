import Cocoa
func check(_ app: String, _ kind: String, _ target: String) {
    let window = WindowInfo(app: app, bundle: "", title: "Private", role: "AXWindow", subtype: kind)
    precondition(window.destination == target)
    precondition(!window.reason.isEmpty)
}
check("Firefox", "AXStandardWindow", "Firefox")
check("iTerm", "AXDialog", "iTerm")
check("Helper", "AXFloatingWindow", "Miscellaneous")
check("", "AXStandardWindow", "General")
check("Browser", "", "Browser")
print("5 placement previews passed")

let frame = CGRect(x: 0, y: 30, width: 900, height: 700)
func record(_ id: Int, _ pid: Int, _ rect: CGRect, visible: Bool = false) -> [String: Any] {
    ["kCGWindowNumber": id, "kCGWindowOwnerPID": pid, "kCGWindowBounds": rect.dictionaryRepresentation,
     "kCGWindowLayer": 0, "kCGWindowAlpha": 1.0, "kCGWindowIsOnscreen": visible]
}
let records = [
    record(1, 23, frame), record(2, 23, frame), record(3, 24, frame),
    record(4, 23, CGRect(x: 0, y: 0, width: 1728, height: 33)),
    record(5, 23, CGRect(x: 0, y: 0, width: 64, height: 64)),
    record(6, 23, frame, visible: true)
]
let index = WindowIndex(records)
precondition(index.remaining(pid: 23, inspected: []).count == 2)
precondition(index.remaining(pid: 23, inspected: [frame]).count == 1)
precondition(index.remaining(pid: 23, inspected: [frame, frame]).isEmpty)
precondition(index.remaining(pid: 24, inspected: []).count == 1)
precondition(WindowIndex([]).remaining(pid: 23, inspected: []).isEmpty)
print("Offscreen discovery and duplicate checks passed")
for state in ScanStatus.allCases {
    precondition(NSImage(systemSymbolName: state.symbol, accessibilityDescription: state.rawValue) != nil)
}
print("Status symbols available")
let icons = ScanStatus.allCases.map { $0.menuIcon }
precondition(icons.allSatisfy { $0.isTemplate && $0.size == NSSize(width: 18, height: 18) })
let example = WindowInfo(app: "Browser", bundle: "", title: "Docs", role: "AXWindow", subtype: "AXStandardWindow")
precondition(Similarity.allCases.map { $0.key(example) } == ["Browser", "AXStandardWindow", "Docs"])
print("Grouping keys and icon templates passed")

// Desktops: membership, switching and removal when empty.
var set = DesktopSet<String>()
precondition(set.desktops.map(\.id) == [1] && set.current == 1)
set.add("a", to: set.current)
precondition(set.desktop(of: "a") == 1)
let web = set.newDesktop(named: "Firefox")
precondition(set.desktops.map(\.name) == ["Desktop 1", "Firefox"])
set.add("b", to: web)
precondition(set.hidden == ["b"])
let toWeb = set.switchTo(web)
precondition(toWeb?.park == ["a"] && toWeb?.show == ["b"] && set.current == web)
precondition(set.hidden == ["a"])
set.remove("b")
precondition(set.desktops.count == 2) // stays while being viewed
let back = set.switchTo(1)
precondition(back?.show == ["a"] && back?.park == [] && set.desktops.map(\.id) == [1])
precondition(set.switchTo(42) == nil && set.current == 1)
set.remove("a")
precondition(set.desktops.map(\.id) == [1]) // desktop 1 is never removed
let other = set.newDesktop(named: "Notes")
set.add("c", to: other)
set.add("c", to: 1)
precondition(set.desktop(of: "c") == 1 && set.desktops.map(\.id) == [1]) // emptied desktop removed
let third = set.newDesktop(named: "Mail")
set.add("d", to: third)
set.add("e", to: 1)
_ = set.switchTo(third)
precondition(set.number(of: third) == 2 && set.id(atNumber: 2) == third && set.id(atNumber: 9) == nil)
let all = set.showAll()
precondition(Set(all) == ["c", "e"] && set.desktops.map(\.id) == [1] && set.current == 1 && set.hidden.isEmpty)
precondition(Set(set.desktops[0].windows) == ["c", "d", "e"])
precondition(!set.add("z", to: 999) && set.desktop(of: "z") == nil) // unknown desktop refused
precondition(set.add("z", to: 1) && set.desktop(of: "z") == 1)
print("Desktop membership, switching and removal passed")

// A window missing from a scan is closed only if its application could be read.
let pids = ["a": 10, "b": 11, "c": 12] as [String: pid_t]
let gone = closedWindows(known: ["a", "b", "c"], seen: ["a"], unreadable: [11]) { pids[$0]! }
precondition(gone == ["c"]) // "b" belongs to a busy app and is kept
precondition(closedWindows(known: ["a"], seen: [], unreadable: []) { pids[$0]! } == ["a"])
print("Busy application windows kept passed")

// Parking geometry in Accessibility coordinates (top-left origin).
let single = [CGRect(x: 0, y: 0, width: 1728, height: 1117)]
precondition(parkPoint(screens: single) == CGPoint(x: 1727, y: 1116))
let pair = single + [CGRect(x: 1728, y: -200, width: 1920, height: 1080)]
precondition(parkPoint(screens: pair) == CGPoint(x: 3647, y: 1116))
precondition(isParked(CGRect(x: 1727, y: 1116, width: 800, height: 600), screens: single))
precondition(!isParked(CGRect(x: 100, y: 100, width: 800, height: 600), screens: single))
precondition(isParked(CGRect(x: 1727, y: 1085, width: 320, height: 182), screens: single)) // title bar clamped on screen
let onScreen = CGRect(x: 100, y: 100, width: 800, height: 600)
precondition(broughtBack(onScreen, minimized: false, fullScreen: false, screens: single))
precondition(!broughtBack(onScreen, minimized: true, fullScreen: false, screens: single))
precondition(!broughtBack(onScreen, minimized: false, fullScreen: true, screens: single))
precondition(!broughtBack(CGRect(x: 1727, y: 1085, width: 800, height: 600), minimized: false, fullScreen: false, screens: single))
precondition(!broughtBack(nil, minimized: false, fullScreen: false, screens: single))
print("Parking geometry passed")

// Saved parked windows survive a restart.
let storeURL = FileManager.default.temporaryDirectory.appendingPathComponent("smash-test-\(UUID().uuidString).json")
let store = ParkedStore(url: storeURL)
let saved = ParkedWindow(pid: 7, bundle: "org.example", frame: CGRect(x: 10, y: 20, width: 300, height: 200))
store.save([saved])
precondition(ParkedStore(url: storeURL).load() == [saved])
store.save([])
precondition(store.load().isEmpty)
try? FileManager.default.removeItem(at: storeURL)
precondition(ParkedStore(url: storeURL).load().isEmpty)
// Matched by process or application plus size; window titles are never saved.
let candidates = [saved, ParkedWindow(pid: 8, bundle: "org.example", frame: CGRect(x: 0, y: 0, width: 500, height: 400))]
precondition(bestMatch(pid: 7, bundle: "", size: CGSize(width: 300, height: 200), in: candidates) == saved)
precondition(bestMatch(pid: 9, bundle: "org.example", size: CGSize(width: 300, height: 200), in: candidates) == saved)
precondition(bestMatch(pid: 9, bundle: "org.none", size: CGSize(width: 300, height: 200), in: candidates) == nil)
precondition(!String(decoding: try! JSONEncoder().encode(saved), as: UTF8.self).contains("title"))
print("Parked window store passed")

// Only ordinary windows of regular applications are managed. System agents such as
// the menu bar and Notification Center, dialogs and floating windows are left alone.
precondition(WindowInfo.manageable(regularApp: true, role: "AXWindow", subtype: "AXStandardWindow"))
precondition(!WindowInfo.manageable(regularApp: false, role: "AXWindow", subtype: "AXStandardWindow"))
precondition(!WindowInfo.manageable(regularApp: true, role: "AXWindow", subtype: "AXDialog"))
precondition(!WindowInfo.manageable(regularApp: true, role: "AXWindow", subtype: "AXFloatingWindow"))
precondition(!WindowInfo.manageable(regularApp: true, role: "AXSheet", subtype: ""))
precondition(!WindowInfo(app: "Menu", bundle: "", title: "", role: "AXWindow", subtype: "AXStandardWindow").managed)
print("Managed window filter passed")
precondition(WindowInfo.scanTimeout(regularApp: true) == 0.25)  // windows smash may move
precondition(WindowInfo.scanTimeout(regularApp: false) == 0.05) // listed in the menu only
print("Scan timeouts passed")
