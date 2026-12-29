import AppKit
let lib = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW)
typealias Conn = @convention(c) () -> Int32
typealias DockRect = @convention(c) (Int32, UnsafeMutablePointer<CGRect>, UnsafeMutablePointer<Int32>) -> Int32
typealias Cur = @convention(c) (Int32, CFString) -> UInt64
typealias Kind = @convention(c) (Int32, UInt64) -> Int32
func f<T>(_ n: String, _: T.Type) -> T? { let s = dlsym(lib, n); print("sym", n, s != nil); return s.map { unsafeBitCast($0, to: T.self) } }
let conn = f("SLSMainConnectionID", Conn.self), dockRect = f("SLSGetDockRectWithReason", DockRect.self)
let cur = f("SLSManagedDisplayGetCurrentSpace", Cur.self), kind = f("SLSSpaceGetType", Kind.self)
let c = conn?() ?? 0
let app = NSApplication.shared; app.setActivationPolicy(.accessory)
let t0 = Date()
var last = ""
func look() {
    let s = NSScreen.screens[0]
    var r = CGRect.zero, why: Int32 = 0
    let e = dockRect?(c, &r, &why) ?? -1
    let uuid = CFUUIDCreateString(nil, CGDisplayCreateUUIDFromDisplayID(CGMainDisplayID()).takeRetainedValue())!
    let space = cur?(c, uuid) ?? 0
    var line = "space type \(kind?(c, space) ?? -1) policy \(NSApp.currentSystemPresentationOptions.rawValue)"
    let ws = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    for w in ws {
        let b = w["kCGWindowBounds"] as! [String: Double]
        let o = w["kCGWindowOwnerName"] as? String ?? "", l = w["kCGWindowLayer"] as? Int ?? 0
        guard o == "Docktown" || l == 0 && b["Height"]! > 1000 || o == "Dock" && l > 0 || l == 24 || l == -2147483603 else { continue }
        line += "\n    \(w["kCGWindowOwnerName"] ?? "") layer \(w["kCGWindowLayer"] ?? "") a \(w["kCGWindowAlpha"] ?? "") \(b["X"]!),\(b["Y"]!) \(b["Width"]!)x\(b["Height"]!)"
    }
    if line != last { print(String(format: "%.2f", Date().timeIntervalSince(t0)), "mouse", NSEvent.mouseLocation.y, line); fflush(stdout); last = line }
}
func move(_ y: Double) { CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: CGPoint(x: 960, y: y), mouseButton: .left)?.post(tap: .cghidEventTap) }
func at(_ s: Double, _ g: @escaping () -> Void) { DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: g) }
func shot(_ n: String) { let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture"); p.arguments = ["-x", "/tmp/\(n).png"]; try? p.run(); print("== shot \(n) at \(Date().timeIntervalSince(t0))") }
move(500)
at(0.5) { shot("normal") }
if CommandLine.arguments.count == 1 { at(3) { let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/sh"); p.arguments = ["-c", ProcessInfo.processInfo.environment["GO"]!]; try? p.run() } }
at(10) { shot("full") }
at(11) { print("== to bottom"); for i in 0..<20 { at(Double(i) * 0.03) { move(900 + Double(i) * 9.5) } } }
at(12) { print("== push again"); for i in 0..<70 { at(Double(i) * 0.05) {
    // Lift a little now and then, and push down again.
    let e = CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: CGPoint(x: 960, y: i % 20 < 3 ? 1060 : 1079), mouseButton: .left)
    e?.setIntegerValueField(.mouseEventDeltaY, value: i % 20 < 3 ? -5 : 12)
    e?.post(tap: .cghidEventTap)
} } }
at(16) { shot("bottom") }
at(17) { print("== away"); move(500) }
at(20) { shot("away") }
at(40) { exit(0) }
Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in look() }
app.run()
