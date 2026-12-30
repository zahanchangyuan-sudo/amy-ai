import SwiftUI

struct RegisterView: View {
    @EnvironmentObject var state: AppState
    @State private var name = ""
    @State private var date = Calendar(identifier: .gregorian).date(from: DateComponents(year: 2000, month: 1, day: 1)) ?? Date()
    @State private var reveal: Profile?

    var body: some View {
        let t = state.t
        ZStack {
            ZBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    TVBot(size: 104)
                        .padding(.top, 18)
                        .popIn()
                    GlitchText(text: "HOLLOW FATE", font: Z.display(58))
                        .popIn(0.05)
                    HStack(spacing: 8) {
                        Text(t("九型十二宮", "Nine & Twelve", "Nueve y Doce", "Nove e Dodici"))
                            .font(Z.heavy(20)).foregroundColor(Z.green).skew()
                    }
                    .popIn(0.1)
                    Text(t("輸入出生日期 · 解析你的靈數人格與十二宮命盤",
                           "Enter your birth date to decode your type and twelve-palace chart",
                           "Introduce tu fecha de nacimiento para descifrar tu tipo y tu carta",
                           "Inserisci la data di nascita per decifrare il tuo tipo e la tua carta"))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Z.dim)
                        .multilineTextAlignment(.center)
                        .popIn(0.12)

                    LangPicker()
                        .popIn(0.14)

                    VStack(alignment: .leading, spacing: 14) {
                        SectionHeader(index: "01", title: t("代號", "Codename", "Nombre", "Nome"), en: "CODENAME")
                        ZTextField(placeholder: t("你的名字（可留空）", "Your name (optional)", "Tu nombre (opcional)", "Il tuo nome (facoltativo)"),
                                   text: $name)
                        SectionHeader(index: "02", title: t("出生日期", "Date of birth", "Fecha de nacimiento", "Data di nascita"),
                                      en: "DATE OF BIRTH", accent: Z.yellow)
                        BirthWheel(date: $date, lang: state.lang)
                    }
                    .zPanel()
                    .popIn(0.16)

                    ZButton(title: t("開始解析", "Start", "Empezar", "Inizia")) {
                        withAnimation(.easeOut(duration: 0.2)) {
                            reveal = Profile(name: name, date: date)
                        }
                    }
                    .popIn(0.22)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 40)
            }
            .onAppear {
                if Demo.reveal { reveal = Demo.profile }
            }

            if let r = reveal {
                RevealView(profile: r) {
                    Haptics.success()
                    withAnimation(.easeInOut(duration: 0.35)) { state.owner = r }
                }
                .transition(.opacity)
                .zIndex(2)
            }
        }
    }
}

