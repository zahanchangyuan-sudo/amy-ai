import Darwin
import Foundation
import llama

/// 背景 CPU 節流器：用 `getrusage` 追蹤整個 App 所有執行緒的實際 CPU 時間，
/// 把背景持續 CPU 使用率壓在 58%（< 60%）以下，避免長回答觸發 iOS `EXC_RESOURCE` 背景 CPU 超限被殺；
/// 休眠時每 25ms 檢查一次 `shouldStop()`，使用者切回前景可瞬間喚醒切回 GPU。
private struct CPUGovernor {
    private let maxRatio: Double
    private var windowWall: Double
    private var windowCPU: Double

    init(maxRatio: Double = 0.56) {
        self.maxRatio = maxRatio
        self.windowWall = CFAbsoluteTimeGetCurrent()
        self.windowCPU = Self.processCPUTime()
    }

    mutating func pace(shouldStop: () -> Bool) {
        let nowWall = CFAbsoluteTimeGetCurrent()
        let nowCPU = Self.processCPUTime()
        let cpuDelta = max(0, nowCPU - windowCPU)
        let wallDelta = max(0.001, nowWall - windowWall)
        let targetWall = cpuDelta / maxRatio
        if targetWall > wallDelta {
            var remaining = min(1.5, targetWall - wallDelta)
            while remaining > 0.005 {
                if shouldStop() { return }
                let slice = min(0.025, remaining)
                Thread.sleep(forTimeInterval: slice)
                remaining -= slice
            }
        }
        // 每 4 秒滾動一次計算視窗，避免早期累積影響後面節奏
        let afterWall = CFAbsoluteTimeGetCurrent()
        if afterWall - windowWall >= 4.0 {
            windowWall = afterWall
            windowCPU = Self.processCPUTime()
        }
    }

    private static func processCPUTime() -> Double {
        var ru = rusage()
        guard getrusage(RUSAGE_SELF, &ru) == 0 else { return 0 }
        let u = Double(ru.ru_utime.tv_sec) + Double(ru.ru_utime.tv_usec) / 1_000_000.0
        let s = Double(ru.ru_stime.tv_sec) + Double(ru.ru_stime.tv_usec) / 1_000_000.0
        return u + s
    }
}

/// 在手機上跑大型語言模型（llama.cpp，模型檔是 GGUF）。
/// 不能同時從兩個地方呼叫：LocalBrain 只在自己的序列佇列上用它。
final class LlamaRunner {
    enum Failure: Error, CustomStringConvertible {
        case load(String), context, tokenize, decode(Int32)
        var description: String {
            switch self {
            case .load(let p): return "模型讀不進來（\(p)）"
            case .context: return "記憶體不夠，建立不了模型的工作區"
            case .tokenize: return "這段文字切不成模型看得懂的字"
            case .decode(let c): return "模型運算失敗（\(c)）"
            }
        }
    }

    struct Result {
        var text: String
        var promptTokens: Int
        var tokens: Int
        var seconds: Double
        /// 沒寫完就停了（被叫停、或運算失敗——例如切到背景，系統不讓用 GPU）：text 是停之前寫好的
        var interrupted = false
        /// 運算本身回傳非零錯誤（例如 Metal 剛被背景撤銷，或導入的 KV 快取與架構不相容）
        var decodeFailed = false
        /// 寫到字數上限還沒寫完（模型自己沒有說「我寫完了」）：最後一句可能只有半句，交給 LocalBrain.complete 收尾
        var cut = false
        var tokensPerSecond: Double { seconds > 0 ? Double(tokens) / seconds : 0 }
    }

    private let model: OpaquePointer
    private let ctx: OpaquePointer
    private let vocab: OpaquePointer
    private let isGPU: Bool
    private let cachedTemplate: String?
    private var pieceBuf = [CChar](repeating: 0, count: 64)
    let contextSize: Int
    private let batchSize: Int
    /// 工作區（KV 快取）裡現在放的字：下一次開頭一樣的部分（系統指示、前面的對話）就不用再算一次
    private var cached: [llama_token] = []

