import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var state: AppState
    let owner: Profile
    let destiny: Destiny
    @State private var editing = false
    @State private var confirmReset = false
    @State private var openPalace: Int?

    var body: some View {
        let t = state.t
        let lang = state.lang
        ScreenScaffold {
            ScreenHeader(en: "SYSTEM", zh: t("設定", "Settings", "Ajustes", "Impostazioni"), code: "CONFIG", accent: Z.ink)

            // 本人資料
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(index: "01", title: t("本命資料", "Your birth details", "Tus datos de nacimiento", "I tuoi dati di nascita"),
                              en: "PROXY DATA")
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(owner.displayName(lang)).font(Z.heavy(20)).foregroundColor(Z.text)
                        Text(t.date(owner.birth)).font(Z.mono(11)).foregroundColor(Z.dim)
                    }
                    Spacer()
                    VStack(spacing: 0) {
                        Text(t.lifeNumber).font(.system(size: 9, weight: .heavy)).foregroundColor(Z.dim)
                        Text(verbatim: "\(destiny.lifeNumber)").font(Z.display(34)).foregroundColor(Z.typeColor(destiny.lifeNumber))
                    }
                }
                Button {
                    Haptics.tap()
                    editing = true
                } label: {
                    rowLabel(icon: "pencil", text: t("修改出生資料", "Edit birth details", "Editar datos de nacimiento", "Modifica i dati di nascita"))
                }
                .buttonStyle(PressStyle())
            }
            .zPanel()

            // 語言
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(index: "02", title: t("語言", "Language", "Idioma", "Lingua"), en: "LANGUAGE", accent: Z.cyan)
                ForEach(Lang.available, id: \.self) { l in
                    choice(l.title, on: l == state.lang, color: Z.cyan) { state.lang = l }
                }
            }
            .zPanel(Z.cyan)

            // 十二宮含義
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(index: "", title: t("十二宮含義", "Meanings of the twelve palaces", "Significados de los doce palacios", "Significati dei dodici palazzi"),
                              en: "", accent: Z.lime)
                ForEach(1...12, id: \.self) { n in
                    PalaceIndexRow(palace: n, open: openPalace == n) {
                        Haptics.tap()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                            openPalace = openPalace == n ? nil : n
                        }
                    }
                }
            }
            .zPanel()

            // 清除
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(index: "03", title: t("資料", "Data", "Datos", "Dati"), en: "STORAGE", accent: Z.pink)
                Button {
                    Haptics.tap()
                    confirmReset = true
                } label: {
                    rowLabel(icon: "trash", text: t("清除全部資料", "Erase all data", "Borrar todos los datos", "Cancella tutti i dati"), color: Z.pink)
                }
                .buttonStyle(PressStyle())
                Text(t("所有資料只存在本機，不會上傳任何伺服器。", "Everything is stored on this device only and is never sent to any server.",
                       "Todo se guarda solo en este dispositivo y nunca se envía a ningún servidor.",
                       "Tutto è salvato solo su questo dispositivo e non viene mai inviato a un server."))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Z.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .zPanel(Z.pink)

            Text("HOLLOW FATE · NINE & TWELVE")
                .font(Z.mono(10))
                .foregroundColor(Z.dim)
                .frame(maxWidth: .infinity)
        }
        .sheet(isPresented: $editing) {
            ProfileEditor(profile: owner).environmentObject(state)
        }
        .alert(t("清除全部資料？", "Erase all data?", "¿Borrar todos los datos?", "Cancellare tutti i dati?"), isPresented: $confirmReset) {
            Button(t("清除", "Erase", "Borrar", "Cancella"), role: .destructive) { state.reset() }
            Button(t("取消", "Cancel", "Cancelar", "Annulla"), role: .cancel) {}
        } message: {
            Text(t("本命資料會被刪除，無法復原。", "Your birth details will be deleted. This cannot be undone.",
                   "Se borrarán tus datos de nacimiento. No se puede deshacer.",
                   "I tuoi dati di nascita verranno eliminati. L'operazione non è reversibile."))
        }
    }

    private func rowLabel(icon: String, text: String, color: Color = Z.lime) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .black))
                .foregroundColor(Z.ink)
                .frame(width: 28, height: 28)
                .background(Parallelogram(slant: 4).fill(color))
            Text(text).font(Z.heavy(15)).foregroundColor(Z.text)
            Spacer()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Parallelogram(slant: 6).fill(Z.panel2))
    }

    private func choice(_ title: String, on: Bool, color: Color, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            withAnimation(.easeOut(duration: 0.2)) { action() }
        } label: {
            HStack {
                Text(title).font(Z.heavy(15)).foregroundColor(on ? Z.ink : Z.text)
                Spacer()
                if on {
                    Image(systemName: "checkmark").font(.system(size: 13, weight: .black)).foregroundColor(Z.ink)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Parallelogram(slant: 6).fill(on ? color : Z.panel2))
        }
        .buttonStyle(.plain)
    }
}

