import SwiftUI

enum Lang: String, CaseIterable, Identifiable {
    case zh, en, it, es

    var id: String { rawValue }

    var index: Int {
        switch self {
        case .zh: return 0
        case .en: return 1
        case .it: return 2
        case .es: return 3
        }
    }

    var displayName: String {
        switch self {
        case .zh: return "繁體中文"
        case .en: return "English"
        case .it: return "Italiano"
        case .es: return "Español"
        }
    }

    var locale: Locale {
        switch self {
        case .zh: return Locale(identifier: "zh_Hant")
        case .en: return Locale(identifier: "en")
        case .it: return Locale(identifier: "it")
        case .es: return Locale(identifier: "es")
        }
    }

    func t(_ key: String) -> String {
        Strings.table[key]?[index] ?? key
    }

    // MARK: 宮位

    func palace(_ p: Int) -> String {
        self == .zh ? "\(p)宮" : "\(t("house")) \(p)"
    }

    func palaceTitle(_ p: Int) -> String {
        "\(palace(p)) · \(ContentData.palaces[index][p - 1].0)"
    }

    func keywords(_ p: Int) -> [String] {
        ContentData.palaces[index][p - 1].1
    }

    /// 列表摘要：略過與宮名相同的關鍵詞，取前幾個
    func summary(_ p: Int, count: Int = 4) -> String {
        let name = ContentData.palaces[index][p - 1].0
        return keywords(p).filter { $0 != name }.prefix(count).joined(separator: listSeparator)
    }

    var listSeparator: String { self == .zh ? "、" : ", " }

    func element(_ e: Element) -> String {
        let names: [Element: [String]] = [
            .metal: ["金", "Metal", "Metallo", "Metal"],
            .wood: ["木", "Wood", "Legno", "Madera"],
            .water: ["水", "Water", "Acqua", "Agua"],
            .fire: ["火", "Fire", "Fuoco", "Fuego"],
            .earth: ["土", "Earth", "Terra", "Tierra"],
        ]
        return names[e]![index]
    }

    func verdict(_ v: Verdict) -> String {
        let names: [Verdict: [String]] = [
            .good: ["好", "Good", "Buono", "Bueno"],
            .bad: ["壞", "Bad", "Cattivo", "Malo"],
            .upright: ["正", "Neutral", "Neutro", "Neutro"],
        ]
        return names[v]![index]
    }

    // MARK: 日期

    func year(_ y: Int) -> String { self == .zh ? "\(y)年" : String(y) }

    func month(_ m: Int) -> String {
        Formatters.months(self)[m - 1]
    }

    func date(_ d: Date) -> String {
        Formatters.long(self).string(from: d)
    }

    func age(_ n: Int) -> String {
        switch self {
        case .zh: return "\(n)歲"
        case .en: return "Age \(n)"
        case .it: return "\(n) anni"
        case .es: return "\(n) años"
        }
    }

    func years(_ n: Int) -> String {
        switch self {
        case .zh: return "\(n)年"
        case .en: return n == 1 ? "1 year" : "\(n) years"
        case .it: return n == 1 ? "1 anno" : "\(n) anni"
        case .es: return n == 1 ? "1 año" : "\(n) años"
        }
    }

    func monthFortuneTitle(_ m: Int) -> String {
        self == .zh ? "\(m)月月運" : "\(month(m)) · \(t("seg.month"))"
    }

    func nthMonth(_ y: Int, _ m: Int) -> String {
        self == .zh ? "\(y)年 第\(m)個月" : "\(month(m)) \(y)"
    }

