#if DEBUG && targetEnvironment(macCatalyst)
import UIKit

/// Taps the window of the demo from outside, as a mouse does. Calling `openMenu()` says nothing about the button: it was
/// dead on the phone while the demo was content. Goes through AppKit by name, because Catalyst does not show it.
@MainActor
enum Finger {
    private typealias Make = @convention(c) (AnyObject, Selector, UInt, CGPoint, UInt, Double, Int, AnyObject?, Int, Int, Float) -> AnyObject?
    private typealias Post = @convention(c) (AnyObject, Selector, AnyObject, Bool) -> Void
    private static var ready = false

    /// The button lies in the upper right corner in every size of the window
    static func tapMenu() async -> Bool {
        guard let size = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.windows.first }).first?.bounds.size else { return false }
        return await tap(CGPoint(x: size.width - 42, y: 75))
    }

    /// `point` in the window, from its upper left corner. false if there is no window to tap.
    static func tap(_ point: CGPoint, holding seconds: Double = 0.08) async -> Bool {
        guard send(1, point) else { return false } // left mouse down, then up
        try? await Task.sleep(for: .seconds(seconds))
        return send(2, point)
    }

    private static func get(_ object: AnyObject, _ name: String) -> AnyObject? { object.perform(NSSelectorFromString(name))?.takeUnretainedValue() }

    private static func send(_ type: UInt, _ point: CGPoint) -> Bool {
        guard let app = NSClassFromString("NSApplication").flatMap({ get($0, "sharedApplication") }), let event = NSClassFromString("NSEvent"),
              let window = (get(app, "windows") as? [AnyObject])?.first(where: { $0.value(forKey: "visible") as? Bool == true }),
              let frame = (window.value(forKey: "frame") as? NSValue)?.cgRectValue, let number = window.value(forKey: "windowNumber") as? Int,
              let size = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.windows.first }).first?.bounds.size else { return false }
        if !ready {
            ready = true
            get(window, "contentView").map(wake)
        }
        // The Mac shows an iPad window smaller than it thinks it is, and counts from below
        let k = frame.width / size.width, place = CGPoint(x: point.x * k, y: (size.height - point.y) * k)
        let make = NSSelectorFromString("mouseEventWithType:location:modifierFlags:timestamp:windowNumber:context:eventNumber:clickCount:pressure:")
        let post = NSSelectorFromString("postEvent:atStart:")
        guard let how = class_getClassMethod(event, make), let send = class_getMethodImplementation(object_getClass(app), post),
              let click = unsafeBitCast(method_getImplementation(how), to: Make.self)(event, make, type, place, 0, ProcessInfo.processInfo.systemUptime, number, nil, 1, 1, type == 1 ? 1 : 0)
        else { return false }
        unsafeBitCast(send, to: Post.self)(app, post, click, false)
        return true
    }

    /// The first click on a window in the background only brings it to the front. The demo must not need the front.
    private static func wake(_ view: AnyObject) {
        let always: @convention(block) (AnyObject, AnyObject?) -> Bool = { _, _ in true }
        if let kind = object_getClass(view) { class_replaceMethod(kind, NSSelectorFromString("acceptsFirstMouse:"), imp_implementationWithBlock(always), "c@:@") }
        for part in view.value(forKey: "subviews") as? [AnyObject] ?? [] { wake(part) }
    }
}
#endif
