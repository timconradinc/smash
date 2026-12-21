import Carbon

/// Control-Option-1 to 9 switch desktops. Registered global hot keys need no
/// extra permission.
enum Hotkeys {
    nonisolated(unsafe) static var handler: ((Int) -> Void)?
    nonisolated(unsafe) private static var refs = [EventHotKeyRef?]()

    static func register(_ onPress: @escaping (Int) -> Void) {
        handler = onPress
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var id = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
            Hotkeys.handler?(Int(id.id))
            return noErr
        }, 1, &spec, nil, nil)
        let keys = [kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5, kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9]
        for (index, key) in keys.enumerated() {
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature: OSType(0x534D_5348), id: UInt32(index + 1)) // "SMSH"
            RegisterEventHotKey(UInt32(key), UInt32(controlKey | optionKey), id, GetApplicationEventTarget(), 0, &ref)
            refs.append(ref)
        }
    }
}
