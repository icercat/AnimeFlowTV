# AnimeFlowTV

AnimeFlowTV 是 AnimeFlow 的 Android TV 適配版，沿用上游的播放器與資料來源設定。套件名稱是 `io.github.icercat.animeflowtv`，可以和 AnimeFlow 原版並存。

- 從 Android TV 或 Google TV 主畫面的應用程式列表開啟 AnimeFlowTV。
- 從側欄的放大鏡進入搜尋。按返回可收起螢幕鍵盤，再按下鍵進入搜尋紀錄、建議或結果。按確認可重新搜尋既有紀錄。
- 設定選單開啟後，用上下鍵選取，按確定套用或按返回取消。將焦點移到設定開關所在的整列，按確定切換。設定滑桿用左右鍵調整，上下鍵切換到其他項目。資料來源可用每列的向上與向下按鈕調整順序。
- 全螢幕播放且控制列收起時，按確認暫停或繼續，左右鍵跳轉 10 秒。上鍵開啟片源控制列，下鍵開啟播放及選集控制列。時間軸取得焦點時，上下鍵移動焦點，左右鍵調整進度。

未提供 AnimeFlow API 的 App ID 和 Secret 時，電視版會從 Bangumi 公開 API 讀取目前的每日放送、排名推薦、搜尋、番劇詳情與集數。AnimeFlow 帳號、收藏同步和其他透過上游伺服器提供的功能仍需要相應的服務及憑證。影片由上游播放器搭配既有或自訂的資料來源載入。

## 安裝

將 APK 複製到電視，從檔案管理器開啟安裝。也可以啟用 ADB 偵錯並連線後，在電腦執行：

```sh
adb devices
adb -s SERIAL install -r PATH_TO_APK
```

將 `SERIAL` 換成 `adb devices` 顯示的電視序號，`PATH_TO_APK` 換成 APK 路徑。同一簽章的版本可覆蓋安裝並保留資料。一般版與上游測試版使用相同的套件名稱，安裝測試版前可以留存前一版 APK 以便回退。

## 建置

使用 `pubspec.yaml` 指定的 Flutter 版本、JDK 21 和 Android SDK。32 位元 Android TV 使用 `armeabi-v7a`。若電視支援 64 位元，可改用 `android-arm64`。

```sh
flutter pub get --enforce-lockfile
flutter build apk --release --target-platform android-arm --split-per-abi
```

若 Windows 的 Flutter 因桌面外掛需要符號連結而無法完成 `pub get`，可在目前的 PowerShell 工作階段執行 `$env:FLUTTER_WINDOWS = 'false'` 後重跑。請確認 `pub get` 成功，再建置 APK。 Android 外掛註冊檔會在這一步產生。請使用新的工作樹時同樣完成此步驟。

如有獲授權的 AnimeFlow API 設定，可以在建置命令加上 `--dart-define-from-file=dart_defines.json`；請將該檔案保留在本機。

### 取得帳號 API 設定

上游的[客戶端建置文件](https://github.com/openAnimeFlow/AnimeFlow#2-配置-api-签名密钥)說明如何在編譯時注入 `ANIME_FLOW_APP_ID` 和 `ANIME_FLOW_SECRET`。截至 2026 年 12 月 11 日，查到的文件及公開討論沒有提供申請官方後端憑證的表單。要保留官方帳號，可以透過 [openAnimeFlow 公開的聯絡方式](https://github.com/openAnimeFlow)詢問維護者是否提供 Android TV fork 專用的設定。

也可以依照 [AnimeFlow Service 文件](https://github.com/openAnimeFlow/AnimeFlow_Service#快速开始)自架服務，在服務端和客戶端設定同一組簽章資料，並將客戶端指向自架服務。自架服務使用自己的帳號資料庫。

上游專案及授權全文見 [AnimeFlow](https://github.com/openAnimeFlow/AnimeFlow) 和 [LICENSE.txt](../LICENSE.txt)。
