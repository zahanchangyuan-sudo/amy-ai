# 空洞命書 HOLLOW FATE — 交接文件（貼給新的 Claude 對話用）

> 最後更新：2026-11-30
> 附件：`Guide-source-2026-11-30.zip`（完整原始碼）＋這份文件。
> 解開 zip 就是完整專案，已經包含到目前為止所有的修改。

---

## 零、最重要的規則（一定要守）

1. **這套算命方法是使用者自己發明的，是吃飯的本事。**
   介面上**絕對不可以出現任何洩露計算方法的文字**：不寫「年柱剋月柱所以是壞」、
   不寫「取十二進制餘數」、不寫「某某加某某等於幾」、不寫任何演算過程。
   只呈現**結果**：第幾宮、好／正／壞、果與因落在哪一宮、那些宮位的含義。
2. **不顯示年／月／日三柱的數字**（例如 9；2；6、8；1；5）。使用者明確說要省略。
   靈數可以顯示。
3. **絕對不可以自己發明命理規則。** 規則全部來自使用者的原始文件與 Nine & Twelve 的引擎，
   每一條都有範例測試。文件沒寫的，**問使用者**，不要猜。
4. 使用者看不到 markdown 連結語法，**給連結時完整網址單獨一行**。
5. 使用者講繁體中文。改完東西要的是**成品（IPA）**，不用問要不要，直接編好給。
6. 叫你改什麼就改什麼；看到別的問題先講，不要順手亂改；介面不要自作主張加東西。

---

## 一、這是什麼

「九型十二宮」算命 iOS App 的**絕區零（ZZZ）風格版**，名稱「空洞命書 HOLLOW FATE」。

- 規則與算法：**整套沿用 Nine & Twelve**（使用者原本的 App，四語、完全解鎖版）。
  `HollowFate/Engine/` 裡的檔案是從 Nine & Twelve 的 `ios/NineTwelve/Engine/` 原封不動複製的，
  **不要改動內容**；要改規則，先問使用者，並同步改測試。
- 介面：全部重做，SwiftUI，最低 iOS 16。四種語言（繁中／English／Español／Italiano）在「設定」裡切換。
- 資料只存在手機本機（UserDefaults），不連網。

### 功能（五個分頁）

| 分頁 | 內容 |
|---|---|
| 今日 | 代理人卡（靈數、名字、生日、年齡、九型名稱；點卡片看九型完整內容）、日期切換、白天／晚上日運、月運、流年（點開有「引動本命」）、當前大運（點開有「引動本命」；點左邊宮位看「十二方面」） |
| 命盤 | 靈數／命宮／生日一列、九型人格卡、本命十二宮（一列一宮，命宮標示） |
| 運程 | 大運（一生時間軸＋每段卡片，點宮位看十二方面）／流年（十二年）／月運 |
| 合盤 | 兩種：**名字合盤**（輸入英文名字，每個字母依 A=1…Z=26 加靈數、十二進制，對到本命盤那一宮，點開有引動）與**生日合盤**（不需要名字；雙方、合盤十二宮）。「更換合盤對象」重新輸入；不保留合盤紀錄（2026-10-28 拿掉） |
| 設定 | 本命資料與修改、語言、流年錨定（依出生年／固定 2017）、**十二宮含義**、清除資料 |

每一宮的詳情頁：宮位、好／正／壞與果、因、因 → 果 圖、引動（沒有就整張不顯示）、果／因／本宮的含義關鍵字。

---

## 二、設計（使用者目前認可的樣子）

使用者一路要求的方向：絕區零風格、**淺色、簡約、好讀、有個性但不雜亂**。

- **淺色主題**：暖灰白底 `#ECEBE4`、白色卡片、黑色粗字。使用者嫌黑色太暗，**不要改回深色**。
- 螢光黃綠 `#D4FF2A` **只當色塊**（按鈕、選中的分頁、標籤底），**不當文字色**（白底上看不清）。
  文字用的強調色是加深過的：綠 `#1FA84F`、粉紅 `#F0266F`、琥珀 `#F2A900`、青 `#00A9C4` 等。
- 好＝綠、壞＝粉紅、正＝琥珀。
- 絕區零元素：切角卡片（右上／左下斜切）、平行四邊形標籤、壓縮粗斜體數字、左上角一小條強調色。
- **使用者叫人拿掉過的東西，不要加回來：**
  - 最上面一直在跑的跑馬燈文字
  - 十二宮排成三欄正方格（改成一列一宮）
  - 開 App 的載入動畫
  - 標題的故障閃爍特效（只有註冊頁的 HOLLOW FATE 標誌保留）
  - 分頁列、按鈕上的英文小字
  - 詳情頁的 DEBUFF 之類英文、重複的「壞」字
  - 合盤頁的好／正／壞統計（Nine & Twelve 本來就沒有）
  - 三柱數字、任何計算過程
- 配色與字型集中在 `HollowFate/Theme/Theme.swift`（`enum Z`），共用元件在 `Components.swift`、`FateWidgets.swift`。

