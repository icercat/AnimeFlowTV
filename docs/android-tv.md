# AnimeFlowTV

AnimeFlowTV 是 AnimeFlow 的 Android TV 適配版，沿用上游的播放器與資料來源設定。套件名稱是 `io.github.icercat.animeflowtv`，可以和 AnimeFlow 原版並存。

- 從 Android TV 或 Google TV 主畫面的應用程式列表開啟 AnimeFlowTV。
- 用方向鍵移動焦點，按確定選取。從側欄的放大鏡進入搜尋。
- 設定選單開啟後，用上下鍵選取，按確定套用或按返回取消。設定滑桿用左右鍵調整，上下鍵切換到其他項目。資料來源可用每列的向上與向下按鈕調整順序。
- 全螢幕播放時，按確定暫停或繼續，左右鍵跳轉 10 秒。上鍵開啟片源控制列，下鍵開啟播放及選集控制列。返回鍵會先關閉已顯示的控制列。

未提供 AnimeFlow API 的 App ID 和 Secret 時，電視版會從 Bangumi 公開 API 讀取目前的每日放送、排名推薦、搜尋、番劇詳情與集數。AnimeFlow 帳號、收藏同步和其他透過上游伺服器提供的功能仍需要相應的服務及憑證。影片由上游播放器搭配既有或自訂的資料來源載入。

## 建置

使用 `pubspec.yaml` 指定的 Flutter 版本、JDK 21 和 Android SDK。32 位元 Android TV 使用 `armeabi-v7a`。若電視支援 64 位元，可改用 `android-arm64`。

```sh
flutter pub get --enforce-lockfile
flutter build apk --release --target-platform android-arm --split-per-abi
```

若 Windows 的 Flutter 因桌面外掛需要符號連結而無法完成 `pub get`，可在目前的 PowerShell 工作階段執行 `$env:FLUTTER_WINDOWS = 'false'` 後重跑。請確認 `pub get` 成功，再建置 APK。

如有獲授權的 AnimeFlow API 設定，可以在建置命令加上 `--dart-define-from-file=dart_defines.json`；請將該檔案保留在本機。

上游專案及授權全文見 [AnimeFlow](https://github.com/openAnimeFlow/AnimeFlow) 和 [LICENSE.txt](../LICENSE.txt)。
