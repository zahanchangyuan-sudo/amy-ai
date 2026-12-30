import SwiftUI
import JiugongCore

// MARK: - 色彩與字體：夜墨底、香檳金、月光藍、餘燼紅

enum Theme {
    static let bg0 = Color(red: 0.055, green: 0.059, blue: 0.102)
    static let bg1 = Color(red: 0.102, green: 0.086, blue: 0.172)
    static let gold = Color(red: 0.851, green: 0.722, blue: 0.447)
    static let ivory = Color(red: 0.929, green: 0.902, blue: 0.839)
    static let mist = Color(red: 0.561, green: 0.541, blue: 0.620)
    static let moon = Color(red: 0.624, green: 0.718, blue: 0.788)
    static let ember = Color(red: 0.780, green: 0.420, blue: 0.380)

    static func color(_ v: Verdict) -> Color {
        switch v {
        case .good: return gold
        case .neutral: return moon
        case .bad: return ember
        }
    }

    static func serif(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}

// MARK: - 背景：漸層夜空 + 固定星點

struct Backdrop: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.bg0, Theme.bg1, Theme.bg0], startPoint: .top, endPoint: .bottom)
            StarField().opacity(0.55)
            RadialGradient(colors: [Theme.gold.opacity(0.08), .clear], center: .top, startRadius: 10, endRadius: 420)
        }
        .ignoresSafeArea()
    }
}

struct StarField: View {
    var body: some View {
        Canvas { ctx, size in
            var seed: UInt64 = 20260817
            func next() -> Double {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return Double(seed >> 33) / Double(UInt64(1) << 31)
            }
            for _ in 0..<90 {
                let x = CGFloat(next()) * size.width, y = CGFloat(next()) * size.height
                let r = CGFloat(0.4 + next() * 1.1)
                let a = 0.15 + next() * 0.6
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)), with: .color(Theme.ivory.opacity(a)))
            }
        }
    }
}

// MARK: - 卡片

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white.opacity(0.035)))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.gold.opacity(0.18), lineWidth: 0.8))
    }
}

extension View {
    func card() -> some View { modifier(CardStyle()) }
}

struct SectionTitle: View {
    let title: String
    var sub: String? = nil
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(title).font(Theme.serif(13, .semibold)).tracking(4).foregroundColor(Theme.gold)
            if let sub = sub { Text(sub).font(.system(size: 12)).foregroundColor(Theme.mist) }
            Spacer()
        }
        .padding(.top, 6)
    }
}

struct PageHeader: View {
    let title: String
    let sub: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(Theme.serif(34, .medium)).foregroundColor(Theme.ivory)
            Text(sub).font(.system(size: 13)).tracking(1).foregroundColor(Theme.mist)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }
}

/// 宮位小圓章
struct PalaceSeal: View {
    let palace: Int
    var color: Color = Theme.gold
    var size: CGFloat = 44
    var body: some View {
        ZStack {
            Circle().stroke(color.opacity(0.6), lineWidth: 0.8)
            Circle().inset(by: 4).stroke(color.opacity(0.2), lineWidth: 0.6)
            Text("\(palace)").font(Theme.serif(size * 0.42, .medium)).foregroundColor(color)
        }
        .frame(width: size, height: size)
    }
}

/// 一列的緊湊顯示：宮章 + 標題 + 判讀
struct RowLine: View {
    let row: Row
    var caption: String? = nil
    var body: some View {
        HStack(spacing: 14) {
            PalaceSeal(palace: row.palace, color: Theme.color(row.reading.verdict), size: 40)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("\(row.palace)宮 · \(Lore.name(row.palace))").font(Theme.serif(16)).foregroundColor(Theme.ivory)
                    if let caption = caption {
                        Text(caption).font(.system(size: 11)).foregroundColor(Theme.mist)
                    }
                }
                Text("\(row.reading.verdict.label)\(row.reading.result)「\(Lore.name(row.reading.result))」 因\(row.reading.cause)「\(Lore.name(row.reading.cause))」")
                    .font(.system(size: 12.5))
                    .foregroundColor(Theme.color(row.reading.verdict))
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.system(size: 11)).foregroundColor(Theme.mist.opacity(0.6))
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}

struct Hairline: View {
    var body: some View { Rectangle().fill(Theme.gold.opacity(0.12)).frame(height: 0.6) }
}

// MARK: - 日期工具

struct Today {
    let y: Int, m: Int, d: Int, weekday: Int
    static func now() -> Today {
        let cal = Calendar(identifier: .gregorian)
        let c = cal.dateComponents([.year, .month, .day, .weekday], from: Date())
        return Today(y: c.year ?? 2026, m: c.month ?? 1, d: c.day ?? 1, weekday: c.weekday ?? 1)
    }
    var weekdayText: String { ["日", "一", "二", "三", "四", "五", "六"][(weekday - 1) % 7] }
}

extension BirthDate {
    init(date: Date) {
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        self.init(year: c.year ?? 2000, month: c.month ?? 1, day: c.day ?? 1)
    }
    var date: Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: year, month: month, day: day)) ?? Date()
    }
}

/// 打開詳情用的包裝（同一個 index 可能來自不同的盤）
struct RowPick: Identifiable {
    let id = UUID()
    let title: String
    let row: Row
}
