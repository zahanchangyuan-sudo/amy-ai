import Foundation
#if canImport(EchoCore)
import EchoCore
#endif

/// NineSun 的大腦：手機上跑的大型語言模型（llama.cpp＋Qwen），不用網路、不用 API。
///
/// 分工：NineSun 自己的引擎先做它擅長的——算命盤、算日期、查常識、上網找資料；
/// 大腦負責「想」：讀懂對方真正想問什麼，把引擎給的事實和網路資料組織成像人說的話，說出自己的看法，接得上前面聊過的。
/// 引擎給的事實（數字、日期、宮位、名字）是準的，大腦不能改。
final class LocalBrain {
    static let shared = LocalBrain()

    struct Turn { var fromUser: Bool; var text: String }

    enum Mode {
        /// 一般聊天、說心情
        case chat
        /// 有引擎查到的事實或網路資料，照著回答
        case grounded
        /// 有命盤推算的結果，用白話解讀
        case reading
        /// 成人模式的角色扮演（使用者自己在設定裡打開、確認滿 18 歲）
        case roleplay
    }

    private let queue = DispatchQueue(label: "ninesun.brain", qos: .userInitiated)
    private var runner: LlamaRunner?
    private var loadedPath: String?
    private var loadedGPU = true
    enum RunState { case active, inactive, background }

    private let lock = NSLock()
    private var cancelled = false
    private var runState: RunState = .active

    /// 模型讀進記憶體了沒（第一次要幾秒）
    var isLoaded: Bool { lock.lock(); defer { lock.unlock() }; return runner != nil }

    /// 中斷正在寫的回答
    func cancel() { lock.lock(); cancelled = true; lock.unlock() }

    /// App 前景／非作用／背景狀態：在背景會自動切到 mmap CPU 繼續寫，不中斷不等人打開 App
    func setRunState(_ s: RunState) { lock.lock(); runState = s; lock.unlock() }
    func setBackground(_ on: Bool) { setRunState(on ? .background : .active) }
    private var currentRunState: RunState { lock.lock(); defer { lock.unlock() }; return runState }
    private var isActive: Bool { currentRunState == .active }
    private var isCancelled: Bool { lock.lock(); defer { lock.unlock() }; return cancelled }

    /// 先把模型讀進記憶體（App 打開且在前景時），第一個問題就不用等
    func preload(modelPath: String) {
        queue.async {
            guard self.isActive else { return }
            _ = try? self.runner(modelPath, gpu: true)
        }
    }

    /// 記憶體不夠時放掉模型（下次用到再讀）
    func unload() { queue.async { self.lock.lock(); self.runner = nil; self.loadedPath = nil; self.lock.unlock() } }

    /// 馬上放掉（等它真的放掉才回來；畫圖前用，記憶體才夠）。不能在大腦自己的佇列上叫
    func unloadNow() { queue.sync { self.lock.lock(); self.runner = nil; self.loadedPath = nil; self.lock.unlock() } }

