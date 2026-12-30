# Nine & Twelve（九型十二宮）

依照「九型十二宮算命系統」規則實作的 iOS 算命 App（SwiftUI）。

- **運勢**：日運（白天十二進制／晚上九進制）、流月、流年、大運
- **命盤**：年；月；日三柱、命主靈數、十二宮流年與各段大運
- **合盤**：兩人三柱相加排出的合盤
- **宮位**：十二宮含義與五行分宮

## 取得 IPA

每次推送都會由 GitHub Actions（`.github/workflows/build-ipa.yml`）在 macOS 上編譯，
並把未簽名的 `NineAndTwelve.ipa` 發佈到 Releases。安裝時用 Sideloadly、AltStore 或 TrollStore
以自己的 Apple ID 簽名。

## 本地編譯

```sh
brew install xcodegen
xcodegen generate
open JiuXing.xcodeproj
```

## 截圖

| 今日 | 命盤 | 合盤 | 宮位 |
|---|---|---|---|
| ![](screenshots/tab0.png) | ![](screenshots/tab1.png) | ![](screenshots/forecast0.png) | ![](screenshots/tab3.png) |
