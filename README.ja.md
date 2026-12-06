# Mac Power Meter

[English](README.md) · [简体中文](README.zh-CN.md) · **日本語** · [한국어](README.ko.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [MIT](LICENSE)

Intel Mac のメニューバーに現在の消費電力（W）を表示し、外部電源とバッテリーで使った電力量（kWh）を別々に積算します。アプリの表示言語は英語と簡体字中国語です。

<img src="panel-en.png" width="350" alt="Mac Power Meter">

## ビルドと起動

macOS 15 以降、AppleSMC の `PSTR` センサーを読み取れる Intel Mac、Swift と macOS 15 以降の SDK を含む Xcode Command Line Tools が必要です。Intel MacBook Pro で動作確認済みです。Apple シリコンは未検証です。

リポジトリをダウンロードし、`build.sh` のあるフォルダで実行します。

```sh
zsh build.sh
open build/MacPowerMeter.app
```

スクリプトはアプリをビルドし、ローカルでアドホック署名を行い、計量テストを実行します。常用する場合は終了後にアプリを「アプリケーション」へ移して起動してください。自動起動は「システム設定 → 一般 → ログイン項目と機能拡張」で追加できます。複数のコピーを同時に起動しないでください。

## 使い方

- 電力表示をクリックするとパネルが開閉します。右クリックで言語の選択や終了ができます。
- 電源別の電力量と計測時間、両方の合計を表示します。ファンの回転数はパネルを開いている間だけ読み取ります。
- **New note** で作業に名前を付けて計測し、**End** で保存します。電源を切り替えても計測は続きます。**Reset totals** を押しても、進行中を含めメモは残ります。

## 計測と保存

約1秒ごとに電力を読み取り、隣り合う値の平均と経過時間から電力量を推定します。平均50 Wで2時間なら0.10000 kWhです。コンセントでの消費量や充電分は個別に測定しません。スリープ中、長い中断、欠測、電源切替をまたぐ区間は除外します。読み取れない場合は横線を表示します。

記録は `~/Library/Application Support/MacPowerMeter/energy-v1.json` にのみ保存し、通信は行いません。再起動後は前回の続きから積算します。強制終了時には直近約15秒分が失われる場合があります。

## 実機テスト

一時データで両言語のパネルを確認します。自動終了するまでパネルを開いたままにしてください。

```sh
build/MacPowerMeter.app/Contents/MacOS/MacPowerMeter --ui-check --english
build/MacPowerMeter.app/Contents/MacOS/MacPowerMeter --ui-check --chinese
```
