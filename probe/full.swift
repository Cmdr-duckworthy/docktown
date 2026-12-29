import AppKit
// A window that goes full screen after 1 s and leaves it after 30 s.
final class D: NSObject, NSApplicationDelegate {
    var w: NSWindow!
    func applicationDidFinishLaunching(_ n: Notification) {
        w = NSWindow(contentRect: NSRect(x: 300, y: 300, width: 600, height: 400), styleMask: [.titled, .resizable, .closable], backing: .buffered, defer: false)
        w.collectionBehavior = .fullScreenPrimary
        w.backgroundColor = .white
        w.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.w.toggleFullScreen(nil) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) { self.w.toggleFullScreen(nil) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 34) { NSApp.terminate(nil) }
    }
}
let d = D(); NSApplication.shared.delegate = d; NSApp.setActivationPolicy(.regular); NSApp.run()