    private static let backendOnce: Void = {
        llama_backend_init()
        // llama.cpp 的訊息很多，只留錯誤
        llama_log_set({ level, text, _ in
            if level == GGML_LOG_LEVEL_ERROR, let text { fputs(String(cString: text), stderr) }
        }, nil)
    }()

    /// gpu：用 Metal（手機的 GPU）；模擬器和沒有 GPU 的電腦要關掉
    init(path: String, contextSize: Int = 4096, batchSize: Int = 512, ubatchSize: Int? = nil, gpu: Bool = true, threads: Int? = nil, batchThreads: Int? = nil) throws {
        _ = Self.backendOnce
        var mp = llama_model_default_params()
        mp.n_gpu_layers = gpu ? 999 : 0
        mp.load_mode = LLAMA_LOAD_MODE_MMAP
        // 用 CPU 時（切到背景）不要複製重排權重，且把 mp.devices 設為空指標陣列 [nil]：
        // 這樣 model->devices 為空（完全不初始化 Metal GPU，避免 iOS 背景擋掉），
        // 同時讓 llama-context 把 Apple Accelerate (AMX BLAS) 排在 CPU 前面，背景重算 prompt 快 5～10 倍！
        let m: OpaquePointer?
        if !gpu {
            mp.use_extra_bufts = false
            var noGPU: [ggml_backend_dev_t?] = [nil]
            m = noGPU.withUnsafeMutableBufferPointer { buf in
                mp.devices = buf.baseAddress
                return llama_model_load_from_file(path, mp)
            }
        } else {
            m = llama_model_load_from_file(path, mp)
        }
        guard let m else { throw Failure.load((path as NSString).lastPathComponent) }
        var cp = llama_context_default_params()
        let cores = ProcessInfo.processInfo.activeProcessorCount
        // iPhone 6 核心（2 P-core + 4 E-core）：前景 GPU 單字解碼只用 2 個大核避免小核拖慢同步，批次 prefill 用 4 核
        let defaultDecode = gpu ? (cores <= 6 ? 2 : min(4, cores - 2)) : max(1, min(2, cores))
        let defaultBatch = gpu ? min(6, max(2, cores - 2)) : max(2, min(4, cores - 2))
        let n = threads ?? defaultDecode
        let nb = batchThreads ?? defaultBatch
        cp.n_ctx = UInt32(contextSize)
        cp.n_batch = UInt32(batchSize)
        cp.n_ubatch = UInt32(min(batchSize, ubatchSize ?? batchSize))
        cp.n_threads = Int32(n)
        cp.n_threads_batch = Int32(nb)
        cp.offload_kqv = gpu
        cp.op_offload = gpu
        // 開啟 Flash Attention ＋ Q8_0 KV cache 量化：記憶體減半、attention 頻寬減半、跨裝置 KV 快照體積也減半；
        // 若遇不支援的模型則自動退回 AUTO + F16
        cp.flash_attn_type = LLAMA_FLASH_ATTN_TYPE_ENABLED
        cp.type_k = GGML_TYPE_Q8_0
        cp.type_v = GGML_TYPE_Q8_0
        var cOpt = llama_init_from_model(m, cp)
        if cOpt == nil {
            cp.flash_attn_type = LLAMA_FLASH_ATTN_TYPE_AUTO
            cp.type_k = GGML_TYPE_F16
            cp.type_v = GGML_TYPE_F16
            cOpt = llama_init_from_model(m, cp)
        }
        guard let c = cOpt else { llama_model_free(m); throw Failure.context }
        guard let v = llama_model_get_vocab(m) else { llama_free(c); llama_model_free(m); throw Failure.load("vocab") }
        model = m; ctx = c; vocab = v; isGPU = gpu
        cachedTemplate = llama_model_chat_template(m, nil).map { String(cString: $0) }
        self.contextSize = Int(llama_n_ctx(c))
        self.batchSize = Int(cp.n_batch)
    }

    deinit {
        llama_free(ctx)
        llama_model_free(model)
    }

    /// 跨 GPU ↔ CPU 切換時保留的 KV 快取快照
    struct SavedState {
        let tokens: [llama_token]
        let data: Data
    }