struct LangPicker: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Lang.available, id: \.self) { l in
                let on = l == state.lang
                Button {
                    Haptics.tap()
                    withAnimation(.easeOut(duration: 0.2)) { state.lang = l }
                } label: {
                    Text(verbatim: l.short)
                        .font(Z.display(16))
                        .foregroundColor(on ? Z.paper : Z.dim)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(Parallelogram(slant: 6).fill(on ? Z.ink : Z.panel))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

extension Lang {
    var short: String {
        switch self {
        case .zh: return "中文"
        case .en: return "EN"
        case .es: return "ES"
        case .it: return "IT"
        }
    }
}

/// 解析動畫：三柱逐一落下，最後大數字砸下來。
struct RevealView: View {
    @EnvironmentObject var state: AppState
    let profile: Profile
    var onDone: () -> Void

    @State private var step = 0
    @State private var flash = 0.0
    @State private var shake: CGFloat = 0

    var body: some View {
        let t = state.t
        let lang = state.lang
        let d = profile.destiny(anchor: state.yearAnchor)
        let type = Enneagram.type(forLifeNumber: d.lifeNumber)
        let accent = Z.typeColor(type)
        let parts: [(String, String)] = [
            (t("年", "YEAR", "AÑO", "ANNO"), "\(profile.birth.year)"),
            (t("月", "MONTH", "MES", "MESE"), "\(profile.birth.month)"),
            (t("日", "DAY", "DÍA", "GIORNO"), "\(profile.birth.day)"),
        ]

        ZStack {
            Z.bg.ignoresSafeArea()
            HalftoneField(color: accent.opacity(0.14), spacing: 12)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer()
                if step < 5 {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("DECODING BIRTH SIGNAL")
                            .font(Z.mono(11))
                            .foregroundColor(Z.dim)
                        HStack(spacing: 10) {
                            ForEach(0..<3, id: \.self) { i in
                                VStack(spacing: 4) {
                                    Text(parts[i].0)
                                        .font(.system(size: 11, weight: .heavy))
                                        .foregroundColor(Z.dim)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.6)
                                    Text(verbatim: step > i ? parts[i].1 : "····")
                                        .font(Z.display(i == 0 ? 40 : 48))
                                        .foregroundColor(step > i ? Z.green : Z.line)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.5)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(CutCornerShape(tl: 0, tr: 10, br: 0, bl: 10).fill(Z.panel))
                                .overlay(CutCornerShape(tl: 0, tr: 10, br: 0, bl: 10)
                                    .stroke(step > i ? Z.lime : Z.line, lineWidth: 1.5))
                            }
                        }
                        if step > 3 {
                            HStack {
                                SkewTag(text: t.lifeNumber, bg: accent)
                                Spacer()
                                Text(verbatim: "\(d.lifeNumber)")
                                    .font(Z.display(44))
                                    .foregroundColor(accent)
                            }
                            .transition(.move(edge: .leading).combined(with: .opacity))
                        }
                    }
                    .zPanel(accent)
                    .padding(.horizontal, 20)
                } else {
                    VStack(spacing: 4) {
                        ZStack {
                            Text(verbatim: "\(type)")
                                .font(Z.display(250))
                                .foregroundColor(Z.pink)
                                .offset(x: 10, y: 10)
                            Text(verbatim: "\(type)")
                                .font(Z.display(250))
                                .foregroundColor(accent)
                        }
                        .frame(height: 230)
                        .transition(.scale(scale: 3.2).combined(with: .opacity))
                        SkewTag(text: "LIFE NUMBER \(d.lifeNumber)  →  " + Enneagram.label(type, lang: lang).uppercased(), bg: Z.ink, size: 12)
                        Text(Enneagram.name(type, lang: lang))
                            .font(Z.heavy(lang == .zh ? 46 : 34))
                            .foregroundColor(Z.text)
                            .skew()
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.6)
                            .padding(.top, 10)
                        Text(Enneagram.tagline(type, lang: lang))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(accent)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }
                    .offset(x: shake)
                }
                Spacer()
                if step >= 6 {
                    ZButton(title: t("進入", "Enter", "Entrar", "Entra"), color: accent) {
                        onDone()
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            Color.white.opacity(flash).ignoresSafeArea().allowsHitTesting(false)
        }
        .task {
            for i in 1...4 {
                try? await Task.sleep(nanoseconds: 420_000_000)
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { step = i }
                Haptics.tap()
            }
            try? await Task.sleep(nanoseconds: 650_000_000)
            flash = 0.85
            withAnimation(.spring(response: 0.38, dampingFraction: 0.55)) { step = 5 }
            withAnimation(.easeOut(duration: 0.6)) { flash = 0 }
            Haptics.heavy()
            for s in [14.0, -11.0, 7.0, -4.0, 0.0] {
                withAnimation(.linear(duration: 0.05)) { shake = CGFloat(s) }
                try? await Task.sleep(nanoseconds: 50_000_000)
            }
            try? await Task.sleep(nanoseconds: 450_000_000)
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { step = 6 }
        }
    }
}

struct ProfileEditor: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var date: Date

    init(profile: Profile) {
        _name = State(initialValue: profile.name)
        _date = State(initialValue: profile.date)
    }

    var body: some View {
        let t = state.t
        ZStack {
            ZBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top) {
                        ScreenHeader(en: "EDIT PROXY", zh: t("修改出生資料", "Edit birth details", "Editar datos", "Modifica dati"), code: "SYSTEM")
                        Spacer()
                        CloseButton { dismiss() }
                    }
                    VStack(alignment: .leading, spacing: 14) {
                        SectionHeader(index: "01", title: t("代號", "Codename", "Nombre", "Nome"), en: "CODENAME")
                        ZTextField(placeholder: t("你的名字（可留空）", "Your name (optional)", "Tu nombre (opcional)", "Il tuo nome (facoltativo)"),
                                   text: $name)
                        SectionHeader(index: "02", title: t("出生日期", "Date of birth", "Fecha de nacimiento", "Data di nascita"),
                                      en: "DATE OF BIRTH", accent: Z.yellow)
                        BirthWheel(date: $date, lang: state.lang)
                    }
                    .zPanel()
                    ZButton(title: t("儲存", "Save", "Guardar", "Salva")) {
                        var p = state.owner ?? Profile(name: name, date: date)
                        p.name = name
                        p.birth = BirthDate(date, calendar: Calendar(identifier: .gregorian))
                        state.owner = p
                        dismiss()
                    }
                }
                .padding(18)
            }
        }
    }
}

struct CloseButton: View {
    var icon = "xmark"
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .black))
                .foregroundColor(Z.paper)
                .frame(width: 38, height: 38)
                .background(CutCornerShape(tl: 0, tr: 10, br: 0, bl: 10).fill(Z.ink))
        }
        .buttonStyle(PressStyle())
    }
}

