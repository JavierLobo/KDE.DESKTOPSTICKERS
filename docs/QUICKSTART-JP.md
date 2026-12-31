# Desktop Stickers - クイックスタート

<p align="center">
  <a href="QUICKSTART-SP.md"><img alt="ES" src="https://img.shields.io/badge/lang-ES-red.svg"></a>
  <a href="QUICKSTART-IT.md"><img alt="IT" src="https://img.shields.io/badge/lang-IT-green.svg"></a>
  <a href="QUICKSTART-EN.md"><img alt="EN" src="https://img.shields.io/badge/lang-EN-blue.svg"></a>
  <a href="QUICKSTART-DE.md"><img alt="DE" src="https://img.shields.io/badge/lang-DE-orange.svg"></a>
  <a href="QUICKSTART-FR.md"><img alt="FR" src="https://img.shields.io/badge/lang-FR-9cf.svg"></a>
  <a href="QUICKSTART-RU.md"><img alt="RU" src="https://img.shields.io/badge/lang-RU-blueviolet.svg"></a>
  <a href="QUICKSTART-CN.md"><img alt="CN" src="https://img.shields.io/badge/lang-CN-yellow.svg"></a>
  <a href="QUICKSTART-JP.md"><img alt="JP" src="https://img.shields.io/badge/lang-JP-lightgrey.svg"></a>
</p>

## インストール

```bash
cd <リポジトリのパス>  # リポジトリをクローンしたディレクトリに移動します
chmod +x scripts/install.sh
./scripts/install.sh
```

これにより Qt6 バイナリ(`build/desktop-stickers`)がビルドされ、
`~/.local/bin/desktop-stickers` にインストールされて、
`~/.config/autostart/io.github.javierlobo.desktopstickers.desktop` に
自動起動が登録されます。

## 初回起動

次回の Plasma セッションでアプリは自動的に起動します。ログアウトせず
に今すぐ試すには:

```bash
~/.local/bin/desktop-stickers &
```

システムトレイにアイコン(「Desktop Stickers」)が表示されるはずで
す。既に付箋を保存済みの場合、そのウィンドウは最後の実際の位置(付箋
ごとの KWin ルールにより永続化されたもの — `QA_CHECKLIST.md` を参
照)に表示されます。データは
`$XDG_DATA_HOME/desktop-stickers/stickers.json`(通常は
`~/.local/share/desktop-stickers/`)以下に保存され、ホームディレクト
リ直下の単独フォルダには置かれません。

UI の言語は設定に保存されている値に従います(既定はスペイン語)。変
更するには: トレイアイコンを右クリック →**「オプション」→「設
定」→「言語」**。

「✕」で閉じた付箋は、次回アプリを起動しても閉じたままです — トレイメ
ニューまたは Stickers Panel から開き直してください。

## 最初の付箋を作成する

- トレイアイコンをクリック →「新しいスティッカー」、または
- 既存の付箋の「+」ボタンをクリック

## 隠す・表示する

トレイアイコンを右クリック →**スティッカーを隠す** で、表示中の付箋をま
とめて隠せます。同じ項目が **スティッカーを表示** に変わり、元の位置に戻
します。一時的な操作なので、アプリを再起動すると再び表示されます。

## 編集

付箋の内部をクリックすると Markdown で編集できます — テキストエリア
の上部に書式設定ツールバー(太字、斜体、下線、元に戻す、見出し、リスト、リンク、
表、コールアウト、脚注など)が表示されます。外側をクリックするとレン
ダリング済みプレビューに戻ります。

- **プレビューでの選択とコピー:** テキストの上をドラッグして選択し、
  Ctrl+C を押します。ドラッグしない単純なクリックで編集モードに入りま
  す。
- **コンテキストメニュー:** 編集中の右クリックで、元に戻す、やり直す、
  切り取り、コピー、貼り付け、すべて選択が開きます。編集モードは終了
  しません。
- **スタイルの解除:** そのボタンをもう一度押すか、**Tx** で選択範囲の
  書式をすべて消去します。
- **サブリスト:** Tab で行(または選択した行)を 4 スペース字下げし、
  Shift+Tab で元に戻します。プレビューでは、サブ項目はダッシュ(`-`)
  で、入れ子の番号付きリストは `1.1`、`1.2.1`… と表示されます。
- **下線:** **U** ボタンまたは Ctrl+U。Markdown には下線の構文がないた
  め、`<u>テキスト</u>` を挿入します。

## ピン留め(全デスクトップ)とリサイズ

