// webkit_run <url> <secs> <out.json> [shot.png] : loads the game in the system WebKit (Safari's engine, not Safari itself) at 402x874 points and waits for the test result
import AppKit
import WebKit
let a = CommandLine.arguments, app = NSApplication.shared; app.setActivationPolicy(.accessory)
let w = NSWindow(contentRect: NSRect(x: 60, y: 60, width: 402, height: 874), styleMask: [.titled], backing: .buffered, defer: false)
let cf = WKWebViewConfiguration(); cf.websiteDataStore = .nonPersistent(); cf.userContentController.addUserScript(WKUserScript(source: "for (const n of ['AudioContext', 'webkitAudioContext']) { const A = window[n]; if (A) window[n] = class extends A { constructor(...a) { super(...a); super.suspend().catch(() => {}); } resume() { return Promise.resolve(); } }; }", injectionTime: .atDocumentStart, forMainFrameOnly: false)); /* tests are silent */ let v = WKWebView(frame: w.contentView!.bounds, configuration: cf); w.contentView!.addSubview(v); w.title = "PassGuard WebKit test"; w.orderFrontRegardless()
v.load(URLRequest(url: URL(string: a[1])!)); let t0 = Date(); var shot = false
Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
    let t = Date().timeIntervalSince(t0)
    if !shot, t > 12, a.count > 4 { shot = true; v.takeSnapshot(with: nil) { i, _ in if let i, let r = NSBitmapImageRep(data: i.tiffRepresentation!) { try? r.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[4])) } } }
    v.evaluateJavaScript("window.__result ? JSON.stringify(window.__result) : 'WAIT ' + JSON.stringify([document.hidden, window.PG && PG.log, document.getElementById('msg').textContent])") { r, e in
        let s = r as? String ?? "\(String(describing: e))"
        if s.hasPrefix("{") { try? s.write(toFile: a[3], atomically: true, encoding: .utf8); print("OK"); exit(0) }
        if t > Double(a[2])! { print("NO RESULT", s); exit(1) }
    }
}
app.run()
