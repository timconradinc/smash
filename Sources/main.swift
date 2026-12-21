import Cocoa
import SwiftUI

final class MenuController: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let menu = NSMenu()
    var guide: NSWindow?
    var status: NSStatusItem?
    var snapshot = Snapshot()
    var scanning = false
    var updated: Date?
    let smoke = CommandLine.arguments.contains("--smoke")

    func applicationDidFinishLaunching(_ notification: Notification) {
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        updateIcon()
        status?.behavior = []
        status?.isVisible = true
        status?.menu = menu
        menu.delegate = self
        refresh()
        Timer.scheduledTimer(withTimeInterval: 4, repeats: true) { [weak self] _ in self?.refresh() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        status?.isVisible = true
        updateIcon()
        if !AXIsProcessTrusted() { showGuide() }
        return true
    }

    var state: ScanStatus {
        guard updated != nil else { return .starting }
        guard snapshot.trusted else { return .denied }
        if snapshot.serverUnavailable || snapshot.unavailable > 0 { return .partial }
        return snapshot.candidates.isEmpty ? .ready : .offscreen
    }

    func updateIcon() {
        guard let button = status?.button else { return }
        let label = "smash · " + state.rawValue
        button.image = state.menuIcon
        button.toolTip = label
        button.setAccessibilityLabel(label)
    }

    @objc func refresh() {
        guard !scanning else { return }
        scanning = true
        DispatchQueue.global(qos: .utility).async {
            let next = discover()
            DispatchQueue.main.async {
                let firstScan = self.updated == nil
                self.snapshot = next
                self.updated = Date()
                self.scanning = false
                self.updateIcon()
                if next.trusted {
                    self.guide?.close()
                    self.guide = nil
                } else if firstScan && !self.smoke {
                    self.showGuide()
                }
                if self.smoke {
                    self.render()
                    precondition(self.status?.button != nil && self.menu.items.last?.title == "Quit smash")
                    precondition(self.status?.isVisible == true && self.status?.button?.image != nil)
                    print(next.trusted ? "Authorized scan finished" : "Permission guidance displayed")
                    NSApp.terminate(nil)
                }
            }
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        if !AXIsProcessTrusted() { snapshot = Snapshot() }
        render()
        refresh()
    }

    @discardableResult
    func item(_ parent: NSMenu, _ title: String, _ action: Selector? = nil) -> NSMenuItem {
        let row = parent.addItem(withTitle: title, action: action, keyEquivalent: "")
        row.target = self
        return row
    }

    func groups(_ preview: Bool, by grouping: Similarity? = nil) -> NSMenu {
        let list = NSMenu()
        let byName = Dictionary(grouping: snapshot.windows) {
            grouping?.key($0) ?? (preview ? $0.destination : ($0.app.isEmpty ? "Unknown application" : $0.app))
        }
        for name in byName.keys.sorted() {
            let windows = byName[name] ?? []
            let children = NSMenu()
            for (index, window) in windows.enumerated() {
                let label = (preview ? window.app + " · " : "") + window.label
                let row = item(children, "\(index + 1). " + String(label.prefix(80)), #selector(inspect(_:)))
                row.representedObject = window
            }
            item(list, "\(name) (\(windows.count))").submenu = children
        }
        return list
    }

    func render() {
        menu.removeAllItems()
        item(menu, "smash   ·   Read-only")
        item(menu, state.rawValue).image = NSImage(systemSymbolName: state.symbol, accessibilityDescription: state.rawValue)
        if snapshot.trusted {
            let time = updated?.formatted(date: .omitted, time: .standard) ?? "—"
            item(menu, "\(snapshot.windows.count) inspectable windows   ·   \(time)")
            if snapshot.unavailable > 0 { item(menu, "Couldn’t read \(snapshot.unavailable) application(s)") }
            if !snapshot.windows.isEmpty {
                item(menu, "Identify Window").submenu = groups(false)
                item(menu, "Preview Organization").submenu = groups(true)
                let choices = NSMenu()
                for grouping in Similarity.allCases {
                    item(choices, grouping.rawValue).submenu = groups(true, by: grouping)
                }
                item(menu, "Group Similar Windows").submenu = choices
            }
            if snapshot.serverUnavailable { item(menu, "Offscreen scan unavailable") }
            if !snapshot.candidates.isEmpty {
                let possible = NSMenu()
                item(possible, "Unverified · may include helper windows")
                item(possible, "Switch to their desktop to inspect them")
                possible.addItem(.separator())
                let grouped = Dictionary(grouping: snapshot.candidates, by: { $0.app })
                for name in grouped.keys.sorted() {
                    let sizes = NSMenu()
                    for candidate in grouped[name] ?? [] { item(sizes, candidate.label) }
                    item(possible, name.isEmpty ? "Unknown application" : name).submenu = sizes
                }
                item(menu, "Possible Offscreen Windows").submenu = possible
            }
        } else {
            item(menu, "Set Up Accessibility…", #selector(showGuide))
            item(menu, "Show smash in Finder", #selector(reveal))
            item(menu, "Open Accessibility Settings…", #selector(settings))
        }
        menu.addItem(.separator())
        item(menu, scanning ? "Scanning…" : "Refresh", scanning ? nil : #selector(refresh))
        item(menu, "Quit smash", #selector(quit)).keyEquivalent = "q"
    }

    @objc func inspect(_ sender: NSMenuItem) {
        guard AXIsProcessTrusted(), let w = sender.representedObject as? WindowInfo else { return }
        let panel = NSAlert()
        panel.messageText = w.app.isEmpty ? "Unknown application" : w.app
        panel.informativeText = """
        \(w.label)

        Bundle ID     \(w.bundle.isEmpty ? "Unavailable" : w.bundle)
        Role     \(w.role.isEmpty ? "Unavailable" : w.role)
        Subrole     \(w.subtype.isEmpty ? "Unavailable" : w.subtype)

        Suggested workspace     \(w.destination)
        \(w.reason)
        """
        panel.addButton(withTitle: "Close")
        panel.runModal()
    }

    @objc func showGuide() {
        if guide == nil {
            let view = AccessGuide(openSettings: { [weak self] in self?.settings() },
                                   reveal: { [weak self] in self?.reveal() },
                                   dismiss: { [weak self] in self?.guide?.close() })
            let window = NSWindow(contentViewController: NSHostingController(rootView: view))
            window.title = "smash"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            guide = window
        }
        NSApp.activate()
        guide?.makeKeyAndOrderFront(nil)
    }

    @objc func reveal() {
        NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
    }

    @objc func settings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    @objc func quit() { NSApp.terminate(nil) }
}

let application = NSApplication.shared
let controller = MenuController()
if CommandLine.arguments.contains("--test-menu") {
    controller.render()
    precondition(controller.menu.item(withTitle: "Open Accessibility Settings…") != nil)
    precondition(controller.menu.item(withTitle: "Set Up Accessibility…") != nil)
    precondition(controller.menu.item(withTitle: "Show smash in Finder") != nil)
    let sample = WindowInfo(app: "Sample", bundle: "", title: "Example", role: "AXWindow", subtype: "AXFloatingWindow")
    controller.snapshot = Snapshot(trusted: true, windows: [sample, sample])
    controller.render()
    precondition(controller.menu.item(withTitle: "Set Up Accessibility…") == nil)
    precondition(controller.menu.item(withTitle: "Group Similar Windows")?.submenu?.items.count == 3)
    precondition(controller.menu.item(withTitle: "Identify Window")?.submenu?.items.first?.submenu?.items.count == 2)
    precondition(controller.menu.item(withTitle: "Preview Organization")?.submenu?.items.first?.title == "Miscellaneous (2)")
    let choices = controller.menu.item(withTitle: "Group Similar Windows")?.submenu?.items ?? []
    precondition(choices.allSatisfy { $0.submenu?.items.first?.submenu?.items.count == 2 })
    precondition(Set(ScanStatus.allCases.compactMap { $0.menuIcon.tiffRepresentation }).count == 5)
    controller.snapshot.windows = []
    controller.render()
    precondition(controller.menu.item(withTitle: "Identify Window") == nil)
    controller.updated = Date()
    precondition(controller.state == .ready)
    controller.snapshot.candidates = [sample]
    controller.render()
    precondition(controller.state == .offscreen)
    precondition(controller.menu.item(withTitle: "Possible Offscreen Windows")?.submenu?.items.last?.title == "Sample")
    precondition(controller.menu.item(withTitle: "Preview Organization") == nil)
    controller.snapshot.serverUnavailable = true
    precondition(controller.state == .partial)
    controller.snapshot = Snapshot()
    precondition(controller.state == .denied)
    print("Permission, inspector, preview and empty menu checks passed")
} else {
    application.delegate = controller
    application.run()
}
