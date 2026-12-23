import Foundation

/// 介面語言。
///
/// 這份程式碼同時支援四種語言。預設版本開放繁體中文與英文；
/// 帶 `LOCALE_LATIN` 旗標建置時為西班牙文與義大利文；
/// 帶 `LOCALE_ALL` 旗標建置時四種語言全部開放，可在設定裡直接切換。
public enum Lang: String, CaseIterable, Codable, Sendable {
    case zh
    case en
    case es
    case it
    case ja

    public var title: String {
        switch self {
        case .zh: return "繁體中文"
        case .en: return "English"
        case .es: return "Español"
        case .it: return "Italiano"
        case .ja: return "日本語"
        }
    }

    /// 這個版本開放的語言。
    public static var available: [Lang] {
        // Myama JP は日本語専用版。言語切換は提供しない。
        return [.ja]
    }

    /// 找不到合適語言時的預設值。
    public static var fallback: Lang { available[0] }

    /// 對應到 App 裡的 .lproj 資料夾，也就是主畫面名稱存放的地方。
    public var bundleCode: String {
        switch self {
        case .zh: return "zh-Hant"
        case .en: return "en"
        case .es: return "es"
        case .it: return "it"
        case .ja: return "ja"
        }
    }

    /// 讓主畫面上的 App 名稱跟著 App 裡選的語言走。
    ///
    /// iOS 沒有讓 App 直接改主畫面名稱的方法：那個名稱是系統挑好 .lproj
    /// 之後從裡面讀出來的。系統挑哪一個 .lproj，看的是「這個 App 偏好的語言」，
    /// 而那個偏好就存在 App 自己的 AppleLanguages 設定裡。把選好的語言寫進去，
    /// 系統下次載入這個 App 的名稱時就會換成該語言的寫法。
    public func applyAsAppLanguage() {
        let d = UserDefaults.standard
        guard d.stringArray(forKey: "AppleLanguages")?.first != bundleCode else { return }
        d.set([bundleCode], forKey: "AppleLanguages")
    }

    /// 依系統語言推測，推測結果不在這個版本內時退回預設。
    public static func detect() -> Lang {
        let code = (Locale.preferredLanguages.first ?? "en").lowercased()
        let guess: Lang
        if code.hasPrefix("ja")      { guess = .ja }
        else if code.hasPrefix("zh") { guess = .zh }
        else if code.hasPrefix("es") { guess = .es }
        else if code.hasPrefix("it") { guess = .it }
        else                         { guess = .en }
        return available.contains(guess) ? guess : fallback
    }
}

/// 多語字串輔助。
///
/// 用法：`t("今日", "Today", "Hoy", "Oggi")` —— 各語言的文字並排寫在一起，方便對照。
/// 西／義文可以省略，省略時退回英文。
public struct T: Sendable {
    public let lang: Lang

    public init(_ lang: Lang) { self.lang = lang }

    /// 依目前語言取字串。
    public func callAsFunction(_ zh: String, _ en: String,
                               _ es: String? = nil, _ it: String? = nil) -> String {
        switch lang {
        case .zh: return zh
        case .en: return en
        case .es: return es ?? en
        case .it: return it ?? en
        case .ja: return T.jaUI[zh] ?? zh
        }
    }

    public var isZH: Bool { (lang == .zh || lang == .ja) }

    // MARK: - 領域詞彙

    /// 「5宮」／「Palace 5」／「Palacio 5」／「Palazzo 5」
    public func palace(_ n: Int) -> String {
        if lang == .ja { return "\(n)宮" }
        return self("\(n)宮", "Palace \(n)", "Palacio \(n)", "Palazzo \(n)")
    }

    /// 「5宮・桃花」／「Palace 5 · Peach Blossom」
    public func palaceNamed(_ n: Int) -> String {
        "\(palace(n))・\(Palace.shortName(n, lang: lang))"
    }

    /// 「金」／「Metal」／「Metal」／「Metallo」
    public func element(_ e: Element) -> String { e.name(lang) }

    /// 「壞」／「Adverse」／「Adverso」／「Avverso」
    public func verdict(_ v: Verdict) -> String { v.name(lang) }

    /// 「壞3因8」／「Adverse 3 from 8」
    public func reading(_ r: Reading) -> String { r.text(lang) }

    /// 判讀中間那個小字：「因」／「from」／「de」／「da」
    public var causeParticle: String { self("因", "from", "de", "da") }