    /// 匯出目前序列 0 的 KV 快取（iOS 統一記憶體直接 memcpy，不呼叫 Metal GPU，背景安全且僅約數十毫秒）
    func exportState(maxBytes: Int = 180_000_000) -> SavedState? {
        guard !cached.isEmpty else { return nil }
        let sz = llama_state_seq_get_size(ctx, 0)
        guard sz > 0, sz <= maxBytes else { return nil }
        var data = Data(count: sz)
        let wrote = data.withUnsafeMutableBytes { raw -> Int in
            guard let p = raw.bindMemory(to: UInt8.self).baseAddress else { return 0 }
            return llama_state_seq_get_data(ctx, p, sz, 0)
        }
        guard wrote > 0 else { return nil }
        if wrote < data.count { data.count = wrote }
        return SavedState(tokens: cached, data: data)
    }

    /// 把先前匯出的 KV 快取直接載入目前工作區，失敗時清空快取退回一般重算
    @discardableResult
    func importState(_ state: SavedState) -> Bool {
        guard !state.tokens.isEmpty, state.tokens.count < contextSize else { return false }
        let read = state.data.withUnsafeBytes { raw -> Int in
            guard let p = raw.bindMemory(to: UInt8.self).baseAddress else { return 0 }
            return llama_state_seq_set_data(ctx, p, state.data.count, 0)
        }
        if read > 0 {
            cached = state.tokens
            return true
        }
        cached = []
        llama_memory_clear(llama_get_memory(ctx), true)
        return false
    }

    /// 照這個模型自己的對話格式把對話排好（Qwen 是 ChatML、Gemma 4 是 <|turn>、Llama 3 是 <|start_header_id|>…）。
    /// enableThinking：開啟時啟用 Gemma 4（<|think|>）與 Qwen 3（<think>）原生深度思考，大幅提升推理、數學與邏輯智商。
    func chatPrompt(_ messages: [(role: String, content: String)], enableThinking: Bool = false) -> String {
        let tmpl = cachedTemplate
        // Gemma 4（<|turn>user … <turn|>）llama.cpp 還不會排，照官方規範自排（開啟思考時於 system 回合加 <|think|>）
        if (tmpl ?? "").contains("<|turn>") {
            var out = ""
            if enableThinking, messages.first?.role != "system" {
                out += "<|turn>system\n<|think|><turn|>\n"
            }
            for (i, m) in messages.enumerated() {
                let role = m.role == "assistant" ? "model" : m.role
                let body = (enableThinking && i == 0 && m.role == "system" && !m.content.contains("<|think|>"))
                    ? "<|think|>\n" + m.content : m.content
                out += "<|turn>\(role)\n\(body)<turn|>\n"
            }
            return out + "<|turn>model\n"
        }
        let cRoles = messages.map { strdup($0.role) }
        let cContents = messages.map { strdup($0.content) }
        defer { cRoles.forEach { free($0) }; cContents.forEach { free($0) } }
        var chat = (0..<messages.count).map { llama_chat_message(role: cRoles[$0], content: cContents[$0]) }
        var buf = [CChar](repeating: 0, count: messages.reduce(0) { $0 + $1.content.utf8.count } * 2 + 512)
        var n = llama_chat_apply_template(tmpl, &chat, chat.count, true, &buf, Int32(buf.count))
        if n > Int32(buf.count) {
            buf = [CChar](repeating: 0, count: Int(n) + 1)
            n = llama_chat_apply_template(tmpl, &chat, chat.count, true, &buf, Int32(buf.count))
        }
        var out: String
        if n > 0 {
            out = String(decoding: buf.prefix(Int(n)).map { UInt8(bitPattern: $0) }, as: UTF8.self)
        } else {
            out = messages.map { "<|im_start|>\($0.role)\n\($0.content)<|im_end|>\n" }.joined() + "<|im_start|>assistant\n"
        }
        if !enableThinking && (tmpl ?? "").contains("<think>") && out.hasSuffix("<|im_start|>assistant\n") {
            out += "<think>\n\n</think>\n\n"
        }
        return out
    }