---

## 三、檔案結構

```
project.yml                     XcodeGen 設定（產生 HollowFate.xcodeproj，不進版控）
HollowFate/
  App/HollowFateApp.swift       進入點、RootView、主畫面、底部分頁列
  Engine/                       ★ Nine & Twelve 引擎（不要改內容）
    Numerology / Element / Chart / Fortune / Localization / PalaceMeanings / Enneagram
  Data/Models.swift             Profile、AppState、TriggerList、DetailItem、Haptics、Demo（截圖參數）
  Theme/Theme.swift             配色、字型、形狀、背景、ZPanel
  Theme/Components.swift        按鈕、輸入框、日期滾輪、標題、關鍵字標籤、小電視吉祥物
  Theme/FateWidgets.swift       判定徽章、宮位標記、十二宮列表、列、摘要卡、年份切換、分段切換
  Views/                        RegisterView（註冊＋揭曉動畫＋修改資料）、TodayView、ChartScreen、
                                FortuneView（含大運時間軸、十二方面）、SyncView、SettingsView、
                                DetailViews（宮位詳情、引動、九型詳情）
  Resources/Assets.xcassets     App 圖示（十二格轉盤）、LaunchBG、AccentColor
Tests/EngineCheck/              Nine & Twelve 的全部引擎測試（XCTest 原封不動＋一個小轉接層）
.github/workflows/build-ipa.yml CI：跑測試 → 編譯未簽名 IPA → 模擬器截圖 → 把 IPA 與截圖推回分支
```

---

## 四、怎麼編譯出 IPA

**Claude 在雲端環境沒辦法自己編 iOS（要 Mac），一定要靠 GitHub Actions 的 macOS。**

### GitHub 額度

- **額度算在「倉庫擁有者」頭上**，換帳號推送沒用，要在**新帳號底下建新倉庫**。
- 免費帳號每月 2000 分鐘，macOS 10 倍計費；這個專案一輪約 4～5 分鐘 ≈ 40～50 分鐘額度。
  **不要為小改動反覆推送，一次改完再推。**
- `miro25114728-star/miro-loveou`（分支 `claude/zzz-style-fortune-app-yk1y7s`）**額度已經用完**，
  而且 2026-09-24 最後一輪時已經連不到（推送回報 repository not found）。
  **最後一輪的修改只存在於這份 zip 裡**，那個倉庫裡沒有。

### 新倉庫步驟

```bash
# 1. 在新帳號建一個空的 private 倉庫
# 2. 解開 zip，進到資料夾
git init
git add -A
git commit -m "空洞命書 HOLLOW FATE"
git branch -M main
git remote add origin https://github.com/<新帳號>/<新倉庫>.git
git push -u origin main
```

推上去後 `build-ipa.yml` 自動跑（main 與 `claude/**` 分支都會觸發）：

1. **Engine tests**：`swiftc -D LOCALE_ALL HollowFate/Engine/*.swift Tests/EngineCheck/*.swift` 跑全部範例測試
2. `brew install xcodegen && xcodegen generate`
3. 編譯 Release、`CODE_SIGNING_ALLOWED=NO`，打包成 `HollowFate.ipa`（**未簽名**）
4. 模擬器截圖（`dist/screens/*.png`）
5. 若分支名稱是 `claude/...`：把 `dist/HollowFate.ipa` 與截圖推回同一個分支（`[skip ci]`）
6. 上傳 Actions artifact `HollowFate-ipa`，並建一個 Release `build-N` 附上 IPA

成品位置（任選）：Releases 頁面、Actions artifact、或分支上的 `dist/HollowFate.ipa`。
有些雲端環境連不到 artifact 的下載主機，這時用 `git fetch` 拿分支上的 `dist/HollowFate.ipa` 最穩。

使用者自己用 **Sideloadly／AltStore／愛思助手** 以 Apple ID 簽名安裝（免費 Apple ID 7 天要重簽）。

### 本機（有 Mac 的話）

```bash
brew install xcodegen
xcodegen generate
open HollowFate.xcodeproj
```

### 截圖用的啟動參數（CI 用）

`-demoProfile YES`（示範資料 2006-01-14，合盤對象 2007-01-23）、`-demoReset YES`、`-demoTab N`（0 今日…4 設定）、
`-demoSeg N`（運程頁 0 大運／1 流年／2 月運）、`-demoSheet YES`（今日頁打開流年詳情）、
`-demoAspects YES`（打開十二方面）、`-demoReveal YES`（揭曉動畫）、`-demoLang zh|en|es|it`。
一般使用者不會觸發。

---

## 五、測試（改東西前後都要看它是綠的）

`Tests/EngineCheck/EngineTests.swift` 就是 Nine & Twelve 的 `EngineTests.swift`，一字未改；
`XCTShim.swift` 讓它不用 Xcode 測試目標也能跑。涵蓋：