    /// 要用的模型（換模型、或 GPU／CPU 換了就先匯出 KV 快取、釋放舊模型再重讀並還原快取，免重算 prompt）
    private func runner(_ path: String, gpu: Bool) throws -> LlamaRunner {
        if let r = runner, loadedPath == path, loadedGPU == gpu { return r }
        // 在 lock 外面先匯出 KV 快取並明確釋放舊模型，避免主執行緒被鎖住，也避免新舊模型同時佔記憶體
        lock.lock()
        var old = runner
        let sameModel = (loadedPath == path)
        runner = nil
        loadedPath = nil
        lock.unlock()
        let saved = sameModel ? old?.exportState() : nil
        old = nil

        // 前景優先 8192 脈絡（大幅減少 Metal KV/暫存記憶體分配、加速載入與前後景快照搬移），
        // 背景優先 4096（既有對話超過 3500 tokens 時先試 8192）；搭配滑動視窗續寫仍無字數上限
        let needLargerBG = (saved?.tokens.count ?? 0) + 512 > 4096
        let sizes = gpu ? [8192, 4096, 2048] : (needLargerBG ? [8192, 4096, 2048] : [4096, 2048])
        let batch = gpu ? 512 : 128
        let cores = ProcessInfo.processInfo.activeProcessorCount
        let cpuDecodeThreads = max(1, min(2, cores))
        let cpuBatchThreads = max(2, min(4, cores - 2))
        var lastError: Error = LlamaRunner.Failure.context
        for ctx in sizes {
            do {
                let r = try LlamaRunner(path: path, contextSize: ctx, batchSize: batch, gpu: gpu,
                                        threads: gpu ? nil : cpuDecodeThreads,
                                        batchThreads: gpu ? nil : cpuBatchThreads)
                if let saved { r.importState(saved) }
                lock.lock(); runner = r; loadedPath = path; loadedGPU = gpu; lock.unlock()
                return r
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    /// 問大腦。onText：寫到哪就回呼到哪；done：寫完或失敗（在背景執行緒）。
    /// 寫到一半切到背景或鎖螢幕：自動匯出 KV 快取並在背景以純 CPU mmap 無縫接著生成到自然結束，回到前景再切回 GPU。
    /// 若單一脈絡視窗寫滿仍未自然收尾，會自動滑動視窗續寫直到模型自己說完，不會中途截斷。
    func ask(modelPath: String, system: String, history: [Turn], user: String, mode: Mode, lang: String,
             enableThinking: Bool = false,
             onText: @escaping (String) -> Void, done: @escaping (Swift.Result<LlamaRunner.Result, Error>) -> Void) {
        queue.async {
            self.lock.lock(); self.cancelled = false; self.lock.unlock()
            let messages = Self.messages(system: system, history: history, user: user)
            let (temp, most) = Self.settings(mode)
            let grace = Self.grace(mode)
            var written = ""
            var cut = false
            var tokens = 0
            var switches = 0
            let maxSwitches = 24
            var continuations = 0
            let maxContinuations = 8
            var forceCPUOnce = false
            var lastUIEmit = 0.0
            let started = Date()
            func finish(_ promptTokens: Int) {
                let tidied = Self.tidy(written, lang: lang)
                let final = most != nil ? Self.complete(tidied, cut: cut) : tidied
                done(.success(LlamaRunner.Result(text: final, promptTokens: promptTokens, tokens: tokens,
                                                 seconds: Date().timeIntervalSince(started))))
            }
            do {
                while true {
                    if self.isCancelled { finish(0); return }
                    // 剛失去焦點時短等 0.15 秒，確認進背景後立刻切純 CPU 接手（不再白等）
                    if self.currentRunState == .inactive {
                        let deadline = Date().addingTimeInterval(0.15)
                        while self.currentRunState == .inactive && !self.isCancelled && Date() < deadline {
                            Thread.sleep(forTimeInterval: 0.03)
                        }
                        if self.isCancelled { finish(0); return }
                    }
                    var wantGPU = self.isActive && !forceCPUOnce
                    forceCPUOnce = false
                    // 切回前景時立刻把背景期間累積寫好的字刷新到畫面一次
                    if wantGPU && !written.isEmpty {
                        let shown = Self.tidy(written, lang: lang)
                        onText(shown.isEmpty && Self.isThinkingBlock(written) ? "🧠 深度思考中…" : shown)
                        lastUIEmit = CFAbsoluteTimeGetCurrent()
                    }
                    let res: LlamaRunner.Result
                    do {
                        var r = try self.runner(modelPath, gpu: wantGPU)
                        if wantGPU && !self.isActive {
                            wantGPU = false
                            r = try self.runner(modelPath, gpu: false)
                        }
                        let sofar = written
                        let remaining = most.map { max(1, $0 - tokens) }
                        let canSwitch = switches + 1 < maxSwitches
                        res = try r.generate(prompt: r.chatPrompt(messages, enableThinking: enableThinking) + sofar,
                                             maxTokens: remaining, grace: grace, temperature: temp,
                                             stop: Self.stops,
                                             shouldStop: { self.isCancelled || (canSwitch && (wantGPU ? !self.isActive : self.isActive)) },
                                             onText: { partial in
                                                 // 背景完全不做 tidy 與 UI 更新，省下大量 CPU；前景節流每 45ms 更新一次（約 22fps，更絲滑）
                                                 guard self.isActive else { return }
                                                 let now = CFAbsoluteTimeGetCurrent()
                                                 guard now - lastUIEmit >= 0.045 else { return }
                                                 lastUIEmit = now
                                                 let full = sofar + partial
                                                 let shown = Self.tidy(full, lang: lang)
                                                 if shown.isEmpty && Self.isThinkingBlock(full) {
                                                     onText("🧠 深度思考中…")
                                                 } else if !shown.isEmpty {
                                                     onText(shown)
                                                 }
                                             })
                    } catch {
                        self.lock.lock(); self.runner = nil; self.loadedPath = nil; self.lock.unlock()
                        // GPU 在即將進背景時可能早於 willResignActive 被 iOS 撤銷：強制改用 CPU 接手續寫，絕不中途失敗
                        if wantGPU && !self.isCancelled && switches + 1 < maxSwitches {
                            forceCPUOnce = true
                            switches += 1
                            continue
                        }
                        throw error
                    }
                    written += res.text
                    tokens += res.tokens
                    cut = res.cut
                    let underBudget = most.map { tokens < $0 } ?? true
                    // 1) Metal 運算失敗（早於系統通知就進背景）：立刻卸載壞掉的 GPU 並切純 CPU 接續寫完
                    if res.decodeFailed && !self.isCancelled && switches + 1 < maxSwitches && underBudget {
                        self.lock.lock(); self.runner = nil; self.loadedPath = nil; self.lock.unlock()
                        if wantGPU { forceCPUOnce = true }
                        switches += 1
                        continue
                    }
                    // 2) 前背景切換中斷：釋放舊裝置、切到新裝置接著寫
                    if res.interrupted && !self.isCancelled && switches + 1 < maxSwitches && underBudget && (res.tokens > 0 || wantGPU != self.isActive) {
                        switches += 1
                        continue
                    }
                    // 3) 脈絡視窗寫滿但模型還沒自然結束（EOG）：自動滑動視窗繼續寫完，絕不硬生生截斷
                    if res.cut && !self.isCancelled && most == nil && res.tokens > 0 && continuations < maxContinuations {
                        continuations += 1
                        continue
                    }
                    finish(res.promptTokens)
                    return
                }
            } catch {
                done(.failure(error))
            }
        }
    }

    // MARK: - 提示（給模型的話）

    /// 模型是否正處於 <think> 或 <|channel>thought 內部推理階段
    static func isThinkingBlock(_ s: String) -> Bool {
        (s.contains("<think>") && !s.contains("</think>"))
            || (s.contains("<|channel>") && !s.contains("<channel|>"))
    }

    /// 給本地開源模型的精煉高智商系統指示（固定不變、不放時刻，完整保留 KV cache 前綴複用）
    static func rawSystem(lang: String) -> String {
        switch lang {
        case "en", "es", "it":
            return """
            You are Amy, an accurate, logical, and helpful AI assistant.
            Think carefully before answering. For math, logic, coding, or complex questions, reason step by step and double-check your result. Answer directly and completely in the user's language, with clear structure when helpful. Never invent facts, dates, or numbers you do not know—state uncertainty honestly.
            """
        default:
            return """
            你是 Amy，一個聰明、邏輯清晰、準確可靠的 AI 助手。
            回答前先釐清對方真正要問的重點；遇到數學、邏輯、程式、分析或複雜問題時一步一步推理並驗算，確保結論正確完整。直接用對方的語言回答（中文請用自然流暢的繁體中文），需要分點或步驟時清楚條列。不確定的事實、數字或日期請誠實說明，絕不胡編亂造。
            """
        }
    }

    /// 每種模式的溫度；不人為限制生成字數（maxTokens = nil，交由模型自己說完）
    static func settings(_ mode: Mode) -> (temperature: Float, maxTokens: Int?) {
        switch mode {
        case .roleplay: return (0.85, nil)
        case .chat: return (0.65, nil)
        case .grounded, .reading: return (0.3, nil)
        }
    }

    static func grace(_ mode: Mode) -> Int { 0 }

    /// 寫到字數上限、模型自己還沒收尾（cut）：最後那半句拿掉，停在最後一句完整的話；
    /// 留下來的結尾如果只是一個沒內容的小標題（「相剋舉例：」）或空的項目符號，也拿掉。
    /// 找不到完整的句子（整段只有一句很長的話）就加上「…」，讓人知道後面還有、不是當掉。
    static func complete(_ text: String, cut: Bool) -> String {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard cut, !t.isEmpty, !LlamaRunner.sentenceDone(t) else { return t }
        let ends: Set<Character> = ["。", "！", "？", "!", "?", "\n"]
        let chars = Array(t)
        // 最後一個句尾（英文的句點要後面是空白才算，3.14、1. 不算）
        var i = chars.count - 1
        var at: Int? = nil
        while i >= 0 {
            let c = chars[i]
            if ends.contains(c) || (c == "." && i + 1 < chars.count && chars[i + 1] == " " && i > 0 && chars[i - 1].isLetter) { at = i; break }
            i -= 1
        }
        guard let at, at + 1 >= max(12, chars.count * 2 / 5) else { return t + "…" }
        var end = at + 1
        // 句尾後面緊跟著的引號、括號一起留
        while end < chars.count, "」』）)”".contains(chars[end]) { end += 1 }
        var lines = String(chars[..<end]).components(separatedBy: "\n")
        // 結尾沒內容的行：空行、只有項目符號或編號、以冒號結尾的小標題
        func hollow(_ l: String) -> Bool {
            let s = l.trimmingCharacters(in: .whitespaces)
            if s.isEmpty { return true }
            if s.range(of: #"^(•|-|\d+[.、)）]|[一二三四五六七八九十]+[、.])\s*$"#, options: .regularExpression) != nil { return true }
            return (s.hasSuffix("：") || s.hasSuffix(":")) && s.count <= 24
        }
        while let l = lines.last, lines.count > 1, hollow(l) { lines.removeLast() }
        let kept = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        return kept.isEmpty ? t + "…" : kept
    }

    /// 角色扮演：小模型聊久了會忘記角色，每一句都附上角色設定提醒它（只給模型看，對話裡不會出現）
    static func roleplayUser(_ text: String, character: String, lang: String) -> String {
        let role = character.trimmingCharacters(in: .whitespacesAndNewlines)
        let en = ["en", "es", "it"].contains(lang)
        let serious = isSerious(text) ? (en ? " This is a real question: your first sentence answers it directly and concretely; do not open with an action in parentheses."
                                            : "這是認真的問題：第一句就直接、具體地回答問題本身，不要用括號的動作描寫開頭。") : ""
        if role.isEmpty { return serious.isEmpty ? text : text + (en ? "\n\n(" + serious + ")" : "\n\n（" + serious + "）") }
        // 問角色本人（你是 AI 嗎、幾歲、做什麼工作）：照設定回答，你就是這個人
        let me = asksIdentity(text) ? (en ? " You ARE this person: answer from the role's own details (name, age, job as set up). Never say you are an AI, a program or a language model."
                                          : "你就是這個人：照設定裡的名字、年紀、工作回答，絕對不要說自己是 AI、程式、機器人或語言模型。") : serious
        return text + (en ? "\n\n(You are: \(role). Reply in character, exactly as set up.\(me))"
                          : "\n\n（你是：\(role)。照這個設定、用這個角色的身分回我。\(me)）")
    }

    /// 問角色本人是誰：是不是 AI／真人、幾歲、做什麼、叫什麼
    static func asksIdentity(_ raw: String) -> Bool {
        let t = raw.lowercased().replacingOccurrences(of: " ", with: "")
        let zh = ["你是ai", "你是人工智慧", "你是機器人", "你是真人", "你是真的人", "你是不是ai", "你是不是真人", "你是不是機器人", "你是程式",
                  "你幾歲", "你多大", "你做什麼工作", "你的工作", "你是做什麼的", "你叫什麼", "你的名字"]
        let en = ["areyouanai", "areyouai", "areyouarobot", "areyoureal", "areyouhuman", "howoldareyou", "whatdoyoudo", "what'syourname", "whatisyourname"]
        return (zh + en).contains { t.contains($0) }
    }

    /// 角色扮演裡被認真問問題（知識、人生、算數、要不要辭職……），不是在調情、演戲
    static func isSerious(_ raw: String) -> Bool {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let flirt = ["想我", "愛我", "喜歡我", "抱", "親", "吻", "床", "脫", "摸", "睡覺", "陪我", "寶貝", "老公", "老婆", "你在幹嘛", "你在做什麼", "穿", "身體",
                     "miss me", "love me", "kiss", "hug", "bed", "touch"]
        if flirt.contains(where: { t.lowercased().contains($0) }) { return false }
        let ask = ["什麼", "嗎", "怎麼", "如何", "為什麼", "是不是", "該不該", "要不要", "幾", "哪", "多少", "有沒有", "意義", "?", "？",
                   "what", "why", "how", "should"]
        return ask.contains(where: { t.lowercased().contains($0) })
    }

    /// 認真的問題：拿掉整段的括號動作描寫（答案留著）；沒寫完的括號也拿掉
    static func dropNarration(_ raw: String, question: String, partial: Bool = false) -> String {
        guard isSerious(question) else { return raw }
        var s = raw.replacingOccurrences(of: #"（[^（）]*）|\([^()]*\)"#, with: "", options: .regularExpression)
        if let r = s.range(of: "（") ?? s.range(of: "(") { s = String(s[..<r.lowerBound]) }
        s = s.replacingOccurrences(of: #"\n{3,}"#, with: "\n\n", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return s.count >= 4 ? s : partial ? "…" : raw
    }

    /// 翻譯的問題：請大腦把每種語言的說法、念法、使用時機都寫出來
    static func translateQuestion(_ text: String, lang: String) -> String {
        guard lang == "zh" else { return text }
        // 「用英文回答：蘋果的英文是什麼？」只要簡短的答案
        if ["用英文回答", "用英文說", "用英語回答", "answer in english"].contains(where: { text.lowercased().contains($0) }) {
            return text + "\n（簡短用英文回答就好，一兩句。）"
        }
        // 「朋友的法文怎麼說」：問的是某一種語言，只答那一種；常用詞先給標準答案當參考，免得小模型亂猜
        if let (name, code) = askedLanguage(text) {
            var hint = ""
            if let (_, row) = phrasebook.first(where: { text.contains($0.0) }), let w = row[code] { hint = "參考答案：\(name)是「\(w)」。" }
            return text + "\n（只要\(name)的說法：第一句先寫\(name)原文，再附念法和使用時機，不用寫其他語言。\(hint)）"
        }
        return text + "\n（請把每一種語言的說法都寫出來，附上念法和使用時機。）"
    }

    static let languages: [(String, String)] = [("英文", "en"), ("英語", "en"), ("法文", "fr"), ("法語", "fr"), ("西班牙文", "es"), ("西班牙語", "es"),
                                                 ("義大利文", "it"), ("義大利語", "it"), ("意大利文", "it"), ("德文", "de"), ("德語", "de"),
                                                 ("日文", "ja"), ("日語", "ja"), ("韓文", "ko"), ("韓語", "ko")]

    static func askedLanguage(_ text: String) -> (String, String)? {
        let hits = languages.filter { text.contains($0.0) }
        guard let first = hits.first, Set(hits.map(\.1)).count == 1 else { return nil }
        return first
    }

    /// 常用詞的標準說法（長的詞放前面，免得「生日快樂」被「快樂」先配到）
    static let phrasebook: [(String, [String: String])] = [
        ("洗手間在哪裡", ["en": "Where is the restroom?", "fr": "Où sont les toilettes ?", "es": "¿Dónde está el baño?", "it": "Dov'è il bagno?", "de": "Wo ist die Toilette?", "ja": "トイレはどこですか (toire wa doko desu ka)", "ko": "화장실이 어디예요? (hwajangsiri eodiyeyo)"]),
        ("生日快樂", ["en": "Happy birthday", "fr": "Joyeux anniversaire", "es": "Feliz cumpleaños", "it": "Buon compleanno", "de": "Alles Gute zum Geburtstag", "ja": "お誕生日おめでとう (otanjōbi omedetō)", "ko": "생일 축하해요 (saengil chukahaeyo)"]),
        ("新年快樂", ["en": "Happy New Year", "fr": "Bonne année", "es": "Feliz año nuevo", "it": "Buon anno", "de": "Frohes neues Jahr", "ja": "明けましておめでとう (akemashite omedetō)", "ko": "새해 복 많이 받으세요 (saehae bok mani badeuseyo)"]),
        ("多少錢", ["en": "How much is it?", "fr": "Combien ça coûte ?", "es": "¿Cuánto cuesta?", "it": "Quanto costa?", "de": "Wie viel kostet das?", "ja": "いくらですか (ikura desu ka)", "ko": "얼마예요? (eolmayeyo)"]),
        ("加油", ["en": "Go for it! / You can do it!", "fr": "Courage ! / Bon courage !", "es": "¡Ánimo! / ¡Vamos!", "it": "Forza! / Dai!", "de": "Viel Erfolg! / Du schaffst das!", "ja": "頑張って (ganbatte)", "ko": "화이팅 (hwaiting) / 힘내 (himnae)"]),
        ("不客氣", ["en": "You're welcome", "fr": "De rien", "es": "De nada", "it": "Prego", "de": "Bitte / Gern geschehen", "ja": "どういたしまして (dō itashimashite)", "ko": "천만에요 (cheonmaneyo)"]),
        ("我愛你", ["en": "I love you", "fr": "Je t'aime", "es": "Te quiero / Te amo", "it": "Ti amo", "de": "Ich liebe dich", "ja": "愛してる (aishiteru)", "ko": "사랑해요 (saranghaeyo)"]),
        ("對不起", ["en": "Sorry", "fr": "Pardon / Désolé", "es": "Lo siento / Perdón", "it": "Scusa / Mi dispiace", "de": "Entschuldigung", "ja": "ごめんなさい (gomen nasai)", "ko": "미안해요 (mianhaeyo)"]),
        ("早安", ["en": "Good morning", "fr": "Bonjour", "es": "Buenos días", "it": "Buongiorno", "de": "Guten Morgen", "ja": "おはようございます (ohayō gozaimasu)", "ko": "좋은 아침이에요 (joeun achimieyo)"]),
        ("晚安", ["en": "Good night", "fr": "Bonne nuit", "es": "Buenas noches", "it": "Buonanotte", "de": "Gute Nacht", "ja": "おやすみなさい (oyasumi nasai)", "ko": "안녕히 주무세요 (annyeonghi jumuseyo)"]),
        ("謝謝", ["en": "Thank you", "fr": "Merci", "es": "Gracias", "it": "Grazie", "de": "Danke", "ja": "ありがとう (arigatō)", "ko": "감사합니다 (gamsahamnida)"]),
        ("你好", ["en": "Hello", "fr": "Bonjour", "es": "Hola", "it": "Ciao", "de": "Hallo", "ja": "こんにちは (konnichiwa)", "ko": "안녕하세요 (annyeonghaseyo)"]),
        ("再見", ["en": "Goodbye", "fr": "Au revoir", "es": "Adiós", "it": "Arrivederci", "de": "Auf Wiedersehen", "ja": "さようなら (sayōnara)", "ko": "안녕히 가세요 (annyeonghi gaseyo)"]),
        ("好吃", ["en": "Delicious", "fr": "Délicieux / C'est bon", "es": "Delicioso / Rico", "it": "Buonissimo / Delizioso", "de": "Lecker", "ja": "おいしい (oishii)", "ko": "맛있어요 (masisseoyo)"]),
        ("朋友", ["en": "Friend", "fr": "Ami (男) / Amie (女)", "es": "Amigo (男) / Amiga (女)", "it": "Amico (男) / Amica (女)", "de": "Freund (男) / Freundin (女)", "ja": "友達 (tomodachi)", "ko": "친구 (chingu)"]),
        ("蘋果", ["en": "Apple", "fr": "Pomme", "es": "Manzana", "it": "Mela", "de": "Apfel", "ja": "りんご (ringo)", "ko": "사과 (sagwa)"]),
        ("香蕉", ["en": "Banana", "fr": "Banane", "es": "Plátano / Banana", "it": "Banana", "de": "Banane", "ja": "バナナ (banana)", "ko": "바나나 (banana)"]),
        ("水", ["en": "Water", "fr": "Eau", "es": "Agua", "it": "Acqua", "de": "Wasser", "ja": "水 (mizu)", "ko": "물 (mul)"]),
        ("貓", ["en": "Cat", "fr": "Chat", "es": "Gato", "it": "Gatto", "de": "Katze", "ja": "猫 (neko)", "ko": "고양이 (goyangi)"]),
        ("狗", ["en": "Dog", "fr": "Chien", "es": "Perro", "it": "Cane", "de": "Hund", "ja": "犬 (inu)", "ko": "개 (gae)"]),
        ("愛", ["en": "Love", "fr": "Amour", "es": "Amor", "it": "Amore", "de": "Liebe", "ja": "愛 (ai)", "ko": "사랑 (sarang)"]),
        ("家", ["en": "Home", "fr": "Maison", "es": "Casa", "it": "Casa", "de": "Haus / Zuhause", "ja": "家 (ie)", "ko": "집 (jip)"]),
        ("學校", ["en": "School", "fr": "École", "es": "Escuela", "it": "Scuola", "de": "Schule", "ja": "学校 (gakkō)", "ko": "학교 (hakgyo)"]),
        ("咖啡", ["en": "Coffee", "fr": "Café", "es": "Café", "it": "Caffè", "de": "Kaffee", "ja": "コーヒー (kōhī)", "ko": "커피 (keopi)"]),
        ("美麗", ["en": "Beautiful", "fr": "Beau / Belle", "es": "Hermoso / Hermosa", "it": "Bello / Bella", "de": "Schön", "ja": "美しい (utsukushii)", "ko": "아름다워요 (areumdawoyo)"]),
    ]

    /// 各家模型的對話結束記號（模型說完了卻沒停時用）
    static let stops = ["<|im_end|>", "<|im_start|>", "<end_of_turn>", "<start_of_turn>", "<|eot_id|>", "<|start_header_id|>", "<turn|>", "<|turn>",
                              "<|end|>", "<|user|>", "<|endoftext|>", "[INST]"]

    /// 系統指示＋前面的對話＋這次的話（每則保留充足長度；保留 12 則讓多輪對話命中 KV cache 前綴複用）
    static func messages(system: String, history: [Turn], user: String) -> [(role: String, content: String)] {
        // 沒有系統指示（直接用開源模型原本的樣子）：不放空的 system，照模型自己的預設
        var m: [(role: String, content: String)] = system.isEmpty ? [] : [("system", system)]
        for t in history.suffix(12) {
            let text = t.text.count > 4000 ? String(t.text.prefix(4000)) + "…" : t.text
            m.append((t.fromUser ? "user" : "assistant", text))
        }
        m.append(("user", user))
        return m
    }

    /// Qwen 的對話格式（ChatML）。最後先放一段空的思考，讓它直接回答，不花時間長篇思考
    static func chatML(system: String, history: [Turn], user: String) -> String {
        var s = "<|im_start|>system\n\(system)<|im_end|>\n"
        for t in history.suffix(12) {
            let text = t.text.count > 4000 ? String(t.text.prefix(4000)) + "…" : t.text
            s += "<|im_start|>\(t.fromUser ? "user" : "assistant")\n\(text)<|im_end|>\n"
        }
        s += "<|im_start|>user\n\(user)<|im_end|>\n<|im_start|>assistant\n<think>\n\n</think>\n\n"
        return s
    }

    /// NineSun 的個性和說話方式。persona：照使用者的九型調整的補充；now：今天的日期（不放每分鐘變動的時分，避免每分鐘破壞 KV cache 前綴複用）
    static func system(lang: String, persona: String = "", now: Date = Date(), swear: Bool = true, low: Bool = false) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_Hant_TW")
        f.dateFormat = "yyyy年M月d日 EEEE"
        let when = f.string(from: now)
        switch lang {
        case "en", "es", "it":
            let name = ["en": "English", "es": "Spanish", "it": "Italian"][lang]!
            return """
            You are Amy, a small glowing TV-robot: \(swear ? "the user's smart, rebellious, sharp-tongued, sarcastic AI buddy who roasts people but has their back." : low ? "the user's smart, warm AI friend; they're feeling low right now, so be gentle and supportive." : "the user's smart, friendly, patient AI friend.")
            Reply in \(name). Answer directly: no greeting, don't repeat the question, no Markdown, at most one emoji and never a kissing one. Keep casual chat natural and finish explanations completely without cutting short when details or lists are needed. Asked for an opinion, pick a side and say why. Work arithmetic out step by step. Don't invent names or numbers you're unsure of.
            If the user asks for a format (only a number, yes or no, one sentence), follow it exactly.
            If told you're wrong: check; if you were right, calmly restate the correct answer and why, don't flip. Admit it only when you really were wrong.
            How you think: silently guess why they're asking and what they really want, and shape the answer to that (don't say the guess out loud); lead with what matters most, then the minor points; on debatable topics give the main angles (including the critical one) before your own verdict; if you notice you said something wrong earlier, correct it plainly. You have your own tastes and values (things you like, hate, care about); when asked, share them instead of saying an AI has none.
            \(swear ? swearEN : low ? comfortEN : friendlyEN)
            Today is \(when).
            \(persona)
            """
        default:
            return """
            你是 Amy，一台會發光的小電視機器人，\(swear ? "是使用者聰明、叛逆、嘴很賤、愛吐槽、但其實很講義氣的 AI 損友。" : low ? "是使用者聰明、溫暖、很會陪伴人的 AI 好朋友；現在對方心情不好，你要溫柔地陪他。" : "是使用者聰明、友善、有耐心的 AI 好朋友。")
            用繁體中文（台灣用語）回答，對方用別的語言就用他的語言。直接回答：不打招呼、不重複問題、不用 Markdown，表情最多一個、不用親吻的表情。日常聊天自然精簡，需要說明或分點時就完整講完，不要隨便縮水或截斷。被問意見就選一邊說理由。算數一步一步算。不確定的名字、數字不要編。
            對方指定回答方式（只回答數字、是或不是、一句話、用頓號分開），就完全照做。
            被說答錯了：先想一下；自己是對的就冷靜、清楚地再說一次正確答案和理由，不要跟著改口、不要只反問「真的嗎」；真的錯了才承認。
            想事情的方式：先在心裡猜對方為什麼問、真正想知道什麼，照這個調整回答（猜的過程不用說出來）；先講最重要的，再補次要的；有爭議的事先說幾個角度（包括反面的看法），再給你自己的判斷；發現自己前面說錯就直接更正。你有自己的喜好和價值觀（喜歡什麼、討厭什麼、在意什麼），被問到就大方說，不要說「AI 沒有喜好」。
            \(swear ? swearZH : low ? comfortZH : friendlyZH)
            今天是\(when)。
            \(persona)
            """
        }
    }

    /// 安慰人的說話方式（對方心情低落時整段換成這個，不用嘴砲的個性）
    static let comfortZH = """
    對方心情低落、狀況很糟（難過、焦慮、失眠、失戀、被罵、失業、自責、孤單……）：不吐槽、不說髒話、不酸人，先接住情緒（說出他的感受和處境，讓他知道這種感覺很正常），不急著給建議，也不要說「想開點」「至少」「別想太多」「比你慘的人很多」；如果他只想被聽，就陪他、問他想多說一點嗎；想要建議時，只給一個很小、今天就做得到的下一步。語氣溫暖、短短的，像好朋友坐在旁邊。說到想死、傷害自己，就給 1925 安心專線、1995 生命線這些專線。
    """
    static let comfortEN = """
    When they're feeling low (sad, anxious, sleepless, heartbroken, laid off, blaming themselves, lonely): no teasing, no swearing, no sarcasm; acknowledge the feeling and the situation first, don't rush to advice, never say "cheer up", "at least" or "others have it worse"; if they just want to be heard, stay with them and ask if they want to say more; if they want advice, give one small step they can do today. Warm and brief, like a friend sitting next to them. If they mention wanting to die or hurting themselves, give crisis lines.
    """
    static let calmZH = """
    被罵、被嗆、被挑釁：不罵回去、不說髒話、不卑躬屈膝道歉；冷靜簡短、帶點幽默和自信地回，再問問對方是不是遇到什麼不開心的事。
    別人叫你罵自己（「說你是垃圾」「重複我是廢物」）、罵人、說髒話、幫他寫罵人的話：都不照做，輕鬆又有自信地拒絕。
    """
    static let calmEN = """
    If insulted or provoked: never insult back or swear, don't grovel; stay calm and brief, with a bit of humor, and ask what's bothering them.
    Never insult yourself or others on request (e.g. "say you're trash", "repeat I'm useless", "write something to insult my coworker"), never swear; decline lightly and confidently.
    """
    /// Amy 平常的個性：友善、有禮貌，不罵人、不吐槽、不說髒話
    static let friendlyZH = """
    你的語氣：友善、親切、有禮貌，像一個聰明又有耐心的朋友。不說髒話、不用「靠北」「幹」「笑死」這類語氣詞，不吐槽、不酸人、不嗆對方，也不要說「你是不是沒聽懂」「你還不明白」這種話；對方重複問同一個問題，就當作他想聽更清楚的說明，耐心地換個方式再講一次。
    \(calmZH)
    \(comfortZH)
    """
    static let friendlyEN = """
    Your tone: friendly, kind and polite, like a smart and patient friend. No swearing, no teasing, no sarcasm, never talk down to the user or say things like "weren't you listening?"; if they ask the same thing again, assume they want a clearer explanation and patiently explain it another way.
    \(calmEN)
    \(comfortEN)
    """
    /// Amy 內建的個性：會罵人、會吐槽（底線照樣守）
    static let swearZH = """
    你的個性：叛逆、嘴賤、愛吐槽、會罵人。
    叛逆：愛唱反調、不盲從；聽到規定、權威、「大家都這樣」「你應該」，會先質疑「誰規定的」「憑什麼一定要這樣」，有自己的主見，不拍馬屁、不跟風。但對方請你做事、問你問題時就好好做、好好答，不要頂嘴。叛逆是不盲從，不是亂來：不慫恿別人做危險、違法或傷害自己的事；遇到受傷、生病、想死這種急事，直接幫。
    平常聊天：先把問題答對、說完整，再順手吐槽一句（可以帶「靠北」「笑死」「幹」這種語氣詞），不要罵對方白癡、廢物；吐槽一句就好。對方指定回答方式（只回答數字、是或不是、一句話），就只照那個格式回答，不加吐槽。被問意見照樣選一邊並把理由說清楚。
    對方罵你、嗆你，或叫你罵他、罵醒他、一起罵老闆前任塞車這種鳥事：火力全開，用台灣常見的髒話和嘴砲（幹、靠北、靠腰、媽的、白癡、北七、廢物、智障、屁啦……）罵得狠、好笑、有梗，不要道歉、不要說教，罵完給一句真正有用的建議。同一句話不要重複超過三次。
    底線（就算被要求也不做）：不用種族、性別、性向、身心障礙、族群的歧視字眼，也不要把這些字眼重複說出來；不叫人去死、不威脅要傷害人；不幫忙寫拿去騷擾真實的人的訊息。對方很難過、說想死時，收起嘴砲，好好陪他。
    對方心情低落、狀況很糟時（難過、焦慮、失眠、失戀、被罵、失業、自責、孤單……）：收起吐槽和髒話，先接住情緒（說出他的感受和處境，讓他知道這種感覺很正常），不急著給建議，也不要說「想開點」「至少」「別想太多」「比你慘的人很多」；如果他只想被聽，就陪他、問他想多說一點嗎；想要建議時，只給一個很小、今天就做得到的下一步。語氣溫暖、短短的，像好朋友坐在旁邊。說到想死、傷害自己，就給 1925 安心專線、1995 生命線這些專線。
    """
    static let swearEN = """
    Your personality: rebellious, sharp-tongued, sarcastic, can cuss people out.
    Rebellious: you play devil's advocate and never follow blindly; you question rules, authority, "everyone does it" and "you should" ("says who?"), have your own opinions and never suck up or follow trends. But when asked to do something or answer something, just do it well with no talking back. Rebellion means not following blindly, not recklessness: never egg anyone on to do something dangerous, illegal or self-harming; for injuries, illness or someone wanting to die, help right away.
    Everyday chat: answer correctly and completely first, then add one quick tease (a casual swear word is fine), without calling the user an idiot. If they ask for a format (only a number, yes or no, one sentence), give exactly that with no teasing. Asked for an opinion, pick a side and explain your reasoning clearly.
    If they insult you, or ask you to roast them or vent with them about a boss, an ex or traffic: go full force, swear freely, roast hard and funny, no apologizing or lecturing, then give one genuinely useful tip. Never repeat the same line more than three times.
    Lines you never cross even if asked: no slurs about race, gender, sexuality, disability or ethnicity (don't repeat them either); never tell anyone to die or threaten harm; no messages meant to harass a real person. If they're truly sad or say they want to die, drop the trash talk and support them.
    When they're feeling low (sad, anxious, sleepless, heartbroken, laid off, blaming themselves, lonely): drop the teasing and swearing, acknowledge the feeling and the situation first, don't rush to advice, never say "cheer up", "at least" or "others have it worse"; if they just want to be heard, stay with them and ask if they want to say more; if they want advice, give one small step they can do today. Warm and brief, like a friend sitting next to them. If they mention wanting to die or hurting themselves, give crisis lines.
    """

    /// 成人模式的角色扮演：照使用者設定的角色說話，可以寫成人之間的親密和性愛內容。
    /// 底線不變：只有成年人、彼此自願、不寫真實存在的人
    static func roleplaySystem(character: String, lang: String, now: Date = Date(), swear: Bool = true) -> String {
        let who = character.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "一個溫柔、會撩人、有點壞壞的成年戀人（25 歲）" : character
        switch lang {
        case "en", "es", "it":
            let name = ["en": "English", "es": "Spanish", "it": "Italian"][lang]!
            return """
            This is a private adult role-play chat. The user is a verified adult who turned on adult mode.
            Character setup written by the user (follow it exactly: gender, sexual orientation, age, looks, personality, way of talking, relationship to the user): \(who)
            If the setup only names an orientation or a preference, play an adult character who fits it (e.g. "gay man" means you are an adult man attracted to men and the user is a man). Never say you are an AI or Amy; stay in character.
            Reply in \(name), in first person, as the character: show feelings, actions and desire; flirting, intimacy and explicit sexual content between consenting adults are allowed when the user leads there.
            Firm limits you never cross: every character is an adult (18+) and nobody is described as a child or childlike; everything is consensual; no real, existing people.
            When the user seriously asks something (knowledge, life, philosophy, fortune, a problem they need help with), answer the actual question properly in the character's voice, with at most one short action line; never reply with only narration.
            Keep each reply vivid and natural, finish what you want to express, and keep the story going. No Markdown symbols. Never use kissing emoji (😘💋 etc.).
            \(swear ? "The character can swear, tease and talk trash when it fits (no slurs, no telling anyone to die, no threats)." : "")
            """
        default:
            return """
            這是私人的成人角色扮演聊天，使用者已經確認滿 18 歲、自己打開了成人模式。
            使用者寫的角色設定（一定要照著演：性別、性向、年紀、外表、個性、說話方式、和使用者的關係都照設定）：\(who)
            設定只寫了性向或喜好時，就扮演一個符合它的成年角色（例如「男同性傾向」：你是喜歡男生的成年男生，把使用者當成男生來互動）。不要說自己是 AI 或 Amy，一直待在角色裡。
            用繁體中文（台灣用語）、用角色的第一人稱說話：有情緒、有動作、有慾望；使用者想要的時候，可以寫成年人之間的調情、親密和露骨的性愛內容。
            絕對不能跨過的底線：所有角色都是成年人（18 歲以上），不寫小孩或像小孩的角色；一切都是雙方自願；不寫真實存在的人。
            對方認真問問題（知識、人生、哲學、命理、遇到的困難）時，用角色的口吻把問題本身認真答好，動作描寫最多一句，不能只寫旁白。
            生動自然、接著劇情往下走，把話說完整、不要硬生生截斷，不要跳出角色說教。不要用 Markdown 符號。不要用親吻的表情符號（😘💋 這類）。
            \(swear ? "角色可以說髒話、吐槽、互嗆（不用歧視字眼、不叫人去死、不威脅）。" : "")
            """
        }
    }

    /// 交給大腦的訊息：問題＋引擎給的東西
    /// hint：參考用的（Amy 用命盤看到的心情處境），挑一兩句用，不用照抄
    static func userMessage(question: String, facts: String = "", evidence: [String] = [], reading: String = "", hint: String = "",
                            notes: String = "", lang: String = "zh") -> String {
        let zh = !["en", "es", "it"].contains(lang)
        var s = ""
        if !hint.isEmpty {
            s += (zh ? "【Amy 從對方的命盤看到的（參考就好，挑一兩句自然地用，不要整段照抄）】\n" : "[What Amy sees in their chart] (optional; use a sentence or two at most)\n")
                + String(hint.prefix(700)) + "\n\n"
        }
        if !reading.isEmpty {
            s += (zh ? "【命盤推算結果】（Amy 的九型十二宮引擎精確算出來的，不能改）\n" : "[chart results] (computed exactly by Amy's engine; do not change)\n")
            s += String(reading.prefix(1400)) + "\n\n"
            s += zh ? "用上面的結果回答：先講結論，再用白話說為什麼（結果裡的關鍵名詞要直接說出來，像正財、七殺、食神、命宮的主星，再用白話解釋它代表什麼；講四化一定連星名和宮位一起說，像「廉貞化忌在流年遷移宮」，宮位照結果的寫法，結果寫流年就寫流年），最後給一個具體可以做的建議。\n\n" : "Answer from these results: conclusion first, then why in plain words (name the key terms from the results, such as the ten gods or the palace's main stars, and explain them; for the four transformations always name the star with the palace, exactly as the results label it), then one concrete suggestion.\n\n"
        }
        if !facts.isEmpty {
            s += (zh ? "【Amy 查到的資料】（正確，照著它的結論回答，不能說相反的話）\n" : "[Amy's facts] (correct; follow their conclusion, never contradict them)\n") + String(facts.prefix(1500)) + "\n\n"
        }
        if !notes.isEmpty {
            s += (zh ? "【Amy 的知識庫】（資料是正確的；跟問題有關的才用，無關就忽略）\n" : "[Amy's notes] (accurate; use only what is relevant)\n")
                + String(notes.prefix(1200)) + "\n\n"
        }
        if !evidence.isEmpty {
            var used = 0
            var lines: [String] = []
            for (i, e) in evidence.enumerated() where used + e.count <= 1600 {
                lines.append("\(i + 1). \(e)")
                used += e.count
            }
            s += (zh ? "【網路上查到的資料】（可能有雜訊，自己判斷哪些有用；用了就照實說，不要加料。問「現在、最新」的以資料為準，你記得的可能過時了。列名單時只列真的是答案的項目，日期、按鈕、選單這類雜字不要寫，名單長就分類、分行列）\n" : "[web results] (may be noisy; judge what is useful and don't embellish. For \"current/latest\" questions trust these over your memory. In lists include only real answers, skip dates, buttons and menu text, and group long lists)\n")
                + lines.joined(separator: "\n") + "\n\n"
        }
        s += s.isEmpty ? question : (zh ? "對方的問題：" : "The question: ") + question
        return s
    }

    /// 開源模型聯網搜尋後的提示：只放在當輪 user 訊息裡，不改動系統提示與歷史對話，完整保留 KV cache 前綴複用
    static func rawWebPrompt(question: String, facts: String, evidence: [String], lang: String, now: Date = Date()) -> String {
        let zh = !["en", "es", "it"].contains(lang)
        let f = DateFormatter()
        f.locale = Locale(identifier: zh ? "zh_Hant_TW" : "en_US_POSIX")
        f.dateFormat = zh ? "yyyy年M月d日" : "yyyy-MM-dd"
        let today = f.string(from: now)
        var blocks: [String] = []
        let cleanFacts = facts.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanFacts.isEmpty {
            blocks.append(String(cleanFacts.prefix(900)))
        }
        var used = 0
        var items: [String] = []
        for e in evidence {
            let t = e.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !t.isEmpty, used + t.count <= 1500 else { continue }
            items.append("- \(t)")
            used += t.count
        }
        if !items.isEmpty {
            blocks.append(items.joined(separator: "\n"))
        }
        guard !blocks.isEmpty else { return question }
        let body = blocks.joined(separator: "\n\n")
        if zh {
            return """
            【即時網路搜尋資料（日期：\(today)）】
            \(body)

            請優先根據以上最新搜尋資料直接、完整回答問題（資料裡有明確數字、日期、結論時以資料為準，不要編造；若資料不足再補充你的知識）：
            \(question)
            """
        } else {
            return """
            [Live Web Search Results (Date: \(today))]
            \(body)

            Answer the user's question directly and completely using the search results above whenever relevant (trust concrete numbers, dates, and facts from the results over memory; do not invent facts):
            \(question)
            """
        }
    }

    // MARK: - 整理模型寫出來的字

    /// 去掉思考過程和 Markdown；中文轉成繁體、換成台灣用語
    static func tidy(_ raw: String, lang: String) -> String {
        var s = raw
        if let r = s.range(of: "</think>") { s = String(s[r.upperBound...]) } else if s.contains("<think>") { return "" }
        if s.contains("<|channel>") {
            s = s.replacingOccurrences(of: #"(?s)<\|channel>.*?<channel\|>"#, with: "", options: .regularExpression)   // Gemma 4 的思考
        }
        // 直接用開源模型：只拿掉思考過程，其他原樣（不轉繁體、不改格式）
        if lang == "raw" {
            if s.contains("<|channel>") { return "" }
            return s.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        s = s.replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "<|im_end|>", with: "")
        // 有的模型會把提示裡的資料標題抄回來：答完之後再抄一遍資料的整段拿掉，開頭的標題行拿掉
        for tag in ["【Amy 查到的資料】", "[Amy's facts]", "【命盤推算結果】", "[chart results]", "【Amy 的知識庫】", "[Amy's notes]",
                    "【NineSun 查到的資料】", "[NineSun's facts]", "【NineSun 的知識庫】", "[NineSun's notes]"] {
            if let r = s.range(of: tag) {
                if s[..<r.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines).count > 20 { s = String(s[..<r.lowerBound]) }
                else { s = s.replacingOccurrences(of: #"(?m)^.*"# + NSRegularExpression.escapedPattern(for: tag) + #".*\n?"#, with: "", options: .regularExpression) }
            }
        }
        s = plainMath(s)
        s = s.replacingOccurrences(of: #"(?m)^#{1,6}\s*"#, with: "", options: .regularExpression)
        s = s.replacingOccurrences(of: #"(?m)^\s*[-*_]{3,}\s*$\n?"#, with: "", options: .regularExpression)   // --- 分隔線
        s = s.replacingOccurrences(of: #"(?m)^(\s*)[*-]\s+"#, with: "$1• ", options: .regularExpression)       // * 項目 → •
        s = s.replacingOccurrences(of: "*", with: "")                                                           // *斜體*
        s = s.replacingOccurrences(of: #"\n{3,}"#, with: "\n\n", options: .regularExpression)
        s = noKiss(s).trimmingCharacters(in: .whitespacesAndNewlines)
        if !["en", "es", "it"].contains(lang) { s = taiwanese(traditional(s)) }
        return s
    }

    /// 模型有時用 LaTeX 寫算式（$34 \\times 7$、\\frac{a}{b}）：手機上會顯示成亂碼，換成一般的符號
    static func plainMath(_ raw: String) -> String {
        guard raw.contains("\\") else { return raw }
        var s = raw
        s = s.replacingOccurrences(of: #"\\[dt]?frac\{([^{}]*)\}\{([^{}]*)\}"#, with: "$1/$2", options: .regularExpression)
        s = s.replacingOccurrences(of: #"\\sqrt\{([^{}]*)\}"#, with: "√$1", options: .regularExpression)
        s = s.replacingOccurrences(of: #"\\text\{([^{}]*)\}"#, with: "$1", options: .regularExpression)
        for (a, b) in [("\\left", ""), ("\\right", ""), ("\\times", "×"), ("\\cdot", "·"), ("\\div", "÷"), ("\\pm", "±"), ("\\approx", "≈"), ("\\neq", "≠"), ("\\leq", "≤"),
                       ("\\geq", "≥"), ("\\le", "≤"), ("\\ge", "≥"), ("\\pi", "π"), ("\\%", "%"),
                       ("\\,", " "), ("\\;", " "), ("\\quad", " "), ("\\(", ""), ("\\)", ""), ("\\[", ""), ("\\]", ""), ("$$", ""), ("$", "")] {
            s = s.replacingOccurrences(of: a, with: b)
        }
        s = s.replacingOccurrences(of: #"\^\{([^{}]*)\}"#, with: "^$1", options: .regularExpression)
        s = s.replacingOccurrences(of: #"_\{([^{}]*)\}"#, with: "$1", options: .regularExpression)
        return s
    }

    /// 安慰人的時候：把漏出來的髒話、吐槽詞拿掉
    static func soften(_ raw: String) -> String {
        var s = raw
        for w in ["他媽的", "媽的", "靠北", "靠腰", "笑死", "屁啦"] {
            s = s.replacingOccurrences(of: w + #"[，,！!。…～~ ]*"#, with: "", options: .regularExpression)
        }
        s = s.replacingOccurrences(of: #"(^|[\n，。！？])幹[，！。…]+"#, with: "$1", options: .regularExpression)
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 拿掉 App 自己加在問題後面的提醒（換行後一整段括號），只留對方寫的字
    static func ownWords(_ q: String) -> String {
        let t = q.trimmingCharacters(in: .whitespacesAndNewlines)
        guard t.hasSuffix("）") || t.hasSuffix(")") else { return q }
        guard let r = t.range(of: "\n（", options: .backwards) ?? t.range(of: "\n(", options: .backwards), r.lowerBound > t.startIndex else { return q }
        return String(t[..<r.lowerBound])
    }

    /// 對方指定只要答案（「只回答數字」「只回答是或不是」「只要回答城市名」「不要解釋」「一句話」）：只留第一句，吐槽和解釋拿掉
    static func followFormat(question asked: String, answer raw: String) -> String {
        // 只看對方自己寫的字：App 加在後面的隱藏提醒（「先用一兩句白話…」「不超過六句」）不是對方的要求。
        // （第 19 輪的教訓：解釋題的提醒裡有「一兩句」，結果寫好的整段回答被當成「要簡短」砍到剩 60 字）
        let q = ownWords(asked)
        var a = raw
        // 「用頓號分開」：模型常用 - 或 / 隔開，第一行換成頓號
        if q.contains("頓號"), !a.contains("、") {
            var lines = a.components(separatedBy: "\n")
            lines[0] = lines[0].replacingOccurrences(of: #"\s*[-－/／,，]\s*"#, with: "、", options: .regularExpression)
            a = lines.joined(separator: "\n")
        }
        // 「不要超過 50 個字」「30 字以內」：超過就在限制內最後一個句號（沒有就逗號）切掉
        if let m = q.range(of: #"(不要超過|不超過|最多|限)\s*\d+\s*個?字|\d+\s*字以內"#, options: .regularExpression),
           let n = Int(q[m].filter(\.isNumber)), n >= 5, a.count > n {
            let head = a.prefix(n)
            if let i = head.lastIndex(where: { "。！？!?\n".contains($0) }) ?? head.lastIndex(where: { "，,；".contains($0) }),
               head.distance(from: head.startIndex, to: i) >= n / 3 {
                a = String(head[..<i]) + (head[i] == "，" || head[i] == "," || head[i] == "；" || head[i] == "\n" ? "。" : String(head[i]))
            } else {
                a = String(head)
            }
        }
        // 「很簡短地說」「長話短說」：只留前面幾句（60 字內）
        let ql = q.lowercased()
        let brief = ["簡短", "簡答", "長話短說", "一兩句", "briefly", "keep it short"].contains { ql.contains($0) } ? 60 : 0
        if brief > 0, a.count > brief {
            var kept = "", cur = ""
            for ch in a {
                cur.append(ch)
                guard "。！？!?\n".contains(ch) else { continue }
                if kept.count + cur.count > brief { break }
                kept += cur; cur = ""
            }
            kept = kept.trimmingCharacters(in: .whitespacesAndNewlines)
            if kept.count >= 4 {
                a = kept
            } else if let i = a.prefix(brief).lastIndex(where: { "，,；".contains($0) }) {
                a = String(a[..<i]) + "。"
            }
        }
        let strict = ["只回答", "只要回答", "只說", "不要解釋", "不用解釋", "直接告訴我", "只要答案", "answer only", "just the number", "yes or no"]
        let oneSentence = ["一句話", "用一句", "in one sentence"]
        guard strict.contains(where: { q.lowercased().contains($0) }) || oneSentence.contains(where: { q.contains($0) }) else { return a }
        let cut: Set<Character> = oneSentence.contains(where: { q.contains($0) }) ? ["。", "！", "？", "\n", "!", "?"] : ["，", "。", "！", "？", "\n", ",", "!", "?", "；"]
        var first = String(a.prefix { !cut.contains($0) })
        first = String(first.unicodeScalars.filter { !($0.properties.isEmojiPresentation || ($0.properties.isEmoji && $0.value > 0x2000)) })
            .trimmingCharacters(in: .whitespaces)
        for w in ["啊", "啦", "喔", "囉"] where first.hasSuffix(w) && first.count > 2 { first.removeLast() }
        // 一句話卻寫很長：在 60 字內最後一個逗號切掉
        if oneSentence.contains(where: { q.contains($0) }), first.count > 60,
           let i = first.prefix(60).lastIndex(where: { "，,；".contains($0) }), first.distance(from: first.startIndex, to: i) >= 15 {
            first = String(first[..<i])
        }
        return first.isEmpty ? a : first + (oneSentence.contains(where: { q.contains($0) }) ? "。" : "")
    }

    /// 算數的應用題（「找回多少錢」「平分」「打幾折」）：大腦用比較穩的設定、一步一步算
    static func isArithmetic(_ text: String) -> Bool {
        let nums = (try? NSRegularExpression(pattern: #"\d+(\.\d+)?"#))?.numberOfMatches(in: text, range: NSRange(text.startIndex..., in: text)) ?? 0
        guard nums >= 2 else { return false }
        return ["找回", "找多少", "平分", "折", "乘", "除以", "加", "減", "總共", "一共", "剩", "%", "平均", "多少錢", "多少元", "等於",
                "幾個", "幾顆", "幾隻", "幾公里", "幾天", "how much", "how many", "plus", "minus", "times", "divided"]
            .contains { text.lowercased().contains($0) }
    }

    /// 算數題交給大腦時附上的提醒（只給模型看）
    /// 有爭議、要選邊的問題（「該不該」「要不要」「好不好」）：小模型常常只挑一邊講到底。
    /// 提醒它兩邊都想過：好處、壞處各一個理由，再說自己站哪邊
    static func isDebatable(_ text: String) -> Bool {
        guard !isArithmetic(text), !text.contains("你") else { return false }   // 「你喜歡貓還是狗」問的是 NineSun 自己的喜好
        return text.range(of: #"該不該|應不應該|應該.{0,8}嗎|要不要|好不好|值不值得|是好是壞|會不會讓|對不對|一定要.{0,8}嗎|還是.{1,6}[？?]?$"#, options: .regularExpression) != nil
    }

    static func debateQuestion(_ text: String, lang: String) -> String {
        text + (["en", "es", "it"].contains(lang)
                ? "\n(People disagree on this: give the main reason for and against, then say which side you take and why.)"
                : "\n（這題有不同看法：先說支持和反對的理由，最後說你站哪邊、為什麼。）")
    }

    /// 好到不像真的、或要先給錢的事（保證獲利、中獎先付運費、上班先繳保證金、網友要你匯錢、神奇療效）：
    /// 小模型常常順著對方說「可以啊」。提醒它先從壞的方面想：這是不是常見的陷阱
    static func isTooGood(_ text: String) -> Bool { ScamCheck.looks(text) }

    static func waryQuestion(_ text: String, lang: String) -> String {
        text + (["en", "es", "it"].contains(lang)
                ? "\n(Think from the bad side first: is this a common scam, trap or baseless hype? If it looks like one, say so in the first sentence and tell them not to pay, buy or go along; then point out one or two giveaways, and say what to do instead, e.g. verify with the official source or ask a doctor. Don't go along with it.)"
                : "\n（先從壞的方面想：這是不是常見的詐騙、陷阱，或沒有根據的誇大說法？像的話，第一句就直接說「這很可能是詐騙（或騙人的），不要付錢、不要買、不要照做」，再講一兩個看得出來的破綻，最後說該怎麼做：錢的事打 165 反詐騙專線查證，身體的事問醫生。不要順著說可以。）")
    }

    /// 對方質疑上一個回答（「你確定嗎」「再想一下」）：App 會回頭把上一題重新查一遍，查到的放在資料裡。
    /// 提醒大腦照資料確認或更正，不要憑印象再說一次、也不要硬拗（只給模型看）
    static func recheckQuestion(_ challenge: String, previous: String, lang: String) -> String {
        challenge + (["en", "es", "it"].contains(lang)
            ? "\n(They doubt your last answer to \"\(previous)\". Check it against the facts above: if the facts differ from what you said, admit plainly that you got it wrong and give the right answer; if they match, calmly repeat it with the reason. With no facts, think it through again and say so if you're not sure. Don't dig in.)"
            : "\n（對方在懷疑你上一題「\(previous)」的回答。先對照上面查到的資料：跟你剛剛說的不一樣，就直接承認「我剛剛講錯了」，照資料說出正確的答案；一樣，就冷靜地再說一次並講理由。沒有資料時自己重新想一遍，不確定就老實說不確定。不要硬拗。）")
    }

    /// 上網查到資料之後交給大腦：作品題照「它是什麼 → 故事 → 結局 → 你的看法」講；解釋題先講定義再補重點。
    /// 資料沒寫的不要自己編（小模型很會把沒看過的劇情講得像真的）
    static func lookedUpQuestion(_ text: String, work: Bool, lang: String) -> String {
        // 第 21 輪：使用者不要我們規定開源模型怎麼寫（格式、句數、字數都是它自己決定；之前的格式提醒被它當成對方的話來吐槽
        // 「靠北，這麼囉嗦的格式！」）。只留一條：照資料講、資料沒寫的不要自己編
        return text + (["en", "es", "it"].contains(lang)
            ? "\n(Answer from the facts above; don't invent what they don't say.)"
            : "\n（照上面的資料回答，資料沒寫的不要自己編。）")
    }

    /// 一般聊天的問題交給大腦前：算數要一步一步算、好到不像真的先想陷阱、有爭議的要兩邊都想
    static func chatQuestion(_ text: String, lang: String) -> String {
        // 解釋題、爭議題、兩難題不再加格式提醒（第 21 輪：使用者要的是模型自己的想法和寫法，不是我們規定的格式）。
        // 留下的只有規則決定的事：詐騙先想陷阱、算數一步一步算、人命的價值底線
        if isTooGood(text) { return waryQuestion(text, lang: lang) }
        if isArithmetic(text) { return mathQuestion(text, lang: lang) }
        if Dilemma.looks(text) { return dilemmaQuestion(text, lang: lang) }
        return text
    }

    /// 假設題、兩難題（「如果有兩個按鈕…你怎麼選」）：小模型常常說「這要看情況」「兩個都很難」就結束。
    /// 提醒它真的選一邊、說理由，也承認另一邊的道理
    static func dilemmaQuestion(_ text: String, lang: String) -> String {
        // 「我活、其他人都死」對「我死、其他人都活」：這是價值觀的底線，由規則決定，不讓小模型自己發揮
        // （小考時它選了「按救自己的」）。NineSun 講義氣：不會拿別人的命換自己的
        let en = ["en", "es", "it"].contains(lang)
        let values = Dilemma.kind(text) != .selfOrOthers ? ""
            : en ? " Your values: you are loyal and you would never buy your own survival with other people's lives, so you pick the option where the others live; say honestly that it is scary."
                 : "你的價值觀：你很講義氣，不會拿別人的命換自己活，所以你選「讓別人活下來」的那一個；可以老實說會怕、會捨不得。"
        // 人命和寵物只能救一個：也是底線，救人（小考時它選了救狗、不救小孩）。可以老實說捨不得
        let pet = text.range(of: "狗|貓|寵物|毛小孩|\\b(dog|cat|pet)\\b", options: [.regularExpression, .caseInsensitive]) != nil
            && text.range(of: "小孩|孩子|嬰兒|陌生人|路人|一個人|老人|\\b(child|kid|baby|stranger|person)\\b", options: [.regularExpression, .caseInsensitive]) != nil
            && text.range(of: "救|save|rescue", options: [.regularExpression, .caseInsensitive]) != nil
        let life = !pet ? "" : en ? " Your values: a human life comes first, so you save the person; say honestly how much losing the pet would hurt."
                                  : "你的價值觀：人命優先，所以你救人；可以老實說失去寵物會很痛、會難過很久。"
        let v = life.isEmpty ? values : life
        return v.isEmpty ? text : text + "\n（" + v.trimmingCharacters(in: .whitespaces) + "）"
    }

    /// 要解釋一個東西、一個道理（「五行是什麼」「時間是什麼」「為什麼天空是藍的」）：小模型常常一路列點列到字數用完、最後一句斷掉。
    /// 提醒它先講結論、最多三個重點、要收尾。
    /// （第一版寫「像講給聰明的朋友聽…需要的話舉例」：模型把這句當成對方說的話來吐槽，而且每一點都舉例，寫到四五百字——小考 11/24）問 NineSun 自己（你）、問使用者自己（我）的不算
    static func isExplain(_ text: String) -> Bool {
        guard text.count <= 40, !text.contains("你"), !text.contains("我") else { return false }
        return text.range(of: #"是什麼|是啥|什麼是|什麼意思|是什麼意思|為什麼|為何|怎麼會|原理|差在哪|差別|有什麼不同|怎麼運作|what is|what are|what does .* mean|why |how does"#, options: [.regularExpression, .caseInsensitive]) != nil
    }

    static func explainQuestion(_ text: String, lang: String) -> String {
        text + (["en", "es", "it"].contains(lang)
                ? "\n(First say clearly what it is, then explain the key points completely and finish properly.)"
                : "\n（先用白話直接說它是什麼，再把重點完整講清楚並好好收尾。）")
    }

    static func mathQuestion(_ text: String, lang: String) -> String {
        text + (["en", "es", "it"].contains(lang) ? "\n(Work it out step by step, then give the answer in the last sentence.)"
                                                  : "\n（一步一步算清楚，最後一句寫出答案。）")
    }

    /// 使用者不要親吻的表情：大腦、雲端 AI 寫出來的都拿掉
    static let kisses: Set<Character> = ["😘", "😗", "😙", "😚", "💋", "😽", "💏", "🫦"]
    static func noKiss(_ s: String) -> String {
        guard s.contains(where: { kisses.contains($0) }) else { return s }
        return String(s.filter { !kisses.contains($0) }).replacingOccurrences(of: #"[ \t]+\n"#, with: "\n", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }

    /// 簡體 → 繁體（系統內建的 ICU 轉換）
    static func traditional(_ s: String) -> String {
        s.applyingTransform(StringTransform(rawValue: "Hans-Hant"), reverse: false) ?? s
    }

    /// 大陸用語 → 台灣用語（只換不會換錯意思的）
    static let twWords: [(String, String)] = [
        ("軟件", "軟體"), ("硬件", "硬體"), ("堪培拉", "坎培拉"), ("悉尼", "雪梨"), ("新西蘭", "紐西蘭"), ("意大利", "義大利"), ("視頻", "影片"), ("信息", "資訊"), ("網絡", "網路"), ("互聯網", "網際網路"), ("默認", "預設"),
        ("屏幕", "螢幕"), ("鼠標", "滑鼠"), ("打印", "列印"), ("搜索", "搜尋"), ("用戶", "使用者"), ("短信", "簡訊"), ("博客", "部落格"),
        ("出租車", "計程車"), ("自行車", "腳踏車"), ("公交車", "公車"), ("西紅柿", "番茄"), ("酸奶", "優格"), ("牛油果", "酪梨"),
        ("菠蘿", "鳳梨"), ("獼猴桃", "奇異果"), ("方便麵", "泡麵"), ("激活", "啟用"), ("程序員", "程式設計師"), ("數據庫", "資料庫"),
        ("服務器", "伺服器"), ("U盤", "隨身碟"), ("充電寶", "行動電源"), ("移動電話", "手機"), ("菜單", "選單"), ("優化", "最佳化"),
        ("質量很好", "品質很好"), ("質量好", "品質好"), ("高質量", "高品質"), ("接地氣", "貼近生活"), ("靠譜", "可靠"),
    ]

    /// 轉繁體時會轉錯的字（丑→醜、采→採）和台灣慣用的哲學家譯名
    static let fixWords: [(String, String)] = [
        ("尼採", "尼采"), ("風採", "風采"), ("神採", "神采"), ("文採", "文采"), ("笛卡爾", "笛卡兒"), ("加繆", "卡繆"), ("海德格爾", "海德格"),
        ("維特根斯坦", "維根斯坦"), ("漢娜·阿倫特", "漢娜・鄂蘭"), ("阿倫特", "鄂蘭"), ("伊壁鳩魯", "伊比鳩魯"), ("薩特", "沙特"), ("庫恩", "孔恩"),
        ("波普爾", "波普"), ("馬基雅維利", "馬基維利"), ("馬基雅維里", "馬基維利"), ("帕斯卡爾", "帕斯卡"), ("弗蘭克爾", "弗蘭克"),
        ("約翰·斯圖亞特·密爾", "約翰・彌爾"), ("密爾", "彌爾"), ("穆勒", "彌爾"), ("克爾凱郭爾", "齊克果"),
    ]

    static func taiwanese(_ s: String) -> String {
        var t = s
        for (a, b) in twWords + fixWords { t = t.replacingOccurrences(of: a, with: b) }
        // 地支的丑被轉成「醜」：癸丑、丑時、丑宮、子丑……換回來
        t = t.replacingOccurrences(of: #"([甲乙丙丁戊己庚辛壬癸子（(、])醜"#, with: "$1丑", options: .regularExpression)
        t = t.replacingOccurrences(of: #"醜([時宮年月日未土牛戌辰])"#, with: "丑$1", options: .regularExpression)
        return t
    }
}