    /// 文字 → 模型的字（special：<|im_start|> 這種控制字要認出來；開頭記號 BOS 照模型的規定加，Gemma、Llama 要、Qwen 不要）
    func tokenize(_ text: String, special: Bool = true) throws -> [llama_token] {
        let bytes = Int32(text.utf8.count)
        var cap = min(Int(bytes), 16384) + 8
        while true {
            var out = [llama_token](repeating: 0, count: cap)
            let n = llama_tokenize(vocab, text, bytes, &out, Int32(cap), true, special)
            if n >= 0 { return Array(out.prefix(Int(n))) }
            guard -Int(n) > cap else { throw Failure.tokenize }
            cap = -Int(n)
        }
    }

    private func piece(_ t: llama_token, into out: inout [UInt8]) {
        var n = llama_token_to_piece(vocab, t, &pieceBuf, Int32(pieceBuf.count), 0, false)
        if n < 0 {
            pieceBuf = [CChar](repeating: 0, count: Int(-n))
            n = llama_token_to_piece(vocab, t, &pieceBuf, Int32(pieceBuf.count), 0, false)
        }
        let count = Int(max(0, n))
        if count > 0 {
            out.reserveCapacity(out.count + count)
            for i in 0..<count { out.append(UInt8(bitPattern: pieceBuf[i])) }
        }
    }

