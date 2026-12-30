# Nine & Twelve（九型十二宮）交接文件

iOS 算命 App，依「九型十二宮算命系統」與「九型人格」兩份 PDF 規則實作。純 SwiftUI、無第三方套件、無後端，所有資料只存在手機本機。

- App 名稱：Nine & Twelve
- Bundle ID：`com.minrifumknri.jiuxing`
- 最低系統：iOS 16；建議用 Xcode 26（iOS 26 SDK）編譯，才會有 iOS 26 原生液態玻璃（Liquid Glass）分頁列與切換動畫
- 語言：繁體中文、English、Italiano、Español（設定頁切換，立即生效）

---

## 一、功能總覽

| 分頁 | 內容 |
|---|---|
| 今日 | 個人卡（稱呼、生日、年齡、九型、黃綠靈數方塊）、日期選擇、白天日運（十二進制）、晚上日運（九進制）、本月月運、今年流年、目前大運 |
| 命盤 | 本命（靈數、命宮）、九型人格卡（每型不同顏色，點開看完整介紹）、十二宮盤（每列黑底標籤顯示宮名，不顯示年份） |
| 運程 | 分段切換「大運／流年／月運」：一生大運時間軸（圓角、矮版）、各段大運卡；由某年起算十二年流年；某年的十二個月運 |
| 合盤 | 兩張卡：「對方的名字」（名字輸入框＋開始合盤 → 名字合盤）、「對方的生日」（系統日期滾輪，月日循環、卡內「開始合盤」→ 生日合盤結果頁）；兩個結果頁都沒有返回鍵，最下面「重新合盤」回到合盤頁；不保存合盤紀錄 |
| 設定 | 個人卡（黑底「修改出生資料」按鈕）、偏好（語言、十二宮含義、會員＝綠色勾勾＋完整版）、儲存（清除全部資料 → 回到輸入生日的畫面，完成後在「今日」） |

**點擊行為**
- 今日的白天／晚上日運卡只顯示、不能點（宮位含義到設定的「十二宮含義」看）。
- 所有詳情頁都是半高彈出，往上滑看完整內容，右上角「完成」關閉。
- 詳情頁版面：宮位卡（宮位、宮名、判讀膠囊）→ 因 → 果 圖示 →（引動，有才顯示）→ 果／因／發生在 三段含義。
- 命盤點某宮：本命詳情＋本命引動（有才顯示）。
- 流年點某年：流年詳情＋流年引動本命（本命盤中被引動的，有才顯示）。不顯示流年引動大運（`activated(year:)` 仍保留在 Engine，介面不用）。
- 大運卡：點左邊宮位方塊 → 大運十二方面；點右邊判讀膠囊 → 大運詳情＋大運引動（本命盤，有才顯示）。
- 大運十二方面頁（點一生大運長條、或大運卡左邊宮位方塊）：大運卡 → 大運引動（本命盤，有才顯示）→ 大運十二方面。
- 大運十二方面頁最上方的大運卡：點開看大運詳情＋大運引動（同點判讀膠囊）。
- 引動卡、大運十二方面的每張卡都可以再點開看該宮詳情。
- 今日的日期用系統小日曆（SwiftUI `DatePicker`），背後的 `DatePickerWatcher` 找到底下的 UIDatePicker 以得知日曆開關。日曆開著或剛關掉（0.6 秒內）時點運勢卡不開詳情，因為點外面關日曆那一下會穿透到下面的卡片。
- 列表不顯示「›」箭頭，點整列即可；只有設定的「十二宮含義」有箭頭。
- 按鈕按下時縮一下（`PressStyle`），沒有震動、沒有聲音。

---

## 二、算法規則（`JiuXing/Engine.swift`）

以 2006 年 1 月 14 日為例，所有結果都已與 PDF 範例逐一核對。

**進制**
- 九進制 `reduce9`：數字逐位相加直到 ≤ 9（例：2006 → 8，19 → 10 → 1）
- 十二進制 `mod12`：結果落在 1…12（0 記為 12）

**本命三柱與靈數**
- 年、月、日各自九進制化約 → 8；1；5
- 靈數 = 三柱相加再九進制化約 → 8+1+5 = 14 → 5
- 九型人格 = 靈數幾就是第幾型

**十二宮盤**
- 從靈數宮位開始倒序排 12 宮（5、4、3、2、1、12…6）
- 第 i 行三柱 = 本命三柱各加 (i+1)，十二進制
- 判讀（年柱、月柱看五行）：
  - 五行：金 2、7；木 9、12；水 3、4、6；火 1、5、8；土 10、11
  - 相生 → 「好」：被生者＋日柱 = 結果，生者＋日柱 = 因
  - 相剋 → 「壞」：被克者＋日柱 = 結果，克者＋日柱 = 因
  - 相同 → 「正」：結果 = 日柱，因 = (年＋日)＋(月＋日)
  - 例：9；2；6 → 壞3因8

