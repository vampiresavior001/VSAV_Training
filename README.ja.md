# VSAV_Training - The Warlord's Secret

**A Vampire Savior training mode for Fightcade 2.**

See what the Warlord sees, and practice what the Warlord practices.

[English](README.md) | 日本語

**達人級の精度を、いつでも練習相手に。**

VSAV_Trainingは、『ヴァンパイア セイヴァー』向けのFightcade 2／FBNeo用トレーニングモードです。ダミーの行動をTick単位で再現し、自分の入力とタイミングを画面上で分析できます。

- 起き上がり、ガード後、着地後の最速行動を正確に再現
- AGで6回入力できたか、GCの入力がどこで切れたかを確認
- 複数の攻めを保存し、ランダムに再生

初めてでも、同梱のサスカッチ用パターンを読み込めば、すぐにAG・GC練習を始められます。

**[ダウンロード（最新版）](https://github.com/vampiresavior001/VSAV_Training/releases/latest)** · [導入](#windowsでの導入) · [最初の練習](#first-ag-drill) · [日本語マニュアル](docs/PLAYER_MANUAL.ja.md) · [Discord](https://discord.gg/5fwSewN33p)

[VSAV_Trainingのfc2ブランチ](https://github.com/NBeing/VSAV_Training/tree/fc2)を基に拡張したフォークです。このREADMEの対象は **v11.7.43** です。

## このトレーニングモードでできること

- **ターボ3でも、最速の行動をダミーに再現させる。** ダミーの入力を内部フレーム（[Tick](#なぜtick単位なのか)）で制御します。起き上がり・ガード後・着地後のリバーサル、最速ダッシュからの攻撃、小技や投げの暴れを、狙ったタイミングで出させられます。
- **AGの受付時間内に、6回入力できたかが分かる。** 14 Tickの受付のどこで何回押したか、同時押しや受付後の押し遅れがないかを表示し、成功率も集計します（[AG練習](docs/PLAYER_MANUAL.ja.md#08-pb)）。
- **GCで、どの入力がどこで切れたかが分かる。** ゲームが受け付けた方向・ボタンと入力間隔を追い、失敗した箇所を示します。左右それぞれの成功率も集計します（[GC練習](docs/PLAYER_MANUAL.ja.md#09-gc)）。

AGの成立やGCの入力受付には乱数が関わるため、一度成功しただけでは入力が安定しているとは限りません。成功した場合でも、入力のばらつきや改善点を確認できるのが、このツールの特長です。

![サスカッチのショートダッシュ小Pに2回AGする。2回目は受付内に6回押し切り、AGも成立。PB CountとAGの集計が更新される](docs/images/pb_demo.gif)

サスカッチのショートダッシュ小Pに2回AG。2回目は受付内に6回押し切り、AGも成立しています。押した位置と回数、成功率がすぐ画面に出ます。

## Windowsでの導入

対象ゲームは **Vampire Savior - the lord of vampire（970519 Japan／`vsavj`）** です。

**ROMは含まれません。各自で用意し、先にFBNeoでゲームが起動できる状態にしてください。**

**FBNeoの`Video > Runahead`は`Disabled`にしてください。** 有効なままでは、反撃などのタイミングが正しく再現されません。Fightcadeで対戦もする場合は、FBNeoフォルダーを丸ごと複製して練習専用にすると、設定を切り替えずに済みます。対戦は通常のFightcadeから、練習は複製先のバッチから起動します。

1. FightcadeとFBNeoを終了します。
2. Fightcadeの`emulator/fbneo`フォルダー全体を、別の場所へコピーします。例：`C:/VSAV_Training/fbneo`。
3. [最新版のzip](https://github.com/vampiresavior001/VSAV_Training/releases/latest)をダウンロードして展開し、`run_vsav_training.bat`と`scripts`フォルダー全体を、**複製先のfbneoフォルダー**へ配置します。バッチファイルは`fcadefbneo.exe`と同じ階層に置きます。
4. 複製先の`run_vsav_training.bat`を起動し、FBNeo本体の **`Video > Runahead > Disabled`** を選びます。元の設定もコピーされるため、複製するだけでは無効になりません。
5. FBNeoを完全終了して同じバッチから再起動します。`Video > Runahead`で`Disabled`が選ばれていることを確認します。試合中に`RUN-AHEAD DETECTED`の警告が出たら、設定と起動先を再確認してください。
6. `Input > Map Game Inputs`でゲーム操作とトレーニング用の機能を割り当てます。P2側のゲーム入力も設定してください。

**`Lua Hotkey 1`（メニューの開閉）と`P1 Coin`（録画の開始・終了）は、メニューで代用できないため必ず割り当ててください。** ほかのボタンと、メニューでの代用操作は[マニュアル1.2](docs/PLAYER_MANUAL.ja.md#02-install)の表にあります。

メニューは`Lua Hotkey 1`で開き、上端のタブ名で左右を押してタブを切り替え、上下で項目を選びます。LPは弱Pです。`>`は「タブ > 項目」の順を表します。**最初は英語です。`Display`タブの一番上の`Language`で右を押すと、日本語になります**（[マニュアル1.3](docs/PLAYER_MANUAL.ja.md#menu-language)）。以下の項目名は、日本語にしたときの名前です。

全画面で遊ぶときは、先に`Video > Blitter options > Windowed Fullscreen`にチェックを入れてください。古い形式の全画面では、パターンの名前入力や、ファイルへの書き出し・読み込みのウィンドウを表示できません。

配置先は、日本語を含まない短いパスを使用してください（空白は含んでも構いません）。既存環境を更新する場合は、先に[バックアップ](#更新とバックアップ)をしてください。

<a id="first-ag-drill"></a>

## 最初の練習：サスカッチを相手にAG・GCを練習する

サスカッチにショートダッシュ小Pをさせて、AG（アドバンシングガード）とGC（ガードキャンセル）を練習します。同梱パターンを使えば、動きを自分で作る前に練習を始められます。

最初はAGかGCのどちらかを試せれば十分です。連発や自分で動きを作る操作は、慣れてから進めてください。以下は流れです。実際の設定は[画像付きチュートリアル](docs/PLAYER_MANUAL.ja.md#sasquatch-ag-tutorial)に沿って進めてください。

1. **取り込む。** ダミーをサスカッチにし、`ダミー > 反撃`を`リバーサル・アクションパターン`にします。`アクションパターン`を開き、`ファイルから読み込む`で、配布物の`scripts/patterns/Sasquatch_Short_LP.json`を取り込みます。`Short LP`だけを使用する設定にします。
2. **AGする。** こちらの技をガードさせてショートダッシュ小Pを出させ、これにAGします。`AGの入力回数`と`AGの集計`（画面に出る英語の`PB`はAGのこと）で、例えば遅らせAGで受付内に6回入力できたか確認します。
3. **GCも試す。** 同じ小Pに自キャラのGCを入力し、成功表示と、受け付けられた方向・ボタン・入力間隔を確認します。[GCの集計](docs/PLAYER_MANUAL.ja.md#gc-stats)で左右それぞれの成功率も確認できます。

   ![デミトリがサスカッチのショートダッシュ小PをGCする。トレースは→ 4t、↓ 4t、↘ 4t、ボタン 0t、Success 11t](docs/images/gc_demo.gif)

   デミトリでGCが成立した例です。トレースには、ゲームが受け付けた方向とボタン、その間隔と `Success 11t` が出ます。

4. **連続で練習する。** `ステップをループ`を`ON`、`ループの待ち`を`自動（着地）`にして、着地からショートダッシュ小Pを繰り返させます。
5. **自分の練習へ広げる。** 取り込んだパターンは次回も使えます。慣れたらアクションステップで別の攻めを作り、アクションパターンに保存して、複数候補のランダム練習へ発展させられます。

![左はAG、右はGCを練習中の画面。番号は表示の種類](docs/images/screen_map.png)

左：遅らせAGでも6回入力できたかを確認。右：GCの方向入力やボタンが、どこまで受け付けられたかを確認。各表示の読み方は[画面の見方](docs/PLAYER_MANUAL.ja.md#screen-map)へ。

入力表示の読み方と、結果に応じた調整方法は、[AG練習](docs/PLAYER_MANUAL.ja.md#08-pb)と[GC練習](docs/PLAYER_MANUAL.ja.md#09-gc)を参照してください。

## 練習相手の動きを作る

ダミーは、ガードした後・攻撃を受けた後・起き上がりなどのきっかけで、設定した動きを出します（[ダミーが動くしくみ](docs/PLAYER_MANUAL.ja.md#dummy-model)）。作り方は、必要に応じて次の順に広げるのがおすすめです。

1. **まずはCoinで録画する。** `P1 Coin`を押してダミーを操作し、もう一度押すと、その動きをダミーがすぐ再生します（[クイック録画](docs/PLAYER_MANUAL.ja.md#quick-recording)）。
2. **正確さが必要になったらアクションステップ。** 動作とタイミングをTick単位で指定し、最速ダッシュからの攻撃や中足払いキャンセル天雷破などを、毎回同じように再現します（[アクションステップ](docs/PLAYER_MANUAL.ja.md#06-steps)）。録画・再生は表示フレーム単位なので、Tick単位の正確さが必要な動きはこちらで作ります。
3. **複数の攻めを混ぜるならアクションパターン。** 作った動きに名前を付けて保存し、使う候補からランダムに出させます（[アクションパターン](docs/PLAYER_MANUAL.ja.md#07-patterns)）。

単発の技を出させるだけなら、コマンドとボタンを指定する[入力指定](docs/PLAYER_MANUAL.ja.md#dummy-guard-action)が手軽です。

## 攻めを調べる・技を測る

| 目的 | 使う機能 |
|---|---|
| **起き攻めの重なりを確かめる** | [重ねのタイミング](docs/PLAYER_MANUAL.ja.md#meaty-timing)で、相手のリバーサルTickから何Tick後に、持続の何Tick目で当たったかを見る |
| **技の性能を数値と帯で見る** | [Tickデータ](docs/PLAYER_MANUAL.ja.md#tick-data)で発生・持続・戻り・有利不利を内部フレーム単位で測り、[フレームメーター](docs/PLAYER_MANUAL.ja.md#frame-meter)で両プレイヤーの状態を1 Tickごとのマスで並べる |
| **コンボがつながっているか確かめる** | `ダミー > ガード`を[2発目からガード](docs/PLAYER_MANUAL.ja.md#dummy-guard-mode)にすると、ダミーは最初の1発の後からガードする。つながっていない隙間があれば、そこでガードされる |
| **チェーンや目押しの猶予を確かめる** | [チェーン・目押し](docs/PLAYER_MANUAL.ja.md#chain-trainer)で、押したタイミングと受付・猶予を比べる |
| **自分のリバーサルのずれを見る** | [リバーサルのタイミング](docs/PLAYER_MANUAL.ja.md#reversal-trainer)で、いちばん早く出るTickから何Tick早いか・遅いかを見る |
| **同じ場面から繰り返す** | `Volume Up`（FBNeoの入力項目）かメニューで[状態を保存・復元](docs/PLAYER_MANUAL.ja.md#save-state)する。メニューを開くとゲームが止まるので、止めた場面も保存できる |

![デミトリの強デモンクレイドルの後、前ジャンプからのジャンプ小Pがモリガンのその場起き上がりに重なった画面。重ねのタイミングはWake-up Reversal +0t Active 2t](docs/images/meaty_safe_jump.png)

例：デミトリのジャンプ小Pをモリガンの起き上がりに重ね、リバーサル必殺技には着地してガードする詐欺飛び（[設定と確認手順](docs/PLAYER_MANUAL.ja.md#safe-jump-example)）。

ほかにも、[空中ガード後の割り込み](docs/PLAYER_MANUAL.ja.md#air-guard-gaps)、[順押しの超必殺技](docs/PLAYER_MANUAL.ja.md#command-trainer)、[レバガチャ](docs/PLAYER_MANUAL.ja.md#grab-mashing)、[めくりのオプションセレクト](docs/PLAYER_MANUAL.ja.md#side-switch-os)などの練習に使えます。目的からの探し方は、マニュアルの[練習の選び方](docs/PLAYER_MANUAL.ja.md#01-purpose)を参照してください。

## なぜTick単位なのか

Tickはゲームの内部フレームです。ターボ3では表示3フレームの間に4 Tick進むので、表示フレームで数えると、入力のタイミングも技の測定値もずれることがあります。本ツールは、この内部フレームに合わせてダミーの入力を制御します。

| ゲーム速度 | 表示フレームと内部フレームの関係 |
|---|---|
| ノーマル | 表示1フレーム＝1 Tick |
| ターボ3 | 表示3フレーム＝4 Tick |

アクションステップとTickデータなどの測定はTick単位、録画・再生は表示フレーム単位です。ダッシュ系の既存トレーナーなど、表示フレームで数える表示も残っています。どの表示がどちらの単位かは[マニュアル11.1](docs/PLAYER_MANUAL.ja.md#ticks-and-frames)の一覧を確認してください。

## マニュアル

**[日本語プレイヤーマニュアル](docs/PLAYER_MANUAL.ja.md)** に、操作・設定・表示の読み方をまとめています。初めての方は、[3章のチュートリアル](docs/PLAYER_MANUAL.ja.md#sasquatch-ag-tutorial)から読み始めてください。

- **練習相手を設定する：** [ダミーのガード・受け身・反撃](docs/PLAYER_MANUAL.ja.md#04-dummy)、[録画とループ再生](docs/PLAYER_MANUAL.ja.md#05-recording)、[アクションステップ](docs/PLAYER_MANUAL.ja.md#06-steps)、[アクションパターン](docs/PLAYER_MANUAL.ja.md#07-patterns)、[自動レバガチャ・レバガチャの残り](docs/PLAYER_MANUAL.ja.md#grab-mashing)
- **練習する：** [AG練習](docs/PLAYER_MANUAL.ja.md#08-pb)、[GC練習](docs/PLAYER_MANUAL.ja.md#09-gc)、[目的別の練習レシピ](docs/PLAYER_MANUAL.ja.md#11-drills)、[状態の保存・復元](docs/PLAYER_MANUAL.ja.md#save-state)
- **調べる：** [Tickデータ](docs/PLAYER_MANUAL.ja.md#tick-data)、[重ねのタイミング](docs/PLAYER_MANUAL.ja.md#meaty-timing)、[フレームメーター](docs/PLAYER_MANUAL.ja.md#frame-meter)、[空中ガードの分析](docs/PLAYER_MANUAL.ja.md#air-guard-gaps)、[チェーン・目押し](docs/PLAYER_MANUAL.ja.md#chain-trainer)、[リバーサルのタイミング](docs/PLAYER_MANUAL.ja.md#reversal-trainer)、[困ったとき](docs/PLAYER_MANUAL.ja.md#14-troubleshooting)

### 対応範囲

このREADMEの導入手順はWindows向けです。Linux用の起動スクリプトも同梱していますが、Linux／macOSでは全機能の動作を確認できていません。アクションパターンの名前入力・ファイル選択はWindows向けの実装です。

## 更新とバックアップ

FBNeoを終了する前に編集内容を保存し、`training_data`フォルダーをバックアップしてください。

| 内容 | 保存先 |
|---|---|
| 設定・アクションステップ・アクションパターン | `training_data/training_settings.json` |
| 録画 | `training_data/macro`フォルダー全体 |

設定と録画は、`scripts`の外にある`training_data`フォルダーに置かれます。`training_data`を使う版を最初に起動すると、既存の`scripts/training_settings.json`が自動でそこへコピーされます。元のファイルは控えとしてその場に残りますが、以後は更新されません。

**v11.7.37以前から更新するとき**は、録画が`scripts/macro`にあるので、このフォルダーもバックアップしてください。配布物にも`slot_1.mis`〜`slot_5.mis`が入っていて自分の録画と置き換わるため、新版を配置した後、**FBNeoを起動する前に**`scripts/macro`を上書きで戻します。最初の起動で、録画が`training_data/macro`へ一度だけコピーされます。先に起動してしまったときの戻し方は、マニュアルの[13章](docs/PLAYER_MANUAL.ja.md#13-save)にあります。

更新はトレーニング専用の複製先へ行います。その後、FBNeoを完全に再起動し、`Video > Runahead`で`Disabled`が選ばれていることを確認します。

## 変更履歴・不具合報告

- [日本語リリースノート](docs/RELEASE_NOTES.ja.md)（冒頭に最近の主な追加機能のまとめがあります）
- [Release notes (English)](docs/RELEASE_NOTES.md)
- [このフォークのIssues](https://github.com/vampiresavior001/VSAV_Training/issues)
- [Discord](https://discord.gg/5fwSewN33p)：質問・不具合の報告・要望はこちらでも受け付けています

不具合を報告する際は、バージョン、P1／P2キャラクター、左右配置、設定画面のスクリーンショット、再現手順を添えてください。`Video > Runahead`で`Disabled`を確認し、赤いRunaheadの警告が出た場合はその旨も添えてください。

## フォーク元・クレジット

本プロジェクトは、[VSAV_Trainingのfc2ブランチ](https://github.com/NBeing/VSAV_Training/tree/fc2)を基にしています。フォーク元にも録画・反撃設定・AGカウンター・GC受付表示があります。本ツールはそれらを土台に、動作再現の精度と振り返りの詳しさを拡張しています。[機能比較](docs/PLAYER_MANUAL.ja.md#fork-comparison)も参照してください。基盤となるトレーニングモードと、各スクリプトを作成・改善してきた貢献者、VSAVコミュニティに感謝します。

フレームメーター（Frame Meter）は、tirsod氏の[VSAV_FrameMeter](https://github.com/tirsod/VSAV_FrameMeter)から取り込みました。

日本語のメニューは、M+ FONTS PROJECTのビットマップフォント「M+ BITMAP FONTS」の字形で表示しています。

ゲーム内部の解析（ROMの逆アセンブル）は、VMP_MBD氏の[CPS2の解析資料](https://publish.obsidian.md/mbd/Projects/CPS2/CPS2+Projects)（ヴァンパイア セイヴァーの解析ノートを含む）を道しるべに進めました。最速リバーサルをはじめとする本ツールの改良は、この資料を手がかりにした解析から生まれました。深く感謝します。Tickデータの数え方は、[Darkstalkers Frame Data（ヴァンパイアセイヴァー データ）](http://darkstalkers.web.fc2.com/savior/savior.html)の技表に合わせています。

<details>
<summary>フォーク元READMEのクレジット</summary>

Shoutouts to: Dammit and Jed for their wizardry, Grouflon (Stole their 3s training mode menu, and settings workflow!) and the VSAV Community.

BIGGEST SHOUTOUT to KyleW! This definitely would not have happened or continued without you.

`N-Bee`

</details>
