import SwiftUI

struct AccessGuide: View {
    let openSettings: () -> Void
    let reveal: () -> Void
    let dismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Set up smash", systemImage: "rectangle.split.2x1").font(.title.bold())
            Text("Accessibility gives apps broad control over your Mac. This version of smash uses it to read window titles and types for a local preview. It won’t move your windows.")
            Divider()
            Text("1. Open System Settings → Privacy & Security → Accessibility.")
            Text("2. Turn on smash. Confirm with Touch ID or your Mac password if asked.")
            Text("Missing from the list? Click +, then drag the app from Finder into the file picker and click Open.")
            Button("Show smash in Finder", action: reveal)
            Text("3. When access is detected, this guide closes. Click the tiled icon in the menu bar and choose Identify Window.")
            Text("You can turn access off in the same settings. To come back later, click the tiled icon with a hollow lower pane in the menu bar.")
                .foregroundStyle(.secondary)
            HStack {
                Button("Not Now", action: dismiss).keyboardShortcut(.cancelAction)
                Spacer()
                Button("Open Accessibility Settings", action: openSettings).keyboardShortcut(.defaultAction)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(width: 400, alignment: .leading)
        .padding(24)
    }
}