**流年**：出生年落在靈數宮位的下一宮，之後每年倒序一宮，十二年一輪（2006 → 4宮，2026 → 8宮 壞9因2）。

**大運**：出生年位於九宮中「靈數＋1」的位置，走到第 9 位為第一段（2006–2009），之後每段九年。每段大運的運勢 = 該段第一年的流年。

**月運**：大運三柱＋流年三柱（十二進制）為 1 月，宮位 = 流年宮位 − 1；之後每月三柱加一、宮位倒序。

**日運**
- 白天：靈數 + (靈數 + 月) + 月的各位數 + 日的各位數，十二進制（例：靈數 5，10/21 → 12）
- 晚上：靈數 + 月的各位數 + 日的各位數，九進制

**合盤**：兩人本命三柱逐柱相加（十二進制），再用相同方法排盤。結果頁右上方塊顯示對方自己的靈數；不顯示命宮、不標亮第一列。

**大運十二方面**（`aspects(of:)`）：取大運最後一年的流年三柱作為 1 宮，之後每宮三柱加一，宮位 1→12 順排。例：2019–2027 → 1宮 7；12；4 壞4因11。

**流年引動**（`activated(year:)`）：流年走幾宮，就引動所屬大運十二方面中「果」或「因」等於該宮的方面。例：2025 走 9宮 好12因7 → 6宮 好2因9、12宮 壞9因2；2026 走 8宮 → 3宮 壞3因8、9宮 壞8因3。

**名字合盤**（`letterRows(_:)`）：合盤頁對方稱呼下的「開始合盤」，只用名字裡的英文字母（不需要生日）。每個字母取順序 a=1…z=26，加自己的靈數，十二進制，得本命盤的那一宮；結果頁只列宮位卡（不顯示字母），點宮位卡和命盤一樣，彈出本命詳情＋本命引動。例：2006/1/14（靈數 5），china → c 8宮 壞9因2、h 1宮 壞11因4、i 2宮、n 7宮、a 6宮。

**本命引動**（`activatedInNatal(_:)`）：本命盤某宮，引動本命盤中「果」或「因」等於該宮的其他宮位（不含自己）。例：2006/1/14 本命 9宮 → 2宮 好2因9、8宮 壞9因2。命盤點某宮的詳情顯示「本命引動」。

**流年引動本命**（`activatedNatalByYear(_:)`）：流年走幾宮，也引動本命十二宮盤中「果」或「因」等於該宮的宮位，顯示在流年詳情裡。例：2026 走 8宮 → 本命 5宮 壞3因8、11宮 壞8因3。

**大運引動**（`activatedByMajor(_:)`）：大運走幾宮，就引動本命十二宮盤中「果」或「因」等於該宮的宮位。例：2019–2027 走 3宮 壞12因7 → 本命 5宮 壞3因8、11宮 壞8因3。

---

## 三、專案結構

```
project.yml                 XcodeGen 設定（產生 JiuXing.xcodeproj）
JiuXing/
  JiuXingApp.swift          App 入口、導覽列字型、截圖用啟動參數
  Engine.swift              全部算法（見上）
  Localization.swift        四種語言的介面文字、日期／宮位／判讀的多語格式
  ContentData.swift         十二宮含義（四語）與九型人格內容（四語）
  Theme.swift               顏色、字型、共用元件（卡片、宮位徽章、判讀膠囊、詳情頁 ReadingDetail）
  Screens.swift             五個分頁、設定頁、出生資料頁、流年／大運詳情、大運十二方面、九型頁面
  Assets.xcassets           App 圖示
.github/workflows/build-ipa.yml   GitHub Actions：編譯未簽名 IPA、截圖
```

**常見修改位置**
- 改十二宮含義：`ContentData.swift` 的 `palaces`（四個語言各一組，順序：繁中、英、義、西）
- 改九型人格內容：`ContentData.swift` 的 `enneagram`
- 改介面文字：`Localization.swift` 的 `Strings.table`
- 改顏色：`Theme.swift` 開頭的 `Theme`
- 改算法：`Engine.swift`

**目前配色（`Theme.swift`）**

| 用途 | 顏色 |
|---|---|
| 主色黃綠（標籤底、靈數方塊） | `Theme.gold` #D1FF00 |
| 強調橘（標題、選取） | `Theme.orange` #FA6B0D |
| 黑（字、黑底按鈕） | `Theme.ink` #121214 |
| 判讀：好／壞／正 | #21986C／#ED3B42／#2975F5 |
| 宮位五行（白字） | 火 #A93226 紅寶石、金 #5D6D7E 灰藍、水 #1B4F72 藍寶石、木 #2E6F6B 青碧、土 #4B3F72 黛紫 |
| 九型 1–9 | #8C2F39、#A8466B、#8A6A2F、#5B3F8C、5型橙 #FA6B0D（黑字）、#1F6E6B、#1F4E8C、#3D3B4F、#3E6B48 |

