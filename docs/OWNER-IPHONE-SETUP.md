# Owner 需要做的事：iPhone 測試準備

沒有這些步驟，iOS 效能只能標為 **BLOCKED**。

1. 在 App Store 安裝完整 **Xcode**，或告訴我可安裝至外置 SSD。安裝前確認內置硬碟有足夠空間。
2. 打開 Xcode 一次，接受授權，安裝 iOS 平台元件。
3. Xcode → Settings → Accounts，登入你的 Apple ID。免費帳號可作短期自用安裝；付費 Apple Developer Program 暫時不需要。
4. 用線連接 iPhone，按「信任」。在 iPhone 設定 → 私隱與保安性 → 開啟「開發者模式」，然後重新啟動。
5. 告訴我 iPhone 型號、iOS 版本，以及可否用 `sudo xcode-select` 切換工具（會影響全機，需要你批准）。

完成後由我負責：簽署設定、編譯、安裝、30–200 人測試及 20 分鐘持續測試。