    /// 大運說明：副標與內文
    func majorExplanation(lifeNumber: Int, position: Int, birthYear: Int, firstLength: Int) -> (String, String) {
        switch self {
        case .zh:
            return ("靈數 \(lifeNumber) → 出生年落在九宮第 \(position) 位",
                    "第一段大運自出生年 \(birthYear) 起，走到九宮循環的第 9 位為止（共 \(firstLength) 年）；之後每一段固定九年。每段大運取「起始那一年的流年」作為整段的運勢。")
        case .en:
            return ("Life number \(lifeNumber) → your birth year sits at position \(position) of 9",
                    "The first pillar starts in \(birthYear) and runs until position 9 of the nine-step loop (\(years(firstLength))). Every later pillar lasts nine years. Each pillar takes the yearly reading of its first year.")
        case .it:
            return ("Numero vitale \(lifeNumber) → l'anno di nascita è in posizione \(position) su 9",
                    "Il primo pilastro parte dal \(birthYear) e arriva alla posizione 9 del giro di nove (\(years(firstLength))). Ogni pilastro successivo dura nove anni e prende la lettura annuale del suo primo anno.")
        case .es:
            return ("Número de vida \(lifeNumber) → tu año de nacimiento está en la posición \(position) de 9",
                    "El primer pilar empieza en \(birthYear) y llega hasta la posición 9 del ciclo de nueve (\(years(firstLength))). Cada pilar siguiente dura nueve años y toma la lectura anual de su primer año.")
        }
    }

    func activationNote(year: Int, palace: Int, period: ClosedRange<Int>) -> String {
        let range = "\(period.lowerBound)–\(period.upperBound)"
        switch self {
        case .zh: return "\(year)年走\(palace)宮，引動大運 \(range) 十二方面中「因 \(palace)」的方面。"
        case .en: return "In \(year) you walk House \(palace), which activates the aspects of the \(range) pillar whose cause is \(palace)."
        case .it: return "Nel \(year) percorri la Casa \(palace): si attivano gli aspetti del pilastro \(range) con causa \(palace)."
        case .es: return "En \(year) recorres la Casa \(palace): se activan los aspectos del pilar \(range) con causa \(palace)."
        }
    }

    func majorActivationNote(period: ClosedRange<Int>, palace: Int) -> String {
        let range = "\(period.lowerBound)–\(period.upperBound)"
        switch self {
        case .zh: return "大運 \(range) 走\(palace)宮，引動本命盤中「因 \(palace)」的宮位。"
        case .en: return "The \(range) pillar walks House \(palace), activating the natal houses whose cause is \(palace)."
        case .it: return "Il pilastro \(range) percorre la Casa \(palace): si attivano le case natali con causa \(palace)."
        case .es: return "El pilar \(range) recorre la Casa \(palace): se activan las casas natales con causa \(palace)."
        }
    }

    /// 判讀文字：壞12因7
    func readingText(_ r: Reading) -> String {
        self == .zh ? "\(verdict(r.verdict))\(r.result)因\(r.cause)"
                    : "\(verdict(r.verdict)) \(r.result) · \(t("cause")) \(r.cause)"
    }

    func happensIn(_ p: Int) -> String {
        switch self {
        case .zh: return "發生在 \(palaceTitle(p))"
        case .en: return "Happens in \(palaceTitle(p))"
        case .it: return "Avviene in \(palaceTitle(p))"
        case .es: return "Ocurre en \(palaceTitle(p))"
        }
    }

    // MARK: 九型人格

    func enneagramType(_ n: Int) -> EnneagramType {
        ContentData.enneagram[index][n - 1]
    }

    func typeLabel(_ n: Int) -> String {
        if self == .zh {
            let numerals = ["一", "二", "三", "四", "五", "六", "七", "八", "九"]
            return "第\(numerals[n - 1])型"
        }
        return "\(t("type")) \(n)"
    }
}

/// 日期格式器建立成本高，每種語言只建一次
private enum Formatters {
    private static var longCache: [Lang: DateFormatter] = [:]
    private static var monthCache: [Lang: [String]] = [:]