    /// 「果」／「Effect」／「Efecto」／「Effetto」
    public var effectWord: String { self("果", "Effect", "Efecto", "Effetto") }
    /// 「因」／「Cause」／「Causa」／「Causa」
    public var causeWord: String { self("因", "Cause", "Causa", "Causa") }

    public var lifeNumber: String {
        self("靈數", "Life Number", "Número de Vida", "Numero di Vita")
    }
    public var lifePalace: String {
        self("命宮", "Life Palace", "Palacio de Vida", "Palazzo della Vita")
    }

    public var yearPillar: String {
        self("年柱", "Year Pillar", "Pilar del Año", "Pilastro dell'Anno")
    }
    public var monthPillar: String {
        self("月柱", "Month Pillar", "Pilar del Mes", "Pilastro del Mese")
    }
    public var dayPillar: String {
        self("日柱", "Day Pillar", "Pilar del Día", "Pilastro del Giorno")
    }

    /// 三柱寫法：中文用全形分號，其餘用斜線
    public func triple(_ t: Triple) -> String {
        self("\(t.year)；\(t.month)；\(t.day)", "\(t.year) / \(t.month) / \(t.day)")
    }

    /// 年份：「2026年」／「2026」
    public func year(_ y: Int) -> String { self("\(y)年", "\(y)") }

    /// 月份縮寫
    public func month(_ m: Int) -> String {
        let i = max(1, min(12, m)) - 1
        switch lang {
        case .ja: return "\(m)月"
        case .zh: return "\(m)月"
        case .en: return ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
                          "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][i]
        case .es: return ["ene", "feb", "mar", "abr", "may", "jun",
                          "jul", "ago", "sep", "oct", "nov", "dic"][i]
        case .it: return ["gen", "feb", "mar", "apr", "mag", "giu",
                          "lug", "ago", "set", "ott", "nov", "dic"][i]
        }
    }

    /// 日期：「2006年1月14日」／「14 Jan 2006」
    public func date(_ b: BirthDate) -> String {
        self("\(b.year)年\(b.month)月\(b.day)日",
             "\(b.day) \(month(b.month)) \(b.year)")
    }

    /// 年月柱的五行關係說明
    public func relation(_ r: Reading) -> String {
        if lang == .ja {
            let ey = element(r.yearElement); let em = element(r.monthElement)
            switch r.relation {
            case .same: return "ともに\(ey)"
            case .yearGeneratesMonth: return "\(ey)が\(em)を生む（年が月を生む）"
            case .monthGeneratesYear: return "\(em)が\(ey)を生む（月が年を生む）"
            case .yearControlsMonth: return "\(ey)が\(em)を剋す（年が月を剋す）"
            case .monthControlsYear: return "\(em)が\(ey)を剋す（月が年を剋す）"
            }
        }
        let ey = element(r.yearElement)
        let em = element(r.monthElement)
        let yearWord = self("年", "Year", "Año", "Anno")
        let monthWord = self("月", "Month", "Mes", "Mese")
        switch r.relation {
        case .same:
            return self("同為\(ey)", "both \(ey)", "ambos \(ey)", "entrambi \(ey)")
        case .yearGeneratesMonth:
            return self("\(ey)生\(em)（年生月）",
                        "\(ey) generates \(em) (\(yearWord) → \(monthWord))",
                        "\(ey) genera \(em) (\(yearWord) → \(monthWord))",
                        "\(ey) genera \(em) (\(yearWord) → \(monthWord))")
        case .monthGeneratesYear:
            return self("\(em)生\(ey)（月生年）",
                        "\(em) generates \(ey) (\(monthWord) → \(yearWord))",
                        "\(em) genera \(ey) (\(monthWord) → \(yearWord))",
                        "\(em) genera \(ey) (\(monthWord) → \(yearWord))")
        case .yearControlsMonth:
            return self("\(ey)剋\(em)（年剋月）",
                        "\(ey) controls \(em) (\(yearWord) → \(monthWord))",
                        "\(ey) domina \(em) (\(yearWord) → \(monthWord))",
                        "\(ey) domina \(em) (\(yearWord) → \(monthWord))")
        case .monthControlsYear:
            return self("\(em)剋\(ey)（月剋年）",
                        "\(em) controls \(ey) (\(monthWord) → \(yearWord))",
                        "\(em) domina \(ey) (\(monthWord) → \(yearWord))",
                        "\(em) domina \(ey) (\(monthWord) → \(yearWord))")
        }
    }

