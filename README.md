# 自作SwitchBot

ESP8266からリレーを操作する、この端末のコンセント制御機のファームとWindows用ツール。USBシリアルとLAN内Wi-Fiの両方から `ON`・`OFF`・`STATUS` を実行できる。`ON` / `OFF` は**コンセントの通電状態**を指す。

## 実機で確認した構成

| 項目 | 内容 |
| --- | --- |
| 基板 | Switch Science製ESP-WROOM-02、ESP8266EX、4 MBフラッシュ |
| USBシリアル | FT231X。この端末ではCOM11 |
| 制御GPIO | GPIO4 |
| 接点 | コンセントをNC側で制御 |
| 極性 | リレー入力HIGHでコイル励磁、コンセントOFF。LOWで無励磁、コンセントON |
| Wi-Fi | 2.4 GHzの既存LANにSTAとして接続。HTTPポート8765、mDNS名 `gpio4-relay.local` |

ファームは起動後にGPIO4をHIGHにしてコンセントOFFを出力する。ただし、**基板の電源がないときや再起動中はNC接点が導通し、コンセントが通電し得る**。これはファームでは防げない。この資料は商用電源の配線手順ではない。

現在のファームとツールの動作はシリアル・HTTPの状態応答で確認した。コンセントの交流電圧は実測していない。

## この端末での操作

この端末には秘密情報を含む設定ファイルとスクリプトが `D:\Work\GPIO4Relay` にある。Codexからは状態確認をしてから必要な操作を実行する。

```powershell
& 'D:\Work\GPIO4Relay\relay-wifi-control.ps1' -Action STATUS
& 'D:\Work\GPIO4Relay\relay-wifi-control.ps1' -Action ON
& 'D:\Work\GPIO4Relay\relay-wifi-control.ps1' -Action OFF
```

USB接続時は `relay-control.ps1` の同じ `-Action` を使える。`-Action WIFI` は現在のIPを返す。スクリプトは機器IDを確認し、この端末の設定で書き込み禁止のCOM21を拒否する。GUIは `D:\Work\GPIO4Relay\start-relay-gui.cmd` で起動する。

`ON` は次の命令または基板再起動まで維持される。Wi-Fiの通信断だけでは自動OFFにならない。通信エラー時は実際の状態を推測せず、再接続後に `STATUS` を読む。

## 公開版をセットアップする場合

このリポジトリには実際のWi-Fiパスワードや操作キーを含めていない。

1. `firmware/GPIO4RelayWifi/wifi_secrets.example.h` を同じフォルダーの `wifi_secrets.h` にコピーし、2.4 GHz Wi-FiのSSID・パスワードとランダムな64桁の16進操作キーを設定する。
2. Arduino ESP8266 core 3.1.2で `firmware/GPIO4RelayWifi/GPIO4RelayWifi.ino` をビルドする。この実機の設定は Generic ESP8266 Module、フラッシュ4 MB、DOUT、26 MHz、書き込み速度115200 baud。
3. `tools/wifi-client.example.json` を `tools/wifi-client.json` にコピーし、ファームと同じ操作キーを設定する。ホスト名が解決できない場合は機器のIPを `host` に設定する。
4. `tools/relay-wifi-control.ps1` または `tools/start-relay-gui.cmd` を使う。USB用ツールは対象のCOM番号と機器IDを確認する。

HTTP APIは `GET /api/v1/status`、`POST /api/v1/on`、`POST /api/v1/off`。すべての要求に `X-Relay-Key` ヘッダーが必要で、認証なしは401を返す。LAN内での利用を想定し、インターネットへポート転送しない。秘密ファイルはGit管理対象から除外してある。

## 参考にした別装置

[ESP32-C6とカセット45/46番のリレー回路](docs/cassette-relay-reference.md)は、リレー駆動の参考にした**別装置**のユーザー提供情報。GPIO1、カセット端子、BC337、抵抗値などを自作SwitchBotの実配線として扱わない。