    static func long(_ lang: Lang) -> DateFormatter {
        if let f = longCache[lang] { return f }
        let f = DateFormatter()
        f.locale = lang.locale
        f.calendar = Calendar(identifier: .gregorian)
        f.dateStyle = .long
        longCache[lang] = f
        return f
    }

    static func months(_ lang: Lang) -> [String] {
        if let m = monthCache[lang] { return m }
        let f = DateFormatter()
        f.locale = lang.locale
        let m = f.standaloneMonthSymbols.map { $0.capitalized(with: lang.locale) }
        monthCache[lang] = m
        return m
    }
}

struct EnneagramType {
    let number: Int
    let name: String
    let tagline: String
    let overview: String
    let background: String
    let behavior: String
    let growth: String
    let stress: String
    let healthy: [String]
    let average: [String]
    let unhealthy: [String]

    /// 成長與壓力時分別走向的型
    var growthType: Int { [7, 4, 6, 1, 8, 9, 5, 2, 3][number - 1] }
    var stressType: Int { [4, 8, 9, 2, 7, 3, 1, 5, 6][number - 1] }
}

private struct LangKey: EnvironmentKey {
    static let defaultValue: Lang = .zh
}

extension EnvironmentValues {
    var lang: Lang {
        get { self[LangKey.self] }
        set { self[LangKey.self] = newValue }
    }
}