    /// 好／正／壞的一句話解釋
    public func verdictHint(_ v: Verdict) -> String {
        switch v {
        case .good:
            return self("年月相生", "Year and Month generate",
                        "el Año y el Mes se generan", "l'Anno e il Mese si generano")
        case .neutral:
            return self("年月同五行", "Year and Month share an element",
                        "el Año y el Mes comparten elemento",
                        "l'Anno e il Mese condividono l'elemento")
        case .bad:
            return self("年月相剋", "Year and Month control",
                        "el Año y el Mes se dominan", "l'Anno e il Mese si dominano")
        }
    }

    static let jaUI: [String: String] = [
        "一生大運": "生涯の大運",
        "不論出生年為何，命宮一律對應 2017 年。": "生まれ年にかかわらず、命宮はすべて2017年に対応します。",
        "九型人格": "エニアグラム",
        "九型人格資料庫": "エニアグラム資料集",
        "九型十二宮": "エニアグラム十二宮",
        "事情呈現出來的樣子": "物事の表れ方",
        "事情背後的起因": "物事の背後にある原因",
        "人格概述": "人格の概要",
        "今日": "今日",
        "今日運勢": "今日の運勢",
        "代號": "コード",
        "你的名字（可留空）": "あなたの名前（空欄可）",
        "依出生年（預設）": "生まれ年で判定（デフォルト）",
        "修改出生資料": "出生情報を編集",
        "儲存": "保存",
        "出生年落在命宮的下一個位置，與大運的排法一致。": "生まれ年は命宮の次の位置に入り、大運の並びと一致します。",
        "出生日期": "生年月日",
        "十二宮含義": "十二宮の意味",
        "十二宮盤": "十二宮盤",
        "十二宮矩陣": "十二宮マトリックス",
        "十二方面": "十二の側面",
        "取消": "キャンセル",
        "合盤": "相性診断",
        "合盤 · 雙人協同": "相性診断 · 二人の関係",
        "合盤十二宮": "相性診断の十二宮",
        "名字合盤": "名前で相性診断",
        "命盤": "命盤",
        "回到今年": "今年に戻る",
        "因 → 果": "因 → 果",
        "固定 2017 年錨點": "2017年を基準に固定",
        "大運": "大運",
        "大運十二方面": "大運の十二の側面",
        "宮": "宮",
        "宮位本身": "宮そのもの",
        "對方": "相手",
        "對方的出生資料": "相手の出生情報",
        "對方的名字": "相手の名前",
        "年": "年",
        "引動大運": "大運に作用",
        "引動本命": "本命に作用",
        "所有資料只存在本機，不會上傳任何伺服器。": "すべてのデータは端末内のみに保存され、サーバーへ送信されることはありません。",
        "整年的運勢": "一年の運勢",
        "日": "日",
        "日運": "日運",
        "晚上日運": "夜の日運",
        "更換合盤對象": "相性診断の相手を変更",
        "月": "月",
        "月運": "月運",
        "本命": "本命",
        "本命十二宮盤": "本命の十二宮盤",
        "本命資料": "本命情報",
        "本命資料會被刪除，無法復原。": "本命情報は削除され、復元できません。",
        "流年": "流年",
        "清除": "クリア",
        "清除全部資料": "すべてのデータを削除",
        "清除全部資料？": "すべてのデータを削除しますか？",
        "生日": "誕生日",
        "由這一年起算十二年": "この年から十二年間",
        "當前大運": "現在の大運",
        "白天日運": "昼の日運",
        "目前": "現在",
        "空洞命書 · 九型十二宮": "エニアグラム十二宮",
        "靈數": "霊数",
        "英文字母": "英字",
        "設定": "設定",
        "語言": "言語",
        "資料": "データ",
        "輸入出生日期 · 解析你的靈數人格與十二宮命盤": "生年月日を入力 · 霊数人格と十二宮命盤を読み解く",
        "這一段大運的十二個方面": "この大運期間の十二の側面",
        "這件事發生的場域": "その出来事が起こる場",
        "進入": "進む",
        "運程": "運勢の流れ",
        "運程 · 大運／流年／月運": "運勢の流れ · 大運／流年／月運",
        "選擇年份": "年を選択",
        "開始合盤": "相性診断を始める",
        "開始解析": "鑑定を始める",
    ]
}
