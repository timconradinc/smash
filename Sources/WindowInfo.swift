import Cocoa

struct WindowInfo {
    let app, bundle, title, role, subtype: String
    var ref: WindowRef? = nil
    var frame: CGRect? = nil
    /// Set by discovery: an ordinary window of a regular application, which smash may move.
    var managed = false
    /// Set by discovery for windows of regular applications. smash never parks these.
    var minimized = false, fullScreen = false

    static func manageable(regularApp: Bool, role: String, subtype: String) -> Bool {
        regularApp && role == "AXWindow" && subtype == "AXStandardWindow"
    }

    /// How long a scan waits for an application to answer. Background
    /// applications are never managed, and some (web page helpers) never
    /// answer, so waiting long for them only delays desktop switches.
    static func scanTimeout(regularApp: Bool) -> Float { regularApp ? 0.25 : 0.05 }

    var placement: (String, String) {
        if ["AXFloatingWindow", "AXSystemFloatingWindow", "AXSystemDialog"].contains(subtype) {
            return ("Miscellaneous", "Potential independent utility or alert. Verify before routing.")
        }
        if app.isEmpty { return ("General", "No application name available.") }
        if role == "AXSheet" || subtype == "AXDialog" {
            return (app, "Dialog provisionally grouped with its application.")
        }
        return (app, "Grouped by application. No custom rules applied.")
    }

    var destination: String { placement.0 }
    var reason: String { placement.1 }
    var label: String { title.isEmpty ? "Untitled window" : title }
}

struct WindowIndex {
    private var offscreen = [pid_t: [CGRect]]()

    init(_ records: [[String: Any]]) {
        for row in records {
            guard let pid = (row[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value,
                  row[kCGWindowLayer as String] as? Int == 0,
                  row[kCGWindowIsOnscreen as String] as? Bool != true,
                  (row[kCGWindowAlpha as String] as? Double ?? 1) > 0,
                  let bounds = row[kCGWindowBounds as String] as? NSDictionary,
                  let frame = CGRect(dictionaryRepresentation: bounds),
                  // Exclude icon-sized surfaces and narrow menu strips.
                  frame.width > 64, frame.height > 64 else { continue }
            offscreen[pid, default: []].append(frame)
        }
    }

    // Remove at most one candidate per inspected window. Equal frames can
    // also occur on different desktops, so this is only an estimate.
    func remaining(pid: pid_t, inspected: [CGRect]) -> [CGRect] {
        var frames = offscreen[pid] ?? []
        for frame in inspected {
            if let match = frames.firstIndex(where: { $0.integral == frame.integral }) {
                frames.remove(at: match)
            }
        }
        return frames
    }
}

enum ScanStatus: String, CaseIterable {
    case starting = "Scanning windows"
    case denied = "Accessibility access needed"
    case partial = "Incomplete scan"
    case offscreen = "Possible offscreen windows"
    case ready = "Ready"

    var symbol: String {
        switch self {
        case .starting: return "arrow.triangle.2.circlepath"
        case .denied: return "rectangle.split.2x1"
        case .partial: return "exclamationmark.triangle"
        case .offscreen: return "square.on.square"
        case .ready: return "checkmark.rectangle"
        }
    }
}

extension ScanStatus {
    // A fixed three-pane silhouette, with state in the bottom-right pane.
    var menuIcon: NSImage {
        let icon = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.setFill()
            func tile(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) {
                NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h),
                             xRadius: r, yRadius: r).fill()
            }
            tile(0, 1, 8, 16, 1.8)
            tile(10, 11, 8, 6, 1.5)
            switch self {
            case .ready:
                tile(10, 1, 8, 8, 1.5)
            case .denied:
                let pane = NSBezierPath(roundedRect: NSRect(x: 10.75, y: 1.75, width: 6.5, height: 6.5),
                                        xRadius: 1, yRadius: 1)
                NSColor.black.setStroke()
                pane.lineWidth = 1.5
                pane.stroke()
            case .partial:
                tile(13, 4, 2, 5, 1)
                tile(13, 1, 2, 2, 1)
            case .offscreen:
                tile(10, 3, 6, 6, 1)
                tile(12, 1, 6, 6, 1)
                NSGraphicsContext.current?.compositingOperation = .clear
                tile(12, 3, 4, 4, 0.5)
            case .starting:
                for x: CGFloat in [10, 13, 16] { tile(x, 4, 2, 2, 1) }
            }
            return true
        }
        icon.isTemplate = true
        icon.accessibilityDescription = rawValue
        return icon
    }
}

enum Similarity: String, CaseIterable {
    case application = "By Application"
    case type = "By Window Type"
    case title = "By Exact Title"

    func key(_ window: WindowInfo) -> String {
        switch self {
        case .application: return window.app.isEmpty ? "Unknown application" : window.app
        case .type:
            let kind = window.subtype.isEmpty ? window.role : window.subtype
            return kind.isEmpty ? "Unknown type" : kind
        case .title: return window.label
        }
    }
}
