import Foundation

// Exercise the resources in the actual .app, also on machines without XCTest.
@main
struct SenderPanelTests {
    static func main() throws {
        let url = URL(fileURLWithPath: CommandLine.arguments[1])
        guard let bundle = Bundle(url: url),
              let resource = bundle.url(forResource: "zh-Hans", withExtension: "lproj") else {
            fatalError("Build the sender first. Missing zh-Hans.lproj in \(url.path)")
        }
        let file = resource.appendingPathComponent("SenderPanel.strings")
        let catalog = try PropertyListSerialization.propertyList(from: Data(contentsOf: file),
                                                                  format: nil) as! [String: String]
        let zh = SenderPanel(.chinese, bundle: bundle)
        let en = SenderPanel(.english, bundle: bundle)
        let system = SenderPanel(.system, bundle: bundle)
        var checked = 0
        func expect(_ got: String, _ expected: String, line: UInt = #line) {
            precondition(got == expected, "line \(line): got \(got), expected \(expected)")
            checked += 1
        }
        expect(bundle.bundleIdentifier ?? "", "com.peetzweg.opensidecar.mac.debug")
        expect(zh.appName, "随身副屏")
        expect(en.appName, zh.appName)
        expect(en.text("OpenDisplay on my desk"), "OpenDisplay on my desk")
        expect(zh.text("Reveal the OpenDisplay log files in Finder"), "在访达中显示「随身副屏」日志")
        for (key, value) in catalog {
            precondition(!value.isEmpty)
            expect(zh.text(key), value.replacingOccurrences(of: "OpenDisplay", with: zh.appName))
            expect(en.text(key), key.replacingOccurrences(of: "OpenDisplay", with: en.appName))
            expect(key.filter { $0 == "%" }, value.filter { $0 == "%" })
        }
        expect(system.text("Extend"), bundle.preferredLocalizations.first == "zh-Hans" ? "扩展" : "Extend")
        expect(zh.text("Screen Recording"), "录屏与系统录音")
        expect(zh.text("Connect by IP"), "通过 IP 连接")
        for address in ["192.168.1.15", "10.0.0.1", "172.16.1.9", "172.31.0.1"] {
            expect(ReceiverAddress(" \(address)\n")?.value ?? "", address)
        }
        for invalid in ["", "127.0.0.1", "1.1.1.1", "10..0.1", "10.0.0.256", "10.0.0.01",
                        "192.168.1.1:9000", "172.15.0.2", "172.32.0.2", "example.org", "::1"] {
            expect(ReceiverAddress(invalid)?.value ?? "invalid", "invalid")
        }
        expect(zh.text("Not in this release"), "Not in this release")
        expect(zh.deviceName("Manual (host:9000)", manual: true), "手动连接（host:9000）")
        expect(zh.deviceName("Manual (custom)", manual: false), "Manual (custom)")
        expect(zh.summary(0), "未连接")
        expect(zh.summary(1), "已连接 1 台设备")
        expect(zh.summary(12), "已连接 12 台设备")
        expect(en.summary(1), "1 device connected")
        expect(en.summary(2), "2 devices connected")
        expect(zh.size(540, 960, sameAsDefault: true), "显示效果相当于 540 × 960（与默认相同）")
        expect(zh.status("Extending to Android phone (1080×1920)"), "已扩展到 安卓手机 (1080×1920)")
        expect(zh.status("Mirroring to iPad (1920×1080)"), "已镜像到 iPad (1920×1080)")
        expect(zh.status("Connected to MI 6 100% %@"), "已连接到 MI 6 100% %@")
        expect(zh.status("Waiting for receiver at MI 6…"), "正在等待 MI 6 上的接收端…")
        expect(zh.status("MI 6 is asleep — reconnects when it wakes…"), "MI 6 已休眠，唤醒后会自动重连")
        expect(zh.status("Connection lost — retrying for 15s…"), "连接中断，将在 15 秒内尝试重连…")
        expect(zh.status("USB connection failed: Android device not attached"), "USB 连接失败，未连接安卓设备")
        expect(zh.status("Failed: OS error 7"), "连接失败，OS error 7")
        expect(zh.status("An unknown event"), "An unknown event")
        let touch = "Extending — grant Accessibility for touch input"
        expect(zh.status(touch), "已扩展，开启辅助功能后可用触屏控制 Mac")
        expect(en.status(touch), touch)
        let live = "Extending to Android phone (1080×1920)"
        expect(zh.status(live, accessibility: false), zh.text(touch))
        expect(zh.status(live, accessibility: true), "已扩展到 安卓手机 (1080×1920)")
        expect(en.status(live, accessibility: false), touch)
        expect(en.status(live, accessibility: true), live)
        expect(en.status("Connection lost", accessibility: false), "Connection lost")
        expect(en.status("Mirroring to iPad", accessibility: false), "Mirroring to iPad")
        expect(zh.text("Low latency over Wi-Fi"), "Wi-Fi 低延迟")

        // The retry path must never consume a slot before actual submission.
        for fps in [24, 30, 55, 60, 120] {
            var limiter = FrameRateLimiter(framesPerSecond: fps)
            let interval = 1.0 / Double(fps)
            precondition(limiter.replayDelay(at: 0, waitingForCapacity: false) == interval)
            precondition(limiter.shouldSubmit(at: 0))
            let halfway = interval / 2
            precondition(!limiter.shouldSubmit(at: halfway))
            precondition(limiter.replayDelay(at: halfway, waitingForCapacity: false) == halfway)
            precondition(limiter.replayDelay(at: halfway, waitingForCapacity: true) == interval)
            precondition(limiter.replayDelay(at: -100, waitingForCapacity: false) == interval)
            precondition(limiter.replayDelay(at: .nan, waitingForCapacity: false) == interval)
            precondition(limiter.replayDelay(at: interval, waitingForCapacity: false) == 0.001)
            precondition(limiter.shouldSubmit(at: interval))
            precondition(!limiter.shouldSubmit(at: interval))
            checked += 10
        }
        let best = try VideoStreamConfiguration.make(
            source: PixelSize(width: 1080, height: 1920), quality: .best, codec: "hevc",
            receiverCapabilities: [VideoCapability(codec: "hevc", maxFrameRate: 60)])
        precondition(best.encodedSize == PixelSize(width: 1080, height: 1920))
        precondition(best.bitrate == 18_000_000 && best.framesPerSecond == 60 && best.codec == "hevc")
        checked += 2
        expect(zh.text("Extend"), "扩展")
        print("Passed \(checked) checks for \(catalog.count) keys. System: \(system.text("Extend"))")
    }
}