- ヘッダーの 📍/📌 ボタン:その付箋を全ての仮想デスクトップに表示する
  (📌)か、自分のデスクトップのみに表示する(📍)かを切り替えます。新
  規付箋は既定でピン留めなしの状態で作成されます(設定で変更可能)。
- 任意の辺や角をドラッグしてサイズを変更します。

## 設定パネル

トレイアイコンを右クリック →**「オプション」→「設定」**でパネルが開
き、次の 4 つのセクションがあります:

- **外観**:新規付箋の既定色(ランダム、システムアクセントカラー、ま
  たは固定色)、フォントの優先順位リスト、フォントサイズ
- **動作**:Markdown ツールバーの既定表示、付箋をタスクバーに表示する
  かどうか、削除確認、トレイ左クリック時の動作(スティッカーパネル、新しいスティッカー、
  スティッカーを表示/非表示)
- **システム**:自動起動の有効/無効、データパス(「フォルダを開く」
  ボタン付き)、エクスポート/インポートによるバックアップ
- **言語**:UI 言語セレクター

**オプション**サブメニューの残りの項目には、ヘルプ(GitHub 上のドキ
ュメント)、寄付(開発者を支援)、ライセンスを表示、このアプリについ
て、があります。

## Stickers Panel

トレイアイコンを左クリック(またはメニューの「スティッカーパネル」)
すると、完全な一覧が開きます:テキストによる検索、並べ替え(最近の更
新順/アルファベット順/色順)、クリックで付箋を開く、コンテキストメニ
ュー(開く、名前変更、複製)、複数選択による一括削除に対応していま
す。

## サンプルデータ

⚠️ このスクリプトは `stickers.json` を**上書き**します — 既に付箋を
作成済みの場合、失われます。新規インストール時のみ、または現在のデー
タを失っても構わない場合のみ使用してください。

```bash
chmod +x scripts/test-sticker.sh
./scripts/test-sticker.sh
```

サンプル付箋を 3 つ作成します。

## 完全な確認

全機能を網羅する手動チェックリストは `QA_CHECKLIST.md` を参照してく
ださい。

## トラブルシューティング

**バイナリがビルドできない:**
- Qt6(`Core`、`Gui`、`Qml`、`Quick`、`Widgets`、`DBus`)がインストー
  ルされているか確認してください
- 不足しているパッケージを確認するため `cmake -B build -S .` の出力
  を確認してください

**付箋が全デスクトップに表示されない:**
- 「全デスクトップ」はアプリ全体のルールではなく、ヘッダーのピン留め
  ボタン(📍/📌)による**付箋ごと**のオプトインです — まずその付箋のピ
  ン留めが有効(📌)になっているか確認してください。
- ピン留めが有効なのに付箋がデスクトップ間で追従しない場合、その付箋
  固有の KWin ルールを確認してください:
  `kreadconfig6 --file kwinrulesrc --group desktopstickers-sticker-<id> --key desktopsrule`
  は `2`(Force)を返すはずです。`1` や空を返す場合、ピン留めが書き込
  まれていません — 📌 を再度クリックしてください。
- グループが登録されているかも確認してください:
  `kreadconfig6 --file kwinrulesrc --group General --key rules` に
  `desktopstickers-sticker-<id>` が含まれているはずです。
- 値は正しいのにリアルタイムに反映されない場合は、強制的に再読み込み
  します: `qdbus6 org.kde.KWin /KWin org.kde.KWin.reconfigure`

**アプリ起動時に付箋が表示されない:**
- 「✕」(または Alt+F4)で閉じた場合は、意図的に閉じたままになってい
  ます。各付箋は開いていたかどうかを記憶しています。トレイメニューま
  たは Stickers Panel から開けば、次回以降の起動でも表示されます。
- **スティッカーを隠す** を使った場合は、同じメニューの **スティッカ
  ーを表示** をクリックしてください。

**`src/i18n/` に追加した新しい言語が表示されない:**
- `src/i18n/es.json` と全く同じキー(`Language.name` と
  `Language.flag` を含む)が必要です。
- 再ビルド(`cmake --build build`)が必要です — 辞書の一覧は
  configure/build 時にのみ再検出され、既にインストール済みのアプリを
  起動しただけでは反映されません。

**ログ:**
```bash
journalctl --user -f
```
(このアプリは plasmashell の一部ではなく独立したプロセスなので、その
メッセージはユーザーセッションのログに出力されます。リアルタイムのコ
ンソール出力を見るには、ターミナルから直接 `~/.local/bin/desktop-stickers`
を実行するのが最も確実な方法です)
