# XIAO ESP32C6 Thread RCP 書き込みセット

[English](README.md) | 日本語

Seeed Studio XIAO ESP32C6を、OpenThread Border Router（OTBR）用のThread無線機（RCP）にするファームウェアと、書き込みスクリプトです。

USBでつないだRCPが途中で応答しなくなる不具合への、ESP-IDF公式の修正を取り込んでいます。OTBRのログに次の行が出て、USBを挿し直すまで戻らない場合が対象です。

```text
[W] P-RadioSpinel-: radio tx timeout
[W] P-RadioSpinel-: RCP failure detected
```

## 使い方

必要なものは、Python 3、データ通信対応のUSBケーブル、初回だけネット接続です。

1. このリポジトリをダウンロードして展開する（「Code」→「Download ZIP」）。
2. OTBRなど、XIAOを使っているプログラムを止める。
3. 書き込む。

   Linux / macOS：

   ```bash
   bash flash.sh
   ```

   Windows：`flash.bat` をダブルクリックする。

4. 対象の説明が出たら `yes` と入力する。
5. 「書き込み完了」と出たら、OTBRを起動する。

XIAOのポートは自動で探します。候補が複数あるときは `bash flash.sh /dev/ttyACM0` や `.\flash.bat COM5` のように指定してください。

画面の表示は、パソコンの言語が日本語なら日本語、それ以外なら英語です。選ぶときは `RCP_LANG=ja bash flash.sh` や `.\flash.bat -Lang ja` のようにします。

### OTBR側の設定

| 項目 | 値 |
| --- | --- |
| 接続 | USB（`/dev/ttyACM0` など） |
| 速度 | 460800 |
| フロー制御 | なし |
| Radio URLの例 | `spinel+hdlc+uart:///dev/ttyACM0?uart-baudrate=460800` |

起動したら、`ot-ctl state` が `leader`、`router`、`child` のどれかになることを確かめてください。Threadの登録情報はOTBR側にあるので、XIAOを書き換えても機器の登録し直しは要りませんでした。

## 注意

- **XIAO ESP32C6専用です。** GPIO3とGPIO14を操作して、内蔵アンテナを選びます。同じESP32-C6でも、ほかの基板には書き込まないでください。外付けアンテナにも対応していません。
- XIAOの中身はすべて消えます。
- 動作の確認は、作者の環境1台だけです。長期間の安定は保証できません。
- 書き込みに失敗したら、USBを抜き、BOOTボタンを押したまま挿し直して、もう一度実行してください。

### 確認したこと

| 項目 | 内容 |
| --- | --- |
| 日付 | 2026-12-26〜28 |
| OTBR | `ghcr.io/ownbee/hass-otbr-docker:v0.5.0` |
| ホスト | Ubuntu 26.04.1、Docker 29.9.2 |
| Matter機器 | 10台 |
| 書き込み前 | 起動から38分で応答停止。リセットしても12秒後に再発 |
| 書き込み後 | 48時間の時点で、応答停止、RCPの復旧、OTBRの再起動はどれも0回 |

実機への書き込みは、`flash.sh` と同じesptoolのコマンドを使い、Linuxで確かめました。Windowsでは、ポートの検出から書き込みツールの起動までを確かめ、実機への書き込みは試していません。macOSは試していません。

## 中身

| 修正 | 出どころ |
| --- | --- |
| 送信に失敗しても、送信処理が止まったままにならない | [espressif/esp-idf@851af55](https://github.com/espressif/esp-idf/commit/851af557f0be35648c7487aba02b107c62db5ddb)（v5.5.7に収録済み） |
| つながっているUSBを、切断と誤判定しない | [espressif/esp-idf@3c68628](https://github.com/espressif/esp-idf/commit/3c68628dcbdca3f0c5be863adf27df10e6f25d44)（`release/v5.5` から2ファイルを取り込み） |
| USBの送受信バッファを2,048バイトにする | [espressif/esp-idf@fb093e5](https://github.com/espressif/esp-idf/commit/fb093e5867370251c1285714abc537663ca48133) を参考に設定 |

関連するIssue：[espressif/esp-idf#18490](https://github.com/espressif/esp-idf/issues/18490)

これらが入った正式版のESP-IDFが出たら、このセットは使わず、公式の `examples/openthread/ot_rcp` をビルドすることをおすすめします。

## 自分でビルドする

Dockerが必要です。初回は約5GBのESP-IDFイメージを取得します。

```bash
bash build/build.sh
```

`build/out/xiao-esp32c6-ot-rcp.bin` ができます。ビルド日時が埋め込まれるので、ハッシュは配布しているものと一致しません。

## ライセンス

このリポジトリで作ったもの（スクリプト、README、`build/src/` への変更）は、[CC0-1.0](LICENSE) です。商用利用、改変、再配布を含め、許可も表示もなしで自由に使えます。無保証です。

ほかのプロジェクトから来たものは、元のライセンスのままです。ファームウェアを再配布するときは、`licenses/` も一緒に付けてください。

| 対象 | ライセンス |
| --- | --- |
| スクリプトとREADME | CC0-1.0 |
| `build/src/` | 元はEspressif Systemsの `ot_rcp`。Cのファイルは CC0-1.0、ライセンス表記のないほかのファイルは ESP-IDF（Apache-2.0）。USB接続、バッファ、アンテナの設定を追加 |
| `build/patch/` | Apache-2.0（Espressif Systems）。無変更 |
| `firmware/*.bin` | 次のソフトウェアを含む。ESP-IDF（Apache-2.0）、OpenThread（BSD-3-Clause）、FreeRTOS（MIT、Copyright Amazon.com, Inc. or its affiliates）、Mbed TLS（Apache-2.0を選択）、newlib（BSD系） |

Espressif、Seeed Studio、Thread Groupとは関係のない、個人による配布物です。
