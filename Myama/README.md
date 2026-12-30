# 空洞命書 HOLLOW FATE

絕區零風格（街頭霓虹 × 故障感 × 電視牆）的「九型十二宮」iOS App。

規則與算法整套取自 Nine & Twelve（`claude/ipa-distribution-toqxr0` 分支的 `ios/NineTwelve/Engine`），
`HollowFate/Engine/` 內容與其一致；介面全部重做成絕區零風格。

- **今日**：白天／晚上日運、月運、流年（含引動大運）、當前大運（含引動本命、十二方面）、九型人格
- **命盤**：本命、九型人格、十二宮電視牆、十二宮含義
- **運程**：一生大運時間軸、每段大運（點宮位看十二方面）、流年（十二年）、月運
- **合盤**：雙人合盤十二宮與合盤靈數
- **設定**：四種語言（繁中／English／Español／Italiano）、流年錨定、修改資料、清除資料

介面只呈現結果（第幾宮、好／正／壞、果與因、宮位含義），不顯示任何計算過程，也不顯示年／月／日三柱數字。

## 測試

`Tests/EngineCheck` 是 Nine & Twelve 原本的全部引擎測試（原始文件每一個範例、大運十二方面、引動、九型四語資料），
CI 每次編譯前都會跑：

```sh
swiftc -D LOCALE_ALL HollowFate/Engine/*.swift Tests/EngineCheck/*.swift -o enginecheck && ./enginecheck
```

## 取得 IPA

每次推送，GitHub Actions（`.github/workflows/build-ipa.yml`）會在 macOS 上編譯出 **未簽名** 的 `HollowFate.ipa`，
放在 Releases（`build-N`）、Actions artifact 與分支的 `dist/HollowFate.ipa`，並附模擬器截圖 `dist/screens/`。
用 Sideloadly / AltStore / 愛思助手 / TrollStore 以自己的 Apple ID 簽名安裝。

