# 自作SwitchBotを扱うCodexへ

- 操作前に[README.md](README.md)を読み、`ON` / `OFF` はコンセントの通電状態を指すことを確認する。
- この端末でのWi-Fi制御にはローカルの `D:/Work/GPIO4Relay/relay-wifi-control.ps1` を使う。設定ファイルの操作キーを出力せず、スクリプト経由で操作する。
- [カセット用参考回路](docs/cassette-relay-reference.md)は別装置。ESP32-C6 GPIO1の配線や部品値をESP8266 GPIO4の実機へ当てはめない。
- `wifi-client.json` と `wifi_secrets.h` には秘密情報が入る。チャット出力やGitへの追加をしない。
- この端末ではCOM21に書き込まない。
