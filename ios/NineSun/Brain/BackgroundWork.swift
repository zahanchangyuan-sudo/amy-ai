import AVFoundation
import SwiftUI
import UIKit
import UserNotifications

/// 回答寫到一半時使用者切到別的 App 或鎖螢幕：透過背景音訊保持執行並把完整回答寫完，寫完後送出單一通知（不顯示系統進度彈窗）。
final class BackgroundWork {
    private static let replyNotificationID = "ninesun.reply.done"
    private static let silence = SilentAudio()
    private static let notificationDelegate = NotificationDelegate()
    private static var current: BackgroundWork?

    private var taskID: UIBackgroundTaskIdentifier = .invalid
    private var ended = false

    private final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
        func userNotificationCenter(_ center: UNUserNotificationCenter,
                                    willPresent notification: UNNotification,
                                    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
            // 只在背景／鎖螢幕提醒，不在前景彈橫幅打擾
            if UIApplication.shared.applicationState == .active {
                completionHandler([])
            } else {
                completionHandler([.banner, .sound, .list])
            }
        }
    }

    /// App 啟動時註冊前景／背景狀態監聽；通知權限與靜音檔預熱延後一拍，避免阻塞開機首幀
    static func setUp() {
        UNUserNotificationCenter.current().delegate = notificationDelegate
        let nc = NotificationCenter.default
        nc.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { _ in
            LocalBrain.shared.setRunState(.inactive)
            if current != nil { silence.ensurePlaying() }
        }
        nc.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { _ in
            LocalBrain.shared.setRunState(.background)
            if current != nil { silence.ensurePlaying() }
        }
        nc.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            LocalBrain.shared.setRunState(.active)
        }
        LocalBrain.shared.setRunState(UIApplication.shared.applicationState == .active ? .active : .background)
        DispatchQueue.main.async {
            requestNotificationPermissionIfNeeded()
            silence.warmUp()
        }
    }

    /// SwiftUI scenePhase 備援同步，確保前後台狀態切換絕不漏接
    static func scenePhaseChanged(_ phase: ScenePhase) {
        switch phase {
        case .active:
            LocalBrain.shared.setRunState(.active)
        case .inactive:
            LocalBrain.shared.setRunState(.inactive)
            if current != nil { silence.ensurePlaying() }
        case .background:
            LocalBrain.shared.setRunState(.background)
            if current != nil { silence.ensurePlaying() }
        @unknown default:
            break
        }
    }

    /// 開始寫一則回答（先掛上新的再結束舊的，避免切換期間靜音音訊中斷；音訊啟動放背景佇列，送出訊息絕不卡頓）
    static func start() -> BackgroundWork {
        let w = BackgroundWork()
        let setup = {
            let prev = current
            current = w
            w.taskID = UIApplication.shared.beginBackgroundTask(withName: "Amy answer") { [weak w] in
                w?.endBackgroundTime()
            }
            silence.start()
            requestNotificationPermissionIfNeeded()
            prev?.end()
        }
        if Thread.isMainThread { setup() } else { DispatchQueue.main.async(execute: setup) }
        return w
    }

    /// 寫完了（任何執行緒）；在背景時延遲 1.5 秒再關閉保活，確保通知與存檔已完整送達系統
    func end() {
        let finish = {
            guard !self.ended else { return }
            self.ended = true
            let teardown = {
                self.endBackgroundTime()
                if BackgroundWork.current === self {
                    BackgroundWork.current = nil
                    BackgroundWork.silence.stop()
                }
            }
            if UIApplication.shared.applicationState == .active || BackgroundWork.current !== self {
                teardown()
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: teardown)
            }
        }
        if Thread.isMainThread { finish() } else { DispatchQueue.main.async(execute: finish) }
    }

    private func endBackgroundTime() {
        if taskID != .invalid {
            UIApplication.shared.endBackgroundTask(taskID)
            taskID = .invalid
        }
    }

    static func requestNotificationPermissionIfNeeded() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            guard settings.authorizationStatus == .notDetermined else { return }
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        }
    }

    /// 只有在背景或鎖螢幕完成時才發一則完成通知，不在前景打擾
    static func notifyReplyReady(_ text: String) {
        let post = {
            guard UIApplication.shared.applicationState != .active else { return }
            let center = UNUserNotificationCenter.current()
            center.removePendingNotificationRequests(withIdentifiers: [replyNotificationID])
            center.removeDeliveredNotifications(withIdentifiers: [replyNotificationID])

            let c = UNMutableNotificationContent()
            switch UILang.current {
            case .en: c.title = "Amy finished replying"
            case .es: c.title = "Amy terminó de responder"
            case .it: c.title = "Amy ha finito di rispondere"
            case .zh: c.title = "Amy 已完成回答"
            }
            let flat = text.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if flat.isEmpty {
                c.body = UILang.current == .zh ? "點開查看完整回覆" : "Tap to view reply"
            } else {
                c.body = flat.count > 80 ? String(flat.prefix(80)) + "…" : flat
            }
            c.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.2, repeats: false)
            center.add(UNNotificationRequest(identifier: replyNotificationID, content: c, trigger: trigger))
        }
        if Thread.isMainThread { post() } else { DispatchQueue.main.async(execute: post) }
    }
}

/// 無聲的音訊（所有 AVAudioSession/AVAudioPlayer 操作都在專屬背景佇列執行，絕不卡主執行緒；
/// 播放 48kHz 20Hz（-36 dBFS，遠高於 iOS -66 dBFS 靜音判定門檻、但低於人耳與喇叭可聽門檻）的無縫 3 秒 WAV，
/// 並附 1.7 秒 watchdog 偵測音訊流是否假活卡住，必要時自動重建）
final class SilentAudio {
    private let audioQueue = DispatchQueue(label: "ninesun.audio", qos: .userInitiated)
    private var player: AVAudioPlayer?
    private var watchdog: DispatchSourceTimer?
    private var lastPlaybackTime: TimeInterval = -1
    private var running = false

