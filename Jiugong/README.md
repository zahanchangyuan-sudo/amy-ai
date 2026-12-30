# 九宮鏡 Jiugong

依《九型十二宮算命系統方法》寫成的 iOS App（SwiftUI，iOS 16+，無任何第三方依賴、無網路、無付費 API）。

## 功能
- **今日**：白晝宮（十二進制）、夜晚宮（九進制）、當下的大運／流年／流月
- **命盤**：十二宮星盤輪，點任一宮看「因 → 域 → 果」的白話解讀與引動
- **運程**：大運長河（九年一運）、任選年份的流年與十二流月、大運引動的本命列
- **合盤**：兩人三柱相加成新盤
- **宮義**：十二宮含義、五行、好／正／壞三種結果

## 結構
```
Core/   純 Swift 推算引擎（Swift Package）+ 單元測試（逐一重現 PDF 中所有範例）
App/    SwiftUI 介面 + XcodeGen 設定
```

## 編譯（需要 macOS + Xcode 15 以上）
```bash
cd Core && swift test            # 驗證算法
brew install xcodegen
cd ../App && xcodegen generate   # 產生 Jiugong.xcodeproj
open Jiugong.xcodeproj           # 選自己的 Team 後直接跑到手機
```

出未簽名 IPA：
```bash
cd App
xcodebuild -project Jiugong.xcodeproj -scheme Jiugong -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO build
mkdir Payload && cp -R build/Build/Products/Release-iphoneos/Jiugong.app Payload/
zip -qry Jiugong.ipa Payload
```
再用 Sideloadly／AltStore 簽名安裝。

## 算法摘要
| 項目 | 規則 |
|---|---|
| 三柱 | 年、月、日各自取生命靈數（1–9） |
| 靈數 | 三柱相加再取靈數 |
| 本命盤 | 第一列 = 靈數宮、三柱各 +1；之後宮位倒序、三柱各 +1（十二進制） |
| 判讀 | 年柱與月柱的五行：同→正（果=日柱，因=(年+日)+(月+日)）；相生→好；相剋→壞（果=被生/被克者+日，因=生/克者+日） |
| 流年 | 本命第一列 = 2017 年，十二年一輪 |
| 大運 | 出生年落在九宮「靈數下一格」，走到第 9 格止；之後九年一運；取首年的流年 |
| 流月 | 大運三柱 + 流年三柱；由「流年宮 −1」起排，第一列即 1 月 |
| 日運 | 白天：靈數 + (靈數+月)₁₂ + 月日各位數（十二進制）；晚上：靈數 + 月日各位數（九進制） |
| 合盤 | 兩盤三柱相加（十二進制），以本命方式排盤 |

> 命理內容僅供娛樂與自我覺察參考。