    /// 接著 prompt 往下寫。onText 每多出完整的幾個字就回呼一次（中文一個字可能拆成好幾個 token，湊完整才給）；
    /// stop 裡的任何一個出現就停；shouldStop 回傳 true 就中斷（使用者取消、記憶體警告或切換前後景運算）。
    /// maxTokens 為 nil 時不設人為字數上限，直到模型自然結束（EOG／stop）或接近脈絡視窗為止。
    func generate(prompt: String, maxTokens: Int? = nil, grace: Int = 0, temperature: Float = 0.7, topP: Float = 0.95, topK: Int32 = 64,
                  minP: Float = 0.05, repeatPenalty: Float = 1.0, stop: [String] = [], seed: UInt32 = 0,
                  shouldStop: () -> Bool = { false }, onText: (String) -> Void = { _ in }) throws -> Result {
        let started = Date()
        var governor = isGPU ? nil : CPUGovernor(maxRatio: 0.56)
        var tokens = try tokenize(prompt)
        // 太長：留下開頭（系統指示）和最後面（問題／已寫部分），中間的資料截掉，並至少保留一半脈絡視窗給新生成文字
        let reserve = maxTokens.map { min(contextSize / 2, $0) + 8 } ?? max(512, contextSize / 2)
        let room = max(256, contextSize - reserve)
        if tokens.count > room {
            let head = min(room / 3, 512)
            tokens = Array(tokens.prefix(head)) + Array(tokens.suffix(room - head))
        }
        let promptTokens = tokens.count
        // 跟上一次開頭一樣的字留在工作區裡，只算後面新的（至少算最後一個字，才有下一個字的機率）
        let mem = llama_get_memory(ctx)
        var keep = 0
        while keep < min(cached.count, tokens.count - 1) && cached[keep] == tokens[keep] { keep += 1 }
        if keep == 0 || !llama_memory_seq_rm(mem, 0, llama_pos(keep), -1) {
            llama_memory_clear(mem, true)
            keep = 0
        }
        cached = []
        var i = keep
        var retriedClean = false
        while i < tokens.count {
            if shouldStop() {
                return Result(text: "", promptTokens: promptTokens, tokens: 0,
                              seconds: Date().timeIntervalSince(started), interrupted: true, cut: false)
            }
            let n = min(batchSize, tokens.count - i)
            let rc = tokens.withUnsafeMutableBufferPointer { b in llama_decode(ctx, llama_batch_get_one(b.baseAddress! + i, Int32(n))) }
            if rc != 0 {
                cached = []
                llama_memory_clear(mem, true)
                // 若是沿用跨裝置匯入的 KV 快取失敗，清空後改從頭乾淨重算一次
                if keep > 0 && !retriedClean {
                    retriedClean = true
                    keep = 0
                    i = 0
                    continue
                }
                throw Failure.decode(rc)
            }
            i += n
            governor?.pace(shouldStop: shouldStop)
        }
        cached = tokens

        let sp = llama_sampler_chain_default_params()
        guard let chain = llama_sampler_chain_init(sp) else { throw Failure.context }
        defer { llama_sampler_free(chain) }
        // 採用 Gemma 4 / Qwen 3 官方推薦採樣鏈：top_k(64) -> top_p(0.95) -> min_p(0.05) -> temp -> dist，
        // 避免過窄的 top_k=20 與硬扣 repeatPenalty 破壞中文表達與推理準確率
        llama_sampler_chain_add(chain, llama_sampler_init_top_k(topK))
        llama_sampler_chain_add(chain, llama_sampler_init_top_p(topP, 1))
        if minP > 0 {
            llama_sampler_chain_add(chain, llama_sampler_init_min_p(minP, 1))
        }
        if repeatPenalty > 1.001 {
            llama_sampler_chain_add(chain, llama_sampler_init_penalties(llama_vocab_n_tokens(vocab), 64, repeatPenalty, 0, 0))
        }
        if temperature <= 0 {
            llama_sampler_chain_add(chain, llama_sampler_init_greedy())
        } else {
            llama_sampler_chain_add(chain, llama_sampler_init_temp(temperature))
            llama_sampler_chain_add(chain, llama_sampler_init_dist(seed == 0 ? UInt32.random(in: 1...UInt32.max) : seed))
        }

        let maxStopLen = stop.map(\.count).max() ?? 0
        var bytes: [UInt8] = []
        bytes.reserveCapacity(32)
        var text = ""
        var produced = 0
        var interrupted = false
        var decodeFailed = false
        var ended = false   // 模型自己寫完了（結束記號或對話結束的字）
        let limit = maxTokens.map { $0 + grace } ?? Int.max
        while produced < limit {
            if shouldStop() { interrupted = true; break }
            // 有設定字數上限時：這一句剛好講完就停；還在半句就再寫幾個字把它講完
            if let maxTokens, produced >= maxTokens, bytes.isEmpty, Self.sentenceDone(text) { break }
            var t = llama_sampler_sample(chain, ctx, -1)
            if llama_vocab_is_eog(vocab, t) { ended = true; break }
            produced += 1
            piece(t, into: &bytes)
            // 只把完整的 UTF-8 字交出去
            if let s = String(bytes: bytes, encoding: .utf8) {
                text += s
                bytes.removeAll(keepingCapacity: true)
                // 只掃最後一小段視窗（新字長度 + 最長停止詞），從 endIndex 直接倒推、不呼叫 O(N) 的 text.count，真正 O(1)
                if maxStopLen > 0 {
                    let tailStart = text.index(text.endIndex, offsetBy: -(s.count + maxStopLen), limitedBy: text.startIndex) ?? text.startIndex
                    let tailRange = tailStart..<text.endIndex
                    var earliest: Range<String.Index>?
                    for st in stop {
                        if let r = text.range(of: st, range: tailRange),
                           earliest == nil || r.lowerBound < earliest!.lowerBound {
                            earliest = r
                        }
                    }
                    if let hit = earliest {
                        text = String(text[..<hit.lowerBound])
                        onText(text)
                        ended = true
                        break
                    }
                }
                onText(text)
            }
            if tokens.count + produced >= contextSize - 1 { break }
            let rc = llama_decode(ctx, llama_batch_get_one(&t, 1))
            if rc != 0 {
                cached = []
                llama_memory_clear(llama_get_memory(ctx), true)
                interrupted = true
                decodeFailed = true
                break
            }
            cached.append(t)
            governor?.pace(shouldStop: shouldStop)
        }
        return Result(text: text, promptTokens: promptTokens, tokens: produced, seconds: Date().timeIntervalSince(started),
                      interrupted: interrupted, decodeFailed: decodeFailed, cut: !ended && !interrupted)
    }

    /// 這段字停在一句話的結尾（句號、問號、驚嘆號、換行，後面可以跟著引號或括號）
    static func sentenceDone(_ text: String) -> Bool {
        var t = Substring(text)
        while let c = t.last, c == " " || c == "\t" { t = t.dropLast() }
        guard var last = t.last else { return false }
        if last == "\n" { return true }
        if "」』）)”\"".contains(last) { t = t.dropLast(); guard let p = t.last else { return false }; last = p }
        return "。！？!?…".contains(last)
    }
}
