import EchoCore
import SwiftUI

/// 調頻台：語言、命主資料、清空對話。
struct SettingsView: View {
    @EnvironmentObject var vm: ChatViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var date = Date()
    @State private var time = Date()
    @State private var knowsTime = false
    @State private var gender = 0          // 0 未設定 1 男 2 女
    @State private var dateTouched = false
    @State private var isLoading = true
    @State private var pendingSave: DispatchWorkItem?
    @State private var confirmClear = false
    @ObservedObject private var store = ModelStore.shared
    @State private var confirmAdult = false

    var body: some View {
        ZStack {
            HalftoneBackground()
                .onTapGesture { hideKeyboard() }
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        GlitchText(text: T("調頻台", "TUNING", "AJUSTES", "SINTONIA"), size: 30)
                        Spacer()
                        Button { dismiss() } label: {
                            Image(systemName: "xmark").font(.system(size: 16, weight: .black))
                                .foregroundColor(Theme.ink).frame(width: 40, height: 32)
                                .background(Slanted(skew: 6).fill(Theme.hazard))
                        }
                    }
                    HazardStripes(height: 6)

                    languageSection
                    profileSection
                    brainSection
                    aiSection
                    section(T("記憶", "Memory", "Memoria", "Memoria") + " · MEMORY") {
                        button(T("清空對話", "Clear chat", "Borrar chat", "Cancella chat"), color: Theme.neonPink) { confirmClear = true }
                    }

                    Text(T("命理內容僅供娛樂與自我覺察參考。", "Readings are for entertainment and self-reflection only.", "Las lecturas son solo para entretenimiento y autorreflexión.", "Le letture sono solo per intrattenimento e riflessione personale.")).font(Theme.hud(10)).foregroundColor(Theme.dim)
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .preferredColorScheme(.dark)
        .onAppear(perform: load)
        // 選完馬上關掉這一頁：還沒存的生日現在存
        .onDisappear {
            if let w = pendingSave, !w.isCancelled { w.cancel(); saveProfile() }
            pendingSave = nil
        }
        .alert(T("你已經滿 18 歲了嗎？", "Are you 18 or older?", "¿Tienes 18 años o más?", "Hai almeno 18 anni?"), isPresented: $confirmAdult) {
            Button(T("我已滿 18 歲", "I'm 18 or older", "Tengo 18 o más", "Ho almeno 18 anni")) { vm.adultMode = true }
            Button(T("取消", "Cancel", "Cancelar", "Annulla"), role: .cancel) {}
        }
        .alert(T("清空所有對話？", "Clear all messages?", "¿Borrar todos los mensajes?", "Cancellare tutti i messaggi?"), isPresented: $confirmClear) {
            Button(T("清空", "Clear", "Borrar", "Cancella"), role: .destructive) { vm.clear() }
            Button(T("取消", "Cancel", "Cancelar", "Annulla"), role: .cancel) {}
        }
    }

    // MARK: - 語言