- 生命靈數化約、本命三柱、九進制／十二進制
- 本命盤（2006-01-14）、三個逐字判讀例子
- 流年（含 12 年循環、固定 2017 錨點）、大運、**大運十二方面**
- **引動**（2026-09-28 起：因**或果**落在所走那一宮都算引動）：2025 → 6 好2因9、12 壞9因2；2026 → 3 壞3因8、9 壞8因3；2027 → 2、5、8、11；2029 → 1、5、7；大運 2019–2027 → 本命 5 壞3因8、11 壞8因3；**流年引動本命**（2026-11-07 加，依 Quidam）：流年點開只列「引動本命」（2026-11-08 起拿掉流年引動大運的卡，引擎函式與測試保留）：因或果落在流年那一宮的本命宮位（不含流年那一宮本身），例：2026 → 本命 5、11；2025 → 本命 2、8；**本命引動本命**：命盤點開一宮，引動因或果落在該宮的其他宮位（不含自己）
- 日運（白天 8/17 → 10 宮、晚上 → 3 宮；靈數 7、3/4 → 12 宮／5 宮）
- 月運 2026、合盤（2006-01-14 ＋ 2007-01-23）
- 九型人格四語資料完整性、宮位摘要不重複簡稱

---

## 六、目前狀態

- 最後一次 CI 成功編出的 IPA 是 **build 133**（2026-11-11，位於 `zc2694437-sudo/ZcA304` 分支 `claude/software-name-english-lu86h0`）。
- **2026-11-30 最新改動（還沒編譯成 IPA，因為原倉庫 `zc2694437-sudo/ZcA304` 的 GitHub Actions 額度用完）：**
  1. 刪除大運中的「被影響」演算法與畫面（移除 `Fortune.swift` 的 `influencedAspects(by:in:)`、`Models.swift` 的 `TriggerItem.influenced`、`DetailViews.swift` 的「被影響」區塊，以及 `EngineTests.swift` 對應測試）。
  2. 第 11 宮新增含義「社會」（`PalaceMeanings.swift` 四語同步：`社會` / `Society` / `Sociedad` / `Società`）。
  **推上新倉庫（`main` 或 `claude/**` 分支）後，第一件事就是確認 Build IPA（含 Engine tests）是綠的**，再把 `HollowFate.ipa`（主畫面顯示名稱為 `Guide`）交給使用者。

## 七、開著沒決定的

1. 主畫面上的 App 名稱只有一個（Guide；2026-09-24 依序由「空洞命書」→ Hollow Fate → Fate Dial → Guide，圖示換成十二格轉盤），不跟著語言換（Nine & Twelve 四語都叫 Nine & Twelve）。
2. Nine & Twelve 交接文件裡原本開著的問題（2029 年引動是否含第 7 個方面「壞10因5」等）照舊，
   引擎目前兩個都列。

## 八、給新 Claude 的開場白（可以直接照抄）

> 這是我自創的命理系統做成的 iOS App（絕區零風格版「空洞命書」），
> 附件 zip 是完整原始碼，這份 md 是交接文件，請先讀完再動手。
> 請把程式碼推到我新帳號的新倉庫，讓 GitHub Actions 編出 IPA，然後把 IPA 給我。


- **2026-12-10 v1.0.5 build 6：** 詳情頁「因 → 果」中央斜紋標誌放大對齊（`CauseEffectFlow`：HazardStripes 44×8/width 5 → 80×14/width 8，`Parallelogram(slant: 14)` 裁切，chevron 18 → 24，中間欄固定 84 寬置中）。每個詳情頁共用同一元件，改一處全生效。

（2026-12-10 首次 CI 因 macOS runner 排隊被取消，重新觸發編譯。）

（第二次 CI 同樣排隊被取消，第三次重新觸發。）

- **2026-12-10 v1.0.6 build 7：** 詳情頁「因 → 果」斜紋標誌右端細殘線根治：成因是斜紋邊界與 Parallelogram 裁切右邊完全重合（s=x+y 座標下裁切可見 s∈[14,80]，最右斜紋 [80,88] 左界恰落在 s=80，抗鋸齒畫出約 1px 細線，且左邊距 2、右邊距 0 不對稱）。HazardStripes 新增可選 phase 參數（預設 0），CauseEffectFlow 傳 phase: 3，斜紋變 [3,11][19,27][35,43][51,59][67,75][83,91]，可見區內恰 4 條完整斜紋、左右邊距各 5 完全對稱，尺寸 80×14 不變。

- **2026-12-11 v1.0.7 build 8：** 只改「大運」外語翻譯：英語 pillar（複數 Pillars，去 Luck 前綴）、西班牙語 pilares、義大利語 pilastri（單數語境保留文法單數 Pilar/Pilastro），改 7 處；中文與年柱/月柱/日柱不變。

- **2026-12-11 v1.0.8 build 9：** 長外語關鍵詞 chip 溢出修正：FlowLayout 單個 chip 超寬時以容器寬度重新量測、chip 內換行，不再溢出右緣；SkewTag 改可縮放（minimumScaleFactor 0.65）取代 fixedSize。