    init() {
        let nc = NotificationCenter.default
        nc.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: nil) { [weak self] note in
            guard let self,
                  let info = note.userInfo,
                  let raw = info[AVAudioSessionInterruptionTypeKey] as? UInt,
                  AVAudioSession.InterruptionType(rawValue: raw) == .ended else { return }
            self.ensurePlaying()
        }
        nc.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: nil) { [weak self] _ in
            self?.ensurePlaying()
        }
        nc.addObserver(forName: AVAudioSession.mediaServicesWereResetNotification, object: nil, queue: nil) { [weak self] _ in
            guard let self else { return }
            self.audioQueue.async {
                self.player = nil
                self.startLocked()
            }
        }
    }

    /// 啟動時在背景先生成並寫好暫存 WAV，按送出時零延遲
    func warmUp() {
        audioQueue.async {
            _ = Self.silentWavURL
        }
    }

    func start() {
        audioQueue.async {
            self.running = true
            self.startLocked()
            self.startWatchdogLocked()
        }
    }

    func ensurePlaying() {
        audioQueue.async {
            guard self.running else { return }
            if let p = self.player, p.isPlaying { return }
            self.startLocked()
        }
    }

    func stop() {
        audioQueue.async {
            guard self.running else { return }
            self.running = false
            self.stopWatchdogLocked()
            self.player?.stop()
            self.player = nil
            self.lastPlaybackTime = -1
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }

    private func startWatchdogLocked() {
        guard watchdog == nil else { return }
        let timer = DispatchSource.makeTimerSource(queue: audioQueue)
        // 3.0 秒循環 WAV 配 1.7 秒檢查週期（互質），只要在播放 currentTime 必然往前走
        timer.schedule(deadline: .now() + 1.7, repeating: 1.7)
        timer.setEventHandler { [weak self] in
            guard let self, self.running else { return }
            if let p = self.player, p.isPlaying {
                let t = p.currentTime
                if self.lastPlaybackTime >= 0 && abs(t - self.lastPlaybackTime) < 0.01 {
                    // 音訊路由切換後偶爾會回報 isPlaying 但實際停住：重建播放器
                    p.stop()
                    self.player = nil
                    self.lastPlaybackTime = -1
                    self.startLocked()
                } else {
                    self.lastPlaybackTime = t
                }
            } else {
                self.lastPlaybackTime = -1
                self.startLocked()
            }
        }
        timer.resume()
        watchdog = timer
    }

    private func stopWatchdogLocked() {
        watchdog?.cancel()
        watchdog = nil
    }

    private func startLocked() {
        guard running else { return }
        if let p = player, p.isPlaying { return }
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            if player == nil {
                player = try makePlayer()
            }
            if let p = player, !p.isPlaying {
                if p.play() {
                    lastPlaybackTime = p.currentTime
                }
            }
        } catch {
            return
        }
    }

    private func makePlayer() throws -> AVAudioPlayer {
        let p: AVAudioPlayer
        if let url = Self.silentWavURL {
            p = try AVAudioPlayer(contentsOf: url)
        } else {
            p = try AVAudioPlayer(data: Self.silentWavData, fileTypeHint: AVFileType.wav.rawValue)
        }
        p.numberOfLoops = -1
        // 必須設為 1.0，避免訊號再被衰減到 iOS -66 dBFS 靜音掛起門檻以下
        p.volume = 1.0
        p.prepareToPlay()
        return p
    }

    private static let silentWavURL: URL? = {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("ninesun_keepalive_20hz_3s.wav")
        if FileManager.default.fileExists(atPath: url.path) { return url }
        do {
            try silentWavData.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }()

    /// 3 秒 48000Hz 16-bit 單聲道 WAV（20Hz 次聲波完整 60 週期無接縫爆音、峰值 720 / 32767 ≈ -36.2 dBFS）：
    /// 高於 iOS mediaserverd 約 -66 dBFS 的靜音自動掛起偵測，但低於 iPhone 喇叭與人耳可聽門檻
    private static let silentWavData: Data = {
        let sampleRate: UInt32 = 48_000
        let numSamples: UInt32 = sampleRate * 3
        let dataSize: UInt32 = numSamples * 2
        let chunkSize: UInt32 = 36 + dataSize
        var d = Data(capacity: Int(44 + dataSize))
        func appendLE<T: FixedWidthInteger>(_ v: T) {
            var le = v.littleEndian
            withUnsafeBytes(of: &le) { d.append(contentsOf: $0) }
        }
        d.append(contentsOf: "RIFF".utf8)
        appendLE(chunkSize)
        d.append(contentsOf: "WAVE".utf8)
        d.append(contentsOf: "fmt ".utf8)
        appendLE(UInt32(16))       // PCM subchunk size
        appendLE(UInt16(1))        // PCM format
        appendLE(UInt16(1))        // Mono
        appendLE(sampleRate)
        appendLE(sampleRate * 2)   // ByteRate
        appendLE(UInt16(2))        // BlockAlign
        appendLE(UInt16(16))       // BitsPerSample
        d.append(contentsOf: "data".utf8)
        appendLE(dataSize)
        let twoPiF = 2.0 * Double.pi * 20.0 / Double(sampleRate)
        for i in 0..<Int(numSamples) {
            let sample = Int16((sin(twoPiF * Double(i)) * 720.0).rounded())
            appendLE(sample)
        }
        return d
    }()
}
