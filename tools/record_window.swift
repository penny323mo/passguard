// record_window <out.mp4> <secs> : real-time capture of the PassGuard window only (ScreenCaptureKit); nothing else on screen is read
import AppKit
import AVFoundation
import Foundation
import ScreenCaptureKit
class D: NSObject, SCRecordingOutputDelegate, SCStreamDelegate {
    var done = false
    func recordingOutputDidFinishRecording(_ r: SCRecordingOutput) { done = true }
    func recordingOutput(_ r: SCRecordingOutput, didFailWithError e: Error) { print("ERROR", e); exit(1) }
    func stream(_ s: SCStream, didStopWithError e: Error) { print("ERROR", e); exit(1) }
}
_ = NSApplication.shared // connects to the window server
let out = URL(fileURLWithPath: CommandLine.arguments[1]); let secs = Double(CommandLine.arguments[2])!; let d = D()
Task {
    do {
        let c = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
        guard let w = c.windows.first(where: { ($0.owningApplication?.applicationName ?? "").contains("PassGuard") && $0.frame.height > 400 }) else { print("ERROR window not found"); exit(1) }
        let f = SCContentFilter(desktopIndependentWindow: w); let k = SCStreamConfiguration(); k.width = Int(w.frame.width * 2); k.height = Int(w.frame.height * 2); k.minimumFrameInterval = CMTime(value: 1, timescale: 60); k.showsCursor = false; k.ignoreShadowsSingleWindow = true
        let s = SCStream(filter: f, configuration: k, delegate: d); let rc = SCRecordingOutputConfiguration(); rc.outputURL = out; rc.videoCodecType = .h264; rc.outputFileType = .mp4
        try s.addRecordingOutput(SCRecordingOutput(configuration: rc, delegate: d)); try await s.startCapture(); try await Task.sleep(nanoseconds: UInt64(secs * 1e9)); try await s.stopCapture()
        for _ in 0..<50 { if d.done { break }; try await Task.sleep(nanoseconds: 100_000_000) }
        exit(0)
    } catch { print("ERROR", error); exit(1) }
}
RunLoop.main.run()
