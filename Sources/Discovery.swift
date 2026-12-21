import Cocoa

struct Snapshot {
    var trusted = false
    var windows = [WindowInfo]()
    var candidates = [WindowInfo]()
    var serverUnavailable = false
    var unavailable = 0
    /// Processes whose window list could not be read in time.
    var unreadable = Set<pid_t>()
}

func read(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, key as CFString, &value) == .success else { return nil }
    return value
}

func discover(excluding pid: pid_t = getpid()) -> Snapshot {
    guard AXIsProcessTrusted() else { return Snapshot() }
    var result = Snapshot(trusted: true)
    let records = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
    result.serverUnavailable = records == nil
    let index = WindowIndex(records ?? [])
    for app in NSWorkspace.shared.runningApplications
        where app.processIdentifier != pid && app.activationPolicy != .prohibited {
        let root = AXUIElementCreateApplication(app.processIdentifier)
        let timeout = WindowInfo.scanTimeout(regularApp: app.activationPolicy == .regular)
        AXUIElementSetMessagingTimeout(root, timeout)
        let windows = read(root, kAXWindowsAttribute) as? [AXUIElement]
        if windows == nil {
            result.unreadable.insert(app.processIdentifier)
            if app.activationPolicy == .regular { result.unavailable += 1 }
        }
        var frames = [CGRect]()
        for window in windows ?? [] {
            AXUIElementSetMessagingTimeout(window, timeout)
            let frame = windowFrame(window)
            if let frame { frames.append(frame) }
            func field(_ key: String) -> String { read(window, key) as? String ?? "" }
            var info = WindowInfo(app: app.localizedName ?? "", bundle: app.bundleIdentifier ?? "",
                title: field(kAXTitleAttribute), role: field(kAXRoleAttribute), subtype: field(kAXSubroleAttribute),
                ref: WindowRef(element: window, pid: app.processIdentifier), frame: frame,
                managed: WindowInfo.manageable(regularApp: app.activationPolicy == .regular,
                                               role: field(kAXRoleAttribute), subtype: field(kAXSubroleAttribute)))
            if app.activationPolicy == .regular, info.role == "AXWindow" {
                info.minimized = read(window, kAXMinimizedAttribute) as? Bool ?? false
                info.fullScreen = read(window, "AXFullScreen") as? Bool ?? false
            }
            result.windows.append(info)
        }
        if app.activationPolicy == .regular {
            for frame in index.remaining(pid: app.processIdentifier, inspected: frames) {
                let size = "\(Int(frame.width)) × \(Int(frame.height))"
                result.candidates.append(WindowInfo(app: app.localizedName ?? "", bundle: app.bundleIdentifier ?? "",
                    title: size, role: "", subtype: ""))
            }
        }
    }
    return AXIsProcessTrusted() ? result : Snapshot()
}

func windowFrame(_ window: AXUIElement) -> CGRect? {
    guard let position = read(window, kAXPositionAttribute), CFGetTypeID(position) == AXValueGetTypeID(),
          let size = read(window, kAXSizeAttribute), CFGetTypeID(size) == AXValueGetTypeID() else { return nil }
    var origin = CGPoint.zero
    var dimensions = CGSize.zero
    guard AXValueGetValue(position as! AXValue, .cgPoint, &origin),
          AXValueGetValue(size as! AXValue, .cgSize, &dimensions) else { return nil }
    return CGRect(origin: origin, size: dimensions)
}