    private var languageSection: some View {
        section(T("語言", "Language", "Idioma", "Lingua") + " · LANGUAGE") {
            Picker(T("介面語言", "Interface language", "Idioma de la interfaz", "Lingua dell'interfaccia"), selection: $vm.language) {
                ForEach(Lang.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            Toggle(isOn: $vm.autoDetect) {
                label(T("自動偵測訊息語言", "Auto-detect message language", "Detectar idioma del mensaje", "Rileva lingua del messaggio"), "")
            }
            .tint(Theme.hazard)
            Text(T("開啟時，Amy 用你每則訊息的語言回覆；關閉時固定用介面語言。",
                   "When on, Amy replies in the language of each message; when off, it always uses the interface language.",
                   "Activado, Amy responde en el idioma de cada mensaje; desactivado, usa siempre el idioma de la interfaz.",
                   "Attivo: Amy risponde nella lingua di ogni messaggio; disattivo: usa sempre la lingua dell'interfaccia."))
                .font(.system(size: 12, weight: .medium)).foregroundColor(Theme.dim)
        }
    }

    // MARK: - 請其他 AI 幫忙

    private var aiSection: some View {
        section(T("請其他 AI 幫忙", "Ask other AIs", "Preguntar a otras IA", "Chiedi ad altre IA") + " · OTHER AIs") {
            Toggle(isOn: $vm.useAPI) {
                label(T("用 AI API 回答", "Answer with AI APIs", "Responder con API de IA", "Rispondi con API IA"), "")
            }
            .tint(Theme.hazard)
            Toggle(isOn: $vm.speakTranslation) {
                label(T("翻譯後念出來", "Read translations aloud", "Leer traducciones en voz alta", "Leggi le traduzioni ad alta voce"), "")
            }
            .tint(Theme.hazard)
            TextField(T("貼上 AI 金鑰（一行一把）：Meta Muse (LLM_…)、Gemini、Claude、ChatGPT、Grok、DeepSeek、OpenRouter",
                        "Paste AI keys (one per line): Meta Muse (LLM_…), Gemini, Claude, ChatGPT, Grok, DeepSeek, OpenRouter",
                        "Claves de IA (una por línea): Meta Muse (LLM_…), Gemini, Claude, ChatGPT, Grok",
                        "Chiavi IA (una per riga): Meta Muse (LLM_…), Gemini, Claude, ChatGPT, Grok"), text: $vm.aiKeys, axis: .vertical)
                .lineLimit(2...6)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .foregroundColor(Theme.paper)
                .padding(10)
                .background(Theme.panelHi)
            Text(T("支援 Meta Muse（於 dev.meta.ai 申請 LLM_ 開頭金鑰）、Gemini、Claude、ChatGPT、Grok、DeepSeek、Groq、OpenRouter。開啟「用 AI API 回答」並貼上金鑰後優先由雲端 AI 回答，離線或失敗時自動退回本地大腦。",
                   "Supports Meta Muse (LLM_… key from dev.meta.ai), Gemini, Claude, ChatGPT, Grok, DeepSeek, Groq and OpenRouter. When enabled with a key, cloud AI answers first and falls back to the local brain if offline.",
                   "Compatible con Meta Muse (clave LLM_… en dev.meta.ai), Gemini, Claude, ChatGPT, Grok y OpenRouter.",
                   "Supporta Meta Muse (chiave LLM_… su dev.meta.ai), Gemini, Claude, ChatGPT, Grok e OpenRouter."))
                .font(.system(size: 11, weight: .medium)).foregroundColor(Theme.dim)
            let found = vm.aiConfig.names
            Text(found.isEmpty ? T("還沒認出任何金鑰", "No keys recognised yet", "Aún no hay claves", "Nessuna chiave ancora")
                               : T("✓ 認出：", "✓ Recognised: ", "✓ Reconocidas: ", "✓ Riconosciute: ") + found.joined(separator: "、"))
                .font(.system(size: 12, weight: .bold)).foregroundColor(found.isEmpty ? Theme.dim : Theme.hazard)
            button(vm.aiTesting ? T("測試中…", "Testing…", "Probando…", "Test in corso…") : T("測試連線", "Test connection", "Probar conexión", "Prova connessione"),
                   color: Theme.hazard) { if !vm.aiTesting { vm.testAI() } }
            if !vm.aiTestResult.isEmpty {
                Text(vm.aiTestResult).font(.system(size: 12, weight: .medium)).foregroundColor(Theme.paper)
                    .textSelection(.enabled)
            }
        }
    }

    private func keyField(_ placeholder: String, _ text: Binding<String>, secure: Bool) -> some View {
        Group {
            if secure {
                SecureField(placeholder, text: text)
            } else {
                TextField(placeholder, text: text)
            }
        }
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
        .font(.system(size: 13, weight: .medium))
        .foregroundColor(Theme.paper)
        .padding(10)
        .background(Theme.panelHi)
    }

    // MARK: - 命主

    private var profileSection: some View {
        section(T("命主", "Native", "Nativo", "Nativo") + " · PROFILE") {
            if let b = vm.profile.birthday {
                Text(T("✓ 已記住生日 ", "✓ Birthday saved: ", "✓ Cumpleaños guardado: ", "✓ Compleanno salvato: ") + b.display
                     + (vm.profile.hour.map { String(format: "  %02d:%02d", $0, vm.profile.minute ?? 0) } ?? ""))
                    .font(.system(size: 13, weight: .bold)).foregroundColor(Theme.hazard)
                    .lineLimit(2).frame(maxWidth: .infinity, minHeight: 36, alignment: .topLeading)
            } else {
                Text(T("尚未設定生日：選好日期後會自動儲存，AI 就不會再問你。",
                       "No birthday yet: pick a date and it saves automatically, so the AI won't ask again.",
                       "Aún sin cumpleaños: elige una fecha y se guarda sola; la IA no volverá a preguntar.",
                       "Nessun compleanno: scegli una data e si salva da sola; l'IA non lo chiederà più."))
                    .font(.system(size: 13, weight: .bold)).foregroundColor(Theme.orange)
                    .lineLimit(2).frame(maxWidth: .infinity, minHeight: 36, alignment: .topLeading)
            }
            DatePicker(T("生日", "Birthday", "Cumpleaños", "Compleanno"), selection: $date, in: range, displayedComponents: .date)
                .environment(\.locale, Locale(identifier: ["zh": "zh_Hant", "en": "en", "es": "es", "it": "it"][vm.language.rawValue] ?? "en"))
                .foregroundColor(Theme.paper).tint(Theme.hazard)
                // 選日期時不要每點一下就存、整個畫面重畫（月曆開著時會卡、點不到）：停下來半秒才存
                .onChange(of: date) { _ in
                    guard !isLoading else { return }
                    dateTouched = true
                    saveSoon()
                }
            Toggle(isOn: $knowsTime) { label(T("知道出生時間（八字時柱、紫微需要）", "I know my birth time (needed for BaZi hour & Zi Wei)", "Sé mi hora de nacimiento (para BaZi y Zi Wei)", "So l'ora di nascita (serve per BaZi e Zi Wei)"), "") }.tint(Theme.hazard)
                .onChange(of: knowsTime) { _ in if !isLoading { saveProfile() } }
            if knowsTime {
                DatePicker(T("出生時間", "Birth time", "Hora de nacimiento", "Ora di nascita"), selection: $time, displayedComponents: .hourAndMinute)
                    .foregroundColor(Theme.paper).tint(Theme.hazard)
                    .onChange(of: time) { _ in if !isLoading { saveProfile() } }
            }
            Picker(T("性別", "Gender", "Género", "Genere"), selection: $gender) {
                Text(T("未設定", "Unset", "Sin definir", "Non impostato")).tag(0)
                Text(T("男", "Male", "Hombre", "Uomo")).tag(1)
                Text(T("女", "Female", "Mujer", "Donna")).tag(2)
            }
            .pickerStyle(.segmented)
            .onChange(of: gender) { _ in if !isLoading { saveProfile() } }
            HStack {
                button(vm.profile.birthday == nil ? T("儲存這個生日", "Save this birthday", "Guardar este cumpleaños", "Salva questo compleanno") : T("已自動儲存", "Auto-saved", "Guardado automático", "Salvato automaticamente")) {
                    dateTouched = true
                    saveProfile()
                }
                if vm.profile.birthday != nil {
                    button(T("清除", "Clear", "Borrar", "Cancella"), color: Theme.panelHi) {
                        vm.profile = UserProfile()
                        dateTouched = false
                        load()
                    }
                }
            }
            if let b = vm.profile.birthday {
                let d = Destiny(b)
                Text(vm.language == .zh ? "\(b.display)　命宮 \(NT.label(d.natal[0].palace))　第\(d.type)型「\(NT.typeName(d.type))」"
                     : "\(b.display)  " + T("", "Life palace", "Palacio de vida", "Palazzo della vita") + " \(d.natal[0].palace)  " + T("", "Type", "Tipo", "Tipo") + " \(d.type)")
                    .font(.system(size: 13, weight: .bold)).foregroundColor(Theme.hazard)
            }
        }
    }

    private func load() {
        isLoading = true
        let cal = Calendar(identifier: .gregorian)
        let b = vm.profile.birthday ?? BirthDay(year: 2000, month: 1, day: 1)
        date = cal.date(from: DateComponents(year: b.year, month: b.month, day: b.day)) ?? Date()
        knowsTime = vm.profile.hour != nil
        time = cal.date(from: DateComponents(hour: vm.profile.hour ?? 12, minute: vm.profile.minute ?? 0)) ?? Date()
        gender = vm.profile.male.map { $0 ? 1 : 2 } ?? 0
        // 等 SwiftUI 處理完這批賦值後才開始接受使用者的更動
        DispatchQueue.main.async { isLoading = false }
    }

    /// 選日期停下來半秒後才存（一直點的時候不要一直存、一直重畫）
    private func saveSoon() {
        pendingSave?.cancel()
        let w = DispatchWorkItem { saveProfile() }
        pendingSave = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: w)
    }

    /// 生日、時間、性別一有更動就存進去；沒選過日期就不會擅自寫入 2000/1/1
    private func saveProfile() {
        let cal = Calendar(identifier: .gregorian)
        var p = vm.profile
        if dateTouched || p.birthday != nil {
            let c = cal.dateComponents([.year, .month, .day], from: date)
            p.birthday = BirthDay(year: c.year!, month: c.month!, day: c.day!)
        }
        let t = cal.dateComponents([.hour, .minute], from: time)
        p.hour = knowsTime ? t.hour : nil
        p.minute = knowsTime ? t.minute : nil
        p.male = gender == 0 ? nil : gender == 1
        vm.profile = p
    }

    private var range: ClosedRange<Date> {
        let cal = Calendar(identifier: .gregorian)
        return (cal.date(from: DateComponents(year: 1900, month: 1, day: 1)) ?? .distantPast)...Date()
    }

    // MARK: - 大腦

    private var brainSection: some View {
        section(T("Amy 的大腦", "Amy's brain", "Cerebro de Amy", "Cervello di Amy") + " · BRAIN") {
            // 模型自己有開關（開著＝用大腦思考；關掉＝不用它，也從記憶體放掉）
            ForEach(ModelStore.models) { m in modelRow(m) }
            // 深度思考模式：啟用 Gemma 4 / Qwen 3 原生內部推理鏈，複雜與邏輯題大幅變聰明
            Toggle(isOn: $vm.brainThinking) {
                label(T("深度思考模式（更聰明）", "Deep thinking mode (smarter)", "Modo pensamiento profundo", "Modalità pensiero profondo"), "")
            }
            .tint(Theme.hazard)
            Text(T("開啟時，遇到推理、數學、寫程式或複雜問題，本地模型會先在背景深度推理再給出精準答案（簡單閒聊仍會直接快答）。",
                   "When on, the local model reasons step by step before answering complex, logic, math or coding questions (casual chat stays fast).",
                   "Activado, el modelo local razona paso a paso en preguntas complejas, lógica o matemáticas.",
                   "Attivo: il modello locale ragiona passo dopo passo per domande complesse, logica o matematica."))
                .font(.system(size: 12, weight: .medium)).foregroundColor(Theme.dim)
            // 免金鑰本地模型聯網搜尋：遇到即時資訊或需要查證的問題時，先上網抓網頁重點再交給本地模型回答
            Toggle(isOn: $vm.brainWebSearch) {
                label(T("本地模型聯網搜尋（免金鑰）", "Local model web search (no API key)", "Búsqueda web local (sin clave)", "Ricerca web locale (senza chiave)"), "")
            }
            .tint(Theme.signal)
            Text(T("開啟時，遇到最新資訊、新聞、天氣、價格或需要查證的事實問題，會先自動上網搜尋網頁與百科，再交給本地模型整理回答；也可以說「上網查 …」強制搜尋。關閉則純離線回答。",
                   "When on, fresh news, weather, prices or factual questions automatically search the web first and pass the results to the local model; prefix with “search …” to force a lookup. Turn off for pure offline mode.",
                   "Activado, busca automáticamente en la web noticias, clima o datos antes de responder con el modelo local.",
                   "Attivo: cerca sul web notizie, meteo o fatti prima di rispondere con il modello locale."))
                .font(.system(size: 12, weight: .medium)).foregroundColor(Theme.dim)
            // 成人模式：要確認滿 18 歲才打開
            Toggle(isOn: Binding(get: { vm.adultMode }, set: { on in if on { confirmAdult = true } else { vm.adultMode = false } })) {
                label(T("成人模式（18+）", "Adult mode (18+)", "Modo adulto (18+)", "Modalità adulti (18+)"), "")
            }
            .tint(Theme.neonPink)
            if vm.adultMode {
                Text(T("大腦會照下面的角色跟你聊，可以有成人內容。所有角色都是成年人、彼此自願，不寫真實存在的人。說「運勢」「命盤」還是會用命理回答。",
                       "The brain role-plays the character below and may include adult content. All characters are adults, everything is consensual, no real people.",
                       "El cerebro interpreta al personaje de abajo y puede incluir contenido adulto. Todos son adultos, todo es consentido.",
                       "Il cervello interpreta il personaggio qui sotto e può includere contenuti per adulti. Tutti adulti, tutto consensuale."))
                    .font(.system(size: 12, weight: .medium)).foregroundColor(Theme.dim)
                TextField(T("角色（例如：溫柔又有點壞的成年戀人小夜，25 歲）", "Character (e.g. a teasing adult lover, 25)",
                            "Personaje (p. ej. una amante adulta, 25)", "Personaggio (es. un'amante adulta, 25)"), text: $vm.roleCharacter, axis: .vertical)
                    .lineLimit(2...5)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(Theme.paper)
                    .padding(10)
                    .background(Theme.panelHi)
                HStack {
                    Spacer()
                    button(T("完成", "Done", "Listo", "Fatto"), color: Theme.panelHi) { hideKeyboard() }
                }
            }
            if store.readyModel != nil {
                button(vm.brainTesting ? T("測試中…", "Testing…", "Probando…", "Test in corso…") : T("測試大腦", "Test the brain", "Probar el cerebro", "Prova il cervello"),
                       color: Theme.hazard) { hideKeyboard(); if !vm.brainTesting { vm.testBrain() } }
                if !vm.brainTestResult.isEmpty {
                    Text(vm.brainTestResult).font(.system(size: 12, weight: .medium)).foregroundColor(Theme.paper).textSelection(.enabled)
                }
            }
        }
    }

    @ViewBuilder private func modelRow(_ m: ModelStore.Model) -> some View {
        let st = store.states[m.id] ?? .absent
        let chosen = store.selectedID == m.id
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text((chosen ? "● " : "○ ") + m.name).font(.system(size: 14, weight: .bold)).foregroundColor(Theme.paper)
                Spacer()
                Text(ModelStore.gb(m.bytes)).font(Theme.hud(12)).foregroundColor(Theme.dim)
            }
            switch st {
            case .absent:
                button(T("下載", "Download", "Descargar", "Scarica")) { store.selectedID = m.id; store.download(m) }
            case .downloading(let done, let total):
                ProgressView(value: total > 0 ? Double(done) / Double(total) : 0).tint(Theme.hazard)
                HStack {
                    Text("\(ModelStore.gb(done)) / \(ModelStore.gb(total))").font(Theme.hud(11)).foregroundColor(Theme.paper)
                    Spacer()
                    button(T("取消", "Cancel", "Cancelar", "Annulla"), color: Theme.panelHi) { store.cancel(m) }
                }
                Text(T("可以離開 App 做別的事，會在背景繼續下載，下載好會通知你。網路斷了會自動接著下載；從多工畫面把 App 滑掉會暫停，下次打開 App 會從斷掉的地方接著下載。",
                       "You can leave the app: it keeps downloading in the background and notifies you when done. If the connection drops it resumes by itself; if you swipe the app away it pauses and resumes next time you open it.",
                       "Puedes salir de la app: sigue descargando en segundo plano y te avisa al terminar.",
                       "Puoi uscire dall'app: continua a scaricare in background e ti avvisa alla fine."))
                    .font(.system(size: 11)).foregroundColor(Theme.dim).fixedSize(horizontal: false, vertical: true)
            case .ready:
                let on = chosen && vm.useBrain
                Toggle(isOn: Binding(get: { on }, set: { v in
                    if v {
                        store.selectedID = m.id
                        vm.useBrain = true
                        LocalBrain.shared.preload(modelPath: store.path(m).path)
                    } else {
                        vm.useBrain = false
                        LocalBrain.shared.unload()
                    }
                })) {
                    Text(on ? T("✓ 開啟中（手機上的 AI 在思考）", "✓ On", "✓ Activado", "✓ Attivo")
                            : T("已關閉", "Off", "Desactivado", "Disattivato"))
                        .font(.system(size: 13, weight: .black)).foregroundColor(on ? Theme.hazard : Theme.dim)
                }
                .tint(Theme.hazard)
                HStack {
                    Spacer()
                    button(T("刪除", "Delete", "Borrar", "Elimina"), color: Theme.neonPink) {
                        if chosen { LocalBrain.shared.unload() }
                        store.delete(m)
                    }
                }
            case .failed(let why):
                Text(why).font(.system(size: 12, weight: .medium)).foregroundColor(Theme.neonPink)
                button(T("繼續下載", "Resume", "Reanudar", "Riprendi")) { store.selectedID = m.id; store.download(m) }
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: - 元件

    private func section<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            TagLabel(text: title)
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(NotchedPanel(cut: 14).fill(Theme.panel.opacity(0.95)))
    }

    private func label(_ l: String, _ v: String) -> some View {
        HStack {
            Text(l).font(.system(size: 14, weight: .bold)).foregroundColor(Theme.paper)
            Spacer()
            Text(v).font(Theme.hud(13)).foregroundColor(Theme.hazard)
        }
    }

    private func info(_ k: String, _ v: String) -> some View {
        HStack(alignment: .top) {
            Text(k).font(Theme.hud(11)).foregroundColor(Theme.dim).frame(width: 96, alignment: .leading)
            Text(v).font(.system(size: 13, weight: .semibold)).foregroundColor(Theme.paper)
        }
    }

    private func slider(_ l: String, value: Binding<Float>, in r: ClosedRange<Float>, format: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            label(l, String(format: format, value.wrappedValue))
            Slider(value: value, in: r).tint(Theme.hazard)
        }
    }

    private func button(_ t: String, color: Color = Theme.hazard, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(t).font(.system(size: 14, weight: .black))
                .foregroundColor(color == Theme.panelHi ? Theme.paper : Theme.ink)
                .padding(.horizontal, 18).padding(.vertical, 8)
                .background(Slanted(skew: 7).fill(color))
        }
    }
}