enum Strings {
    // 順序：繁中、英、義、西
    static let table: [String: [String]] = [
        "tab.today": ["今日", "Today", "Oggi", "Hoy"],
        "tab.chart": ["命盤", "Chart", "Tema", "Carta"],
        "tab.forecast": ["運程", "Forecast", "Previsioni", "Pronóstico"],
        "tab.match": ["合盤", "Match", "Affinità", "Afinidad"],
        "tab.settings": ["設定", "Settings", "Impostazioni", "Ajustes"],
        "house": ["宮", "House", "Casa", "Casa"],
        "type": ["型", "Type", "Tipo", "Tipo"],
        "natal": ["本命", "Natal", "Natale", "Natal"],
        "lifeNumber": ["靈數", "Life number", "Numero vitale", "Número de vida"],
        "lifePalace": ["命宮", "Life house", "Casa della vita", "Casa de vida"],
        "daily": ["日運", "Today's houses", "Case di oggi", "Casas de hoy"],
        "day": ["白天", "Daytime", "Giorno", "Día"],
        "night": ["晚上", "Night", "Notte", "Noche"],
        "thisMonth": ["本月", "This month", "Questo mese", "Este mes"],
        "thisYear": ["今年", "This year", "Quest'anno", "Este año"],
        "major": ["大運", "Pillars", "Pilastri", "Pilares"],
        "majorOne": ["大運", "Pillar", "Pilastro", "Pilar"],
        "yearly": ["流年", "Year", "Anno", "Año"],
        "monthly": ["流月", "Months", "Mesi", "Meses"],
        "twelve": ["十二宮盤", "The twelve houses", "Le dodici case", "Las doce casas"],
        "meanings": ["十二宮含義", "House meanings", "Significato delle case", "Significado de las casas"],
        "enneagram": ["九型人格", "Enneagram", "Enneagramma", "Eneagrama"],
        "yourType": ["你的類型", "Your type", "Il tuo tipo", "Tu tipo"],
        "tapHint": ["點任一列可看詳細。", "Tap any row for details.", "Tocca una riga per i dettagli.", "Toca una fila para ver los detalles."],
        "me": ["我", "Me", "Io", "Yo"],
        "partner": ["對方", "Partner", "Partner", "Pareja"],
        "matchNumber": ["合盤靈數", "Match number", "Numero di coppia", "Número de pareja"],
        "matchChart": ["合盤十二宮", "Match houses", "Case di coppia", "Casas de pareja"],
        "birthday": ["生日", "Birthday", "Compleanno", "Cumpleaños"],
        "yourBirthday": ["你的生日", "Your birthday", "Il tuo compleanno", "Tu cumpleaños"],
        "partnerBirth": ["對方的生日", "Partner's birthday", "Compleanno del partner", "Cumpleaños de la pareja"],
        "partnerBirthday": ["對方生日", "Partner's birthday", "Compleanno del partner", "Cumpleaños de tu pareja"],
        "done": ["完成", "Done", "Fine", "Listo"],
        "language": ["語言", "Language", "Lingua", "Idioma"],
        "profile": ["個人資料", "Profile", "Profilo", "Perfil"],
        "reference": ["參考", "Reference", "Riferimenti", "Referencias"],
        "about": ["關於", "About", "Informazioni", "Acerca de"],
        "version": ["版本", "Version", "Versione", "Versión"],
        "result": ["結果", "Result", "Risultato", "Resultado"],
        "cause": ["因", "Cause", "Causa", "Causa"],
        "causeShort": ["因", "cause", "causa", "causa"],
        "now": ["目前", "Now", "Ora", "Ahora"],
        "overview": ["概述", "Overview", "Panoramica", "Resumen"],
        "background": ["形成性格的背景", "Background", "Origini", "Origen"],
        "behavior": ["外在表現", "Outward behavior", "Comportamento", "Comportamiento"],
        "growth": ["處於安定和人格提升時", "In growth", "In crescita", "En crecimiento"],
        "stress": ["處於壓力和自我防衛時", "Under stress", "Sotto stress", "Bajo estrés"],
        "healthy": ["健康的特點", "Healthy traits", "Tratti sani", "Rasgos sanos"],
        "average": ["一般的特點", "Average traits", "Tratti comuni", "Rasgos comunes"],
        "unhealthy": ["不健康的特點", "Unhealthy traits", "Tratti non sani", "Rasgos no sanos"],
        "towards": ["走向", "Moves toward", "Va verso il", "Va hacia el"],
        "dayCard": ["白天日運", "Daytime house", "Casa del giorno", "Casa del día"],
        "nightCard": ["晚上日運", "Night house", "Casa della notte", "Casa de la noche"],
        "base12": ["十二進制", "Base 12", "Base 12", "Base 12"],
        "base9": ["九進制", "Base 9", "Base 9", "Base 9"],
        "date": ["日期", "Date", "Data", "Fecha"],
        "unnamed": ["未命名", "Unnamed", "Senza nome", "Sin nombre"],
        "name": ["稱呼", "Name", "Nome", "Nombre"],
        "namePlaceholder": ["例如：自己", "e.g. Me", "es. Io", "p. ej. Yo"],
        "resultShort": ["果", "Result", "Risultato", "Resultado"],
        "lifetime": ["一生大運", "Lifetime pillars", "Pilastri della vita", "Pilares de la vida"],
        "lifetimeNote": ["每段寬度即年數，外框是現在所處的一段", "Width shows the years; the outlined block is now",
                         "La larghezza indica gli anni; il blocco evidenziato è l'attuale", "El ancho indica los años; el bloque resaltado es el actual"],
        "howMajor": ["大運怎麼排", "How pillars work", "Come funzionano i pilastri", "Cómo funcionan los pilares"],
        "fromYear": ["由這一年起算十二年", "Twelve years from", "Dodici anni dal", "Doce años desde"],
        "pickYear": ["選擇年份", "Choose a year", "Scegli un anno", "Elige un año"],
        "partnerData": ["對方的名字", "Partner's name", "Nome del partner", "Nombre de la pareja"],
        "rematch": ["重新合盤", "Match again", "Ricomincia", "Volver a calcular"],
        "nameMatch": ["開始合盤", "Start match", "Inizia", "Empezar"],
        "nameMatchTitle": ["名字合盤", "Name reading", "Lettura del nome", "Lectura del nombre"],
        "natalData": ["本命資料", "Your details", "I tuoi dati", "Tus datos"],
        "editBirth": ["修改出生資料", "Edit birth details", "Modifica i dati di nascita", "Editar datos de nacimiento"],
        "guide": ["說明", "Guide", "Guida", "Guía"],
        "seg.major": ["大運", "Pillar", "Pilastri", "Pilares"],
        "seg.year": ["流年", "Yearly", "Annuale", "Anual"],
        "seg.month": ["月運", "Monthly", "Mensile", "Mensual"],
        "profileEdit": ["出生資料", "Birth details", "Dati di nascita", "Datos de nacimiento"],
        "yearNatalActivation": ["流年引動本命", "Natal houses activated this year", "Case natali attivate quest'anno", "Casas natales activadas este año"],
        "aspects": ["大運十二方面", "Twelve aspects", "Dodici aspetti", "Doce aspectos"],
        "aspectsNote": ["這一段大運的十二個方面", "The twelve aspects of this pillar", "I dodici aspetti di questo pilastro", "Los doce aspectos de este pilar"],
        "noActivation": ["這一年沒有引動任何方面", "No aspect is activated this year", "Nessun aspetto attivato quest'anno", "Ningún aspecto se activa este año"],
        "viewAspects": ["查看大運十二方面", "See all twelve aspects", "Vedi i dodici aspetti", "Ver los doce aspectos"],
        "activeTag": ["引動", "ACTIVE", "ATTIVO", "ACTIVO"],
        "natalActivation": ["本命引動", "Natal activations", "Attivazioni natali", "Activaciones natales"],
        "majorActivation": ["大運引動", "Pillar activations", "Attivazioni del pilastro", "Activaciones del pilar"],
        "noNatalActivation": ["這段大運沒有引動本命盤的宮位", "This pillar activates no natal house", "Questo pilastro non attiva case natali", "Este pilar no activa casas natales"],
        "membership": ["會員", "Membership", "Abbonamento", "Membresía"],
        "fullVersion": ["完整版", "Full version", "Versione completa", "Versión completa"],
        "fullNote": ["這個版本沒有付費機制，全部功能都開放。", "There are no payments in this version; every feature is open.",
                     "Questa versione non ha pagamenti: tutte le funzioni sono aperte.", "Esta versión no tiene pagos: todas las funciones están abiertas."],
        "langNote": ["切換後介面會立即換成這個語言。", "The app switches to this language right away.",
                     "L'app passa subito a questa lingua.", "La app cambia a este idioma de inmediato."],
        "preferences": ["偏好", "Preferences", "Preferenze", "Preferencias"],
        "save": ["儲存", "Save", "Salva", "Guardar"],
        "storage": ["儲存", "Storage", "Archiviazione", "Almacenamiento"],
        "clearAll": ["清除全部資料", "Erase all data", "Cancella tutti i dati", "Borrar todos los datos"],
        "clearConfirm": ["確定要清除全部資料嗎？", "Erase all data?", "Cancellare tutti i dati?", "¿Borrar todos los datos?"],
        "cancel": ["取消", "Cancel", "Annulla", "Cancelar"],
        "privacyNote": ["所有資料只存在本機，不會上傳任何伺服器。", "All data stays on this device and is never uploaded.",
                        "Tutti i dati restano su questo dispositivo e non vengono mai caricati.", "Todos los datos se quedan en este dispositivo y nunca se suben."],
        "resultNote": ["事情呈現出來的樣子", "How it shows up", "Come si manifesta", "Cómo se manifiesta"],
        "causeNote": ["事情背後的起因", "What lies behind it", "Cosa c'è dietro", "Lo que hay detrás"],
        "selfPalace": ["發生在", "Happens in", "Avviene in", "Ocurre en"],
        "selfNote": ["這件事發生的場域", "Where it happens", "Dove avviene", "Dónde ocurre"],
        "causeEffect": ["因果", "Cause & result", "Causa ed effetto", "Causa y efecto"],
    ]
}
