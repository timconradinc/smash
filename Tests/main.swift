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