**效能相關（不要改回去）**
- 卡片陰影用預先畫好的九宮格圖（`CardBackground` / `ShadowImage`），不要改回 `.shadow` 或加細邊線。
- 今日／命盤／運程／合盤四頁的生日以純值 `Date` 傳入（不是 Binding），切分頁時 SwiftUI 才能跳過沒變的頁面。
- 日期格式器每種語言只建一次（`Localization.swift` 的 `Formatters`）。
- 目前分頁用 `@State`（不是 `@AppStorage`），不存起來：每次重新開啟 App 都從「今日」開始，從後台切回來則維持原分頁；設定頁自己讀 `@AppStorage`，不從 `ContentView` 傳 Binding。
- 斜紋背景（`StreetBackground`）預先畫成一張圖給所有頁面共用，不要改回每頁一個 `Canvas`。

---

## 四、自己編譯（不用 GitHub）

需要一台 Mac，安裝 Xcode 26 與 Homebrew。

```sh
brew install xcodegen
cd 專案資料夾
xcodegen generate
open JiuXing.xcodeproj
```

**直接裝到自己的 iPhone（最簡單）**
1. Xcode → 選 JiuXing target → Signing & Capabilities → 勾 Automatically manage signing，Team 選自己的 Apple ID
2. 若 Bundle ID 衝突，改成獨一無二的（例如 `com.你的名字.nineandtwelve`）
3. iPhone 接上電腦、開啟「開發者模式」，按 ▶︎ 執行

**產生未簽名 IPA（給 Sideloadly／AltStore 安裝）**
```sh
xcodebuild -project JiuXing.xcodeproj -scheme JiuXing -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build
mkdir -p Payload && cp -R build/Build/Products/Release-iphoneos/JiuXing.app Payload/
zip -qry NineAndTwelve.ipa Payload
```
免費 Apple ID 簽名每 7 天要重簽一次；付費開發者帳號為一年。

**用 GitHub Actions 自動編譯**（額度恢復後）
推送到分支就會自動執行 `build-ipa.yml`：選用 Xcode 26 編譯 → IPA 提交到 `dist/` 並發佈到 Releases → 模擬器截圖提交到 `screenshots/`。

---

## 五、截圖用啟動參數

在模擬器啟動時加入，方便檢查畫面（`xcrun simctl launch … com.minrifumknri.jiuxing -demo …`）：

| 參數 | 作用 |
|---|---|
| `-demo` | 帶入範例生日 2006/1/14 |
| `-shot N` | 開啟第 N 個分頁（0 今日 … 4 設定） |
| `-lang zh/en/it/es` | 指定語言 |
| `-seg 0/1/2` | 運程分頁的大運／流年／月運 |
| `-sheet year` / `-sheet aspects` | 直接打開流年詳情／大運十二方面 |
| `-push meanings` | 設定頁直接進入十二宮含義 |

---

## 六、目前狀態與待確認事項

- **2026-11-30 最新改動（尚未編譯成 IPA，因原倉庫 `zc2694437-sudo/ZcA304` GitHub Actions 額度用完）：**
  1. 刪除大運中的「被影響」演算法與顯示（移除 `Engine.swift` 的 `influenced(by:in:)`、`Screens.swift` 的 `MajorActivationList` 與外框 `outlined`、`Localization.swift` 的 `influenced` 字串）；大運詳情與十二方面頁恢復直接顯示「大運引動」。
  2. 第 11 宮新增含義「社會」（四語同步：`社會` / `society` / `società` / `sociedad`）。
- 原始碼已推送到 `zc2694437-sudo/ZcA304` 的 `claude/new-session-eplobs` 分支；若改推到新帳號的新倉庫（推到 `main` 分支即會自動觸發 `.github/workflows/build-ipa.yml`），請先確認 `Build IPA` 編譯成功，再將產出的 `NineAndTwelve.ipa`（Releases 或 `dist/NineAndTwelve.ipa`）交給使用者。
- 曾試過並已還原（使用者選擇不要）：另一版的白天日運 10–12 月算法、流年錨定、分享、十二宮含義搜尋、黑色身分卡；斜方體大運條；卡片細邊線；按鈕震動。
- 年；月；日三個數字只在內部計算，不在介面顯示；名字合盤也不顯示字母、數字與算式，只顯示對到的宮位。
- 白天日運 10–12 月已改成「月份各位數相加」，與另一版（NineTwelve／Persona5Fortune）一致。
- 英、義、西文的九型人格內容是依 PDF 精簡翻譯；繁中為 PDF 全文。
- 「正」在其他語言譯為 Neutral／Neutro。
