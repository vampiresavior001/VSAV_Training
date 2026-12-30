-- THE MENU IN JAPANESE (Display > Language; user, 2026-12-26).
--
-- menu.lua, actionSequenceEditor.lua and recordingWizard.lua put their lines
-- together in English and nothing else. What they hand to gui.text comes through
-- M.text at the end of this file: taken apart - the cursor's marks, the name, the
-- value - and put together again in Japanese. A line with no Japanese here is drawn
-- in English as it came, so a row that gets another name shows that name and never
-- a wrong one. analysis/test_menu_ja.lua says what is missing and what is left over.
--
-- The rows keep their English names inside: the code finds them by those. The help
-- texts are in helpJa.lua, the drawing in jaText.lua. What the trainers write on the
-- screen during play is not here: it stays in English.
--
-- Move names are the Japanese wiki's (seesaawiki.jp/vswiki). A kanji the font
-- lacks: analysis/make_ja_font.py.
local M = {}

-- TABS, ROWS, AND THE ROWS OF THE BOXES.
M.names = {
  ["Recording"] = "録画", ["Gauge"] = "ゲージ", ["Dummy"] = "ダミー", ["Game"] = "ゲーム",
  ["Display"] = "表示", ["Trainer"] = "練習", ["Analysis"] = "解析",
  -- Recording
  ["Quick Recording"] = "クイック録画（Coin）",
  ["Auto Trim"] = "前後の空きを切る",
  ["Coin Saves To"] = "Coinの保存先",
  ["Play Quick Recording"] = "クイック録画を再生",
  ["Copy to Slot"] = "スロットへコピー",
  ["Recording P1 Guard"] = "録画中のP1ガード",
  ["Save State"] = "状態を保存",
  ["Restore State"] = "状態を戻す",
  ["Play After Restore"] = "戻した後に再生",
  ["Play Recording"] = "録画を再生",
  ["Use Character Specific Slots"] = "キャラ別のスロット",
  ["Playback Slot"] = "再生スロット",
  ["Looped Playback"] = "ループ再生",
  ["Loop Interval (Frames)"] = "ループの間隔（フレーム）",
  ["Random Start Wait"] = "開始前のランダム待ち",
  ["Reset Distance Each Loop"] = "ループごとに間合いを戻す",
  ["Auto-Flip Inputs on Side Switch"] = "左右入れ替わりで入力も反転",
  ["Use Random Recording Slot"] = "ランダム再生",
  ["Recording Wizard"] = "録画ウィザード",
  -- Gauge
  ["P1 Max Life"] = "P1の最大体力", ["P2 Max Life"] = "P2の最大体力",
  ["P1 Refill Timer (seconds)"] = "P1の体力が戻るまで（秒）",
  ["P2 Refill Timer (seconds)"] = "P2の体力が戻るまで（秒）",
  ["P1 Infinite Dark Force"] = "P1のダークフォース無限",
  ["P2 Infinite Dark Force"] = "P2のダークフォース無限",
  -- Dummy
  ["Position"] = "位置",
  ["Pose"] = "レバー方向",
  ["Wakeup"] = "移動起き上がり",
  ["Anak Projectile"] = "飲んだ飛び道具",
  ["Gloomy Puppet Show"] = "グルーミーパペットショウ",
  ["Lei-Lei Always Stun Item"] = "暗器をいつもピヨりにする",
  ["Random Throw Tech %"] = "投げ抜けの確率",
  ["Auto Mash"] = "自動レバガチャ",
  ["Guard"] = "ガード",
  ["Random Guard %"] = "ガードの確率",
  ["Guard Action Type"] = "反撃",
  ["Random Guard Action %"] = "反撃の確率",
  ["Guards Before Action"] = "反撃までのガード数",
  ["After Air Guard"] = "空中ガードの後",
  ["Input Motion"] = "コマンド",
  ["Button"] = "ボタン",
  ["Button Lever"] = "押すときのレバー",
  ["Guard Cancel Button"] = "GCのボタン",
  ["Push Block Type"] = "AGの押し方",
  ["Push Block Type (PB Recording)"] = "AGの押し方",
  ["Button Wait"] = "ボタンまでの待ち",
  ["Random Delay"] = "ランダムな遅れ",
  ["Loop"] = "反撃をループ",
  ["GC Input Delay (Ticks)"] = "GC入力の遅れ（Tick）",
  ["Beast Cannon Turn 1"] = "キャノンの転換1",
  ["Turn 2"] = "転換2", ["Turn 3"] = "転換3", ["Turn 4"] = "転換4",
  ["Turn 1 Delay (Ticks)"] = "転換1までのTick", ["Turn 2 Delay (Ticks)"] = "転換2までのTick",
  ["Turn 3 Delay (Ticks)"] = "転換3までのTick", ["Turn 4 Delay (Ticks)"] = "転換4までのTick",
  ["P2 Reversal List"] = "出す技",
  ["Reversal Strength"] = "技の強さ",
  ["Reversal Action Patterns"] = "アクションパターン",
  ["Reversal Action Steps"] = "アクションステップ",
  ["Loop Steps"] = "ステップをループ",
  ["Loop Wait"] = "ループの待ち",
  ["Pit of Blame"] = "咎めの穴",
  -- Game
  ["Game Speed"] = "ゲーム速度",
  ["BGM On"] = "BGM",
  ["Mute Idle Sounds"] = "待機中の音を消す",
  ["P1 Min PB Presses"] = "P1のAGの最低回数",
  ["Return to Character Select"] = "キャラ選択へ戻る",
  -- Display
  ["Language"] = "言語（Language）",
  ["HUD (Life / Meter)"] = "体力・ゲージ（HUD）",
  ["Show Tech Hit Mash"] = "AGの残りと回数",
  ["Show Character Specific"] = "キャラ固有の表示",
  ["Movelist"] = "技表",
  ["Display Hitboxes"] = "当たり判定",
  ["Display Pushbox X Center"] = "押し合い判定の中心",
  ["Pushbox Distance"] = "2人の距離",
  ["Show Damage Calc (on P2)"] = "ダメージ計算（P2）",
  ["Recording GUI"] = "録画・再生の状態",
  ["Show Scrolling Input"] = "入力履歴",
  ["Scrolling Input History"] = "履歴をさかのぼる",
  ["Show Button Releases"] = "ボタンを離した印",
  ["Hide Negative Edge Inputs"] = "余分な列を隠す",
  ["Show GC Trainer"] = "GCの受付",
  ["Show P2 Inputs"] = "P2の入力",
  ["Frame Meter"] = "フレームメーター",
  ["Show Throw Invulnerability"] = "投げ無敵",
  ["Include Jumps / Dashes"] = "ジャンプ・ダッシュも出す",
  ["Show P1 Inputs"] = "P1の入力",
  ["Show Blocking Direction"] = "ガードの方向",
  ["Show Mash Meter"] = "レバガチャの残り",
  ["Reset This Tab"] = "このタブを初期設定に戻す",
  -- Trainer
  ["Tick Data"] = "Tickデータ",
  ["Tick Data Side"] = "測る側",
  ["Show Meaty Timing"] = "重ねのタイミング",
  ["Show Action Timeline"] = "行動の流れ",
  ["Timeline Cut (Free Ticks)"] = "区切る空き（Tick）",
  ["Show Step Wait Ticks"] = "ステップの待ちTick",
  ["Show PB Counter"] = "AGの入力回数",
  ["Show PB Stats"] = "AGの集計",
  ["Show GC Command Trainer"] = "GCコマンドの確認",
  ["Show GC Stats"] = "GCの集計",
  ["Chain Trainer"] = "チェーン・目押し",
  ["Show Air Guard Gaps"] = "空中ガードの隙間",
  ["Seq. Command Trainer"] = "順押し",
  ["Reversal Trainer"] = "リバーサルのタイミング",
  ["Show Frame Trap Trainer"] = "フレームトラップの隙間",
  ["Show IAD Trainer"] = "空中ダッシュの高さ",
  ["Show Dashes Interval"] = "ダッシュの間隔",
  ["Show Dash Time"] = "ダッシュの長さ",
  ["Show Dash Attack Cancel Trainer"] = "ダッシュから攻撃まで",
  ["Show Attack Dash Gap Trainer"] = "攻撃からダッシュまで",
  ["Show Unblockable"] = "ガード不能の表示",
  ["Show Short Hop Counter (Sas)"] = "ショートホップの回数",
  ["Show Bishamon UBK Trainer"] = "ビシャモンのガード不能",
  -- Analysis
  ["Show Invuln Timer"] = "無敵の残り",
  ["Show Throw Invuln Timer"] = "投げ無敵の残り",
  ["Show Curse Timer"] = "呪いの残り",
  ["Show PB Timer"] = "AG受付の残り",
  ["Show PB PushBack Timer"] = "AGで押し返す残り",
  ["Show Pursuit Indicator"] = "追い打ちの表示",
  ["Show Jump In Trainer"] = "当ててから着地まで",
  ["Show Hit Strength + PB PushBack"] = "攻撃の強さとAGの残り",
  ["Show Projectile Allocation"] = "飛び道具の割り当て",
  ["Random Guard Action % Check"] = "反撃の確率の確認",
  ["Knockdown Logger"] = "ダウンのログ",
  -- the boxes
  ["Before"] = "再生の前", ["After"] = "再生の後", ["Back"] = "戻る",
  ["OK"] = "OK", ["Cancel"] = "やめる", ["Yes"] = "はい", ["No"] = "いいえ",
}

M.characters = {
  ["Bulleta"] = "バレッタ", ["Demitri"] = "デミトリ", ["Gallon"] = "ガロン", ["Victor"] = "ビクトル",
  ["Zabel"] = "ザベル", ["Morrigan"] = "モリガン", ["Anakaris"] = "アナカリス", ["Felicia"] = "フェリシア",
  ["Bishamon"] = "ビシャモン", ["Aulbath"] = "オルバス", ["Sasquatch"] = "サスカッチ", ["Q-Bee"] = "Q-Bee",
  ["Lei-Lei"] = "レイレイ", ["Lilith"] = "リリス", ["Jedah"] = "ジェダ",
  ["Zabel 2"] = "ザベル2", ["Dark Gallon"] = "ダークガロン", ["Oboro"] = "朧",
}

-- WHAT A ROW IS SET TO.
local DIRECTIONS = {
  ["Neutral"] = "ニュートラル", ["Up"] = "上", ["Up Forward"] = "上前", ["Forward"] = "前",
  ["Down Forward"] = "下前", ["Down"] = "下", ["Down Back"] = "下後ろ", ["Back"] = "後ろ",
  ["Up Back"] = "上後ろ",
}
local MOTIONS = {
  ["QCF"] = "波動（236）", ["QCB"] = "竜巻（214）", ["HCF"] = "ヨガ（41236）", ["HCB"] = "逆ヨガ（63214）",
  ["DPF"] = "昇竜（623）", ["DPB"] = "逆昇竜（421）", ["360"] = "1回転", ["720"] = "2回転",
}
M.values = {
  ["yes"] = "ON", ["no"] = "OFF", ["Off"] = "OFF", ["None"] = "なし", ["Empty"] = "なし",
  ["(none listed)"] = "（未登録）", ["Japanese"] = "日本語",
  ["Auto Guard"] = "オートガード", ["Own Slot"] = "専用の枠", ["Playback Slot"] = "再生スロット",
  ["Towards"] = "相手側へ", ["Away"] = "反対側へ", ["Random"] = "ランダム",
  ["Random (All)"] = "ランダム（全部）", ["Random (Left/Right Only)"] = "ランダム（左右）",
  ["Normal"] = "普通", ["Fast"] = "速い", ["Fastest"] = "毎Tick",
  ["Stand Block"] = "立ちガード", ["All Guard"] = "全部ガード",
  ["Push Block (All Light)"] = "全部ガード＋AG 弱", ["Push Block (All Medium)"] = "全部ガード＋AG 中",
  ["Push Block (All Heavy)"] = "全部ガード＋AG 強",
  ["After Hit Guard"] = "2発目からガード", ["First Guard Only"] = "1発目だけガード",
  ["Guard Cancel"] = "ガードキャンセル", ["Push Block"] = "AG",
  ["Reversal - Char. Specific"] = "リバーサル・必殺技",
  ["Reversal - Recording"] = "リバーサル・録画を再生",
  ["Reversal - Specified"] = "リバーサル・入力指定",
  ["Reversal - Action Steps"] = "リバーサル・アクションステップ",
  ["Reversal - Action Patterns"] = "リバーサル・アクションパターン",
  ["Counter - Char. Specific"] = "カウンター・必殺技",
  ["Counter Attack - Specified"] = "カウンター・入力指定",
  ["Counter Attack - Recording"] = "カウンター・録画を再生",
  ["PB Recording"] = "AGの後に録画を再生",
  ["Forward Dash"] = "前ダッシュ", ["Forward Dash Cancel"] = "前ダッシュキャンセル",
  ["Back Dash"] = "後ろダッシュ", ["Back Dash Cancel"] = "後ろダッシュキャンセル",
  ["Super Jump Forward"] = "前スーパージャンプ", ["Super Jump"] = "スーパージャンプ",
  ["Super Jump Back"] = "後ろスーパージャンプ", ["Character Specific"] = "必殺技",
  ["As Is"] = "そのまま",
  ["No Action"] = "反撃しない", ["In the Air"] = "空中で反撃", ["On Landing"] = "着地で反撃",
  ["Punch"] = "P", ["Kick"] = "K", ["Three Punch"] = "PP（ES）", ["Three Kick"] = "KK（ES）",
  ["All Light"] = "弱だけ", ["All Medium"] = "中だけ", ["All Heavy"] = "強だけ",
  ["Ascending"] = "弱から強", ["Descending"] = "強から弱",
  ["Light"] = "弱", ["Medium"] = "中", ["Heavy"] = "強",
  ["Auto"] = "自動", ["Auto (After)"] = "自動（動けたら）", ["Auto (Landing)"] = "自動（着地）",
  ["X Only"] = "横だけ", ["X,Y,Triangle"] = "縦横と三角形",
  -- Anak Projectile
  ["Bulleta St.Hk"] = "バレッタ 立ち強K", ["Bulleta Missile"] = "バレッタ ミサイル",
  ["Demitri Chaos Flare"] = "カオスフレア", ["Morrigan Soul Fist"] = "ソウルフィスト",
  ["Morrigan Air Soul Fist"] = "空中ソウルフィスト", ["Anakaris Curse"] = "王家の裁き",
  ["Aulbath Sonic Wave"] = "ソニックウェーブ", ["Lei-Lei Anki Oh"] = "暗器砲",
  ["Lilith Soul Flash"] = "ソウルフラッシュ", ["Jedah Dio Sega"] = "ディオ＝セーガ",
}
for _en, _ja in pairs(DIRECTIONS) do M.values[_en] = _ja end
for _en, _ja in pairs(MOTIONS) do M.values[_en] = _ja end

-- Where a row means something else by a word.
M.values_of = {
  ["P1 Min PB Presses"] = { ["Normal"] = "ゲームのまま" },
  ["Pit of Blame"] = { ["Normal"] = "通常" },
}

-- MOVES, as P2 Reversal List, Seq. Command Trainer and the Action Steps name them.
M.moves = {
  ["Taunt"] = "挑発", ["Pursuit"] = "追い打ち",
  -- Bulleta
  ["High Missile"] = "上段スマイル＆ミサイル", ["High Smile & Missile"] = "上段スマイル＆ミサイル",
  ["Low Missile"] = "下段スマイル＆ミサイル", ["Low Smile & Missile"] = "下段スマイル＆ミサイル",
  ["Vert Missile"] = "ハッピー＆ミサイル", ["Hop & Missile"] = "ハッピー＆ミサイル",
  ["Molotov Cocktail"] = "チアー＆ファイア", ["Cheer & Fire"] = "チアー＆ファイア",
  ["Basket"] = "シャイネス＆ストライク", ["Tell Me Why"] = "テルミーホワイ",
  ["Apple 4 You"] = "アップルフォーユー", ["Apple For You"] = "アップルフォーユー",
  ["Beautiful Memory"] = "ビューティフルメモリー", ["Sentimental Typhoon"] = "センチメンタルタイフーン",
  ["Cool Hunting"] = "クールハンティング",
  -- Demitri
  ["Ground Chaos Flare"] = "カオスフレア", ["Chaos Flare"] = "カオスフレア",
  ["Demon Cradle"] = "デモンクレイドル", ["Dash DP"] = "ダッシュ昇竜",
  ["Negative Stolen"] = "ネガティブストーレン", ["Bat Spin"] = "バットスピン",
  ["Demon Billion"] = "デモンビリオン", ["Midnight Bliss"] = "ミッドナイトブリス",
  ["Midnight Pleasure"] = "ミッドナイトプレジャー",
  -- Gallon
  ["Climb Razor"] = "クライムレイザー", ["Million Flicker"] = "ミリオンフリッカー",
  ["Dragon Cannon"] = "ドラゴンキャノン", ["Moment Slice"] = "モーメントスライス",
  ["Horiz. Beast Cannon (qcf)"] = "ビーストキャノン",
  ["Vert. Beast Cannon (dp)"] = "ビーストキャノン（対空）",
  ["Diagonal Beast Cannon"] = "ビーストキャノン（対空）",
  ["8 Beast Cannon"] = "ビーストキャノン（8）",
  ["Wild Circular"] = "ワイルドサーキュラー", ["Quick Move"] = "クイックムーブ",
  -- Victor
  ["Gyro Crush"] = "ジャイロクラッシュ", ["Giga Burn"] = "ギガバーン",
  ["Giga Hammer ~~Easter Egg~~"] = "ギガハンマー（隠し）",
  ["Giga Buster ~~Easter Egg~~"] = "ギガバスター（隠し）",
  ["Mega Shock"] = "メガショック", ["Mega Spike"] = "メガスパイク", ["Mega Stake"] = "メガステイク",
  ["Mega Forehead"] = "メガフォーリッド", ["Minimum Step"] = "ミニマムステップ",
  ["Thunder Break"] = "サンダーブレイク", ["Gerdenheim 3"] = "ゲルデンハイム３",
  -- Zabel
  ["Skull Sting"] = "スカルスティング", ["Death Voltage"] = "デスボルテージ",
  ["Skull Punish"] = "スカルパニッシュ", ["Evil Scream"] = "イービルスクリーム",
  ["Hell Dunk"] = "ヘルダンク", ["Hell Gate"] = "ヘルズゲート", ["Hells Gate"] = "ヘルズゲート",
  ["Death Hurricane"] = "デスハリケーン",
  -- Morrigan
  ["Finishing Shower"] = "フィニッシングシャワー", ["Shadow Blade"] = "シャドウブレイド",
  ["Soul Fist"] = "ソウルフィスト", ["Darkness Illusion"] = "ダークネスイリュージョン",
  ["Cryptic Needle"] = "クリプティックニードル", ["Valkyrie Turn"] = "バルキリーターン",
  ["Vector Drain"] = "ベクタードレイン",
  -- Anakaris
  ["Coffin"] = "棺の舞", ["The Dance of Coffins"] = "棺の舞",
  ["Spell of Turn - IN"] = "言霊返し（吸う）", ["Spell of Turning (IN)"] = "言霊返し（吸う）",
  ["Spell of Turn - OUT"] = "言霊返し（吐く）", ["Spell of Turning (OUT)"] = "言霊返し（吐く）",
  ["Curse"] = "王家の裁き", ["Royal Judgement (Air)"] = "王家の裁き（空中）",
  ["Cobra Blow"] = "コブラブロー", ["Hands"] = "ミイラドロップ", ["Mummy Drop"] = "ミイラドロップ",
  ["Pit to Underworld"] = "奈落の穴", ["The Pit to the Underworld"] = "奈落の穴",
  ["Pharoah Magic"] = "ファラオマジック", ["Pharaoh Magic"] = "ファラオマジック",
  ["P. Salvation"] = "ファラオサルベーション", ["Pharaoh Salvation"] = "ファラオサルベーション",
  ["P. Salvation (Unused)"] = "サルベーション（未使用）",
  ["Pharoah Decoration"] = "ファラオデコレーション", ["Pharaoh Decoration"] = "ファラオデコレーション",
  ["Pit of Blame"] = "咎めの穴",
  -- Felicia
  ["22+KK"] = "EXチャージ（22＋KK）", ["Command Taunt"] = "コマンド挑発",
  ["Rolling Buckler"] = "ローリングバックラー", ["Delta Kick"] = "デルタキック",
  ["Cat Spike"] = "キャットスパイク", ["Hell Cat"] = "ヘルキャット",
  ["Dancing Flash"] = "ダンシングフラッシュ", ["Please Help me"] = "プリーズヘルプミー",
  -- Bishamon
  ["Kienzan"] = "鬼炎斬", ["Kienzen"] = "鬼炎斬",
  ["Iai Giri High"] = "上段居合斬り", ["Iai Giri Low"] = "下段居合斬り",
  ["K.D."] = "絡め魂", ["Karame Dama"] = "絡め魂",
  ["Command Throw"] = "切り捨て御免", ["Kirisute Gomen"] = "切り捨て御免",
  ["Oni Kubi"] = "鬼首捻り", ["Oni Kubi Hineri"] = "鬼首捻り",
  ["Bricks"] = "閻魔石", ["Enma Seki"] = "閻魔石", ["Togakubi Sarashi"] = "とが首さらし",
  -- Aulbath
  ["Sonic Wave"] = "ソニックウェーブ", ["Gas"] = "ポイズンブレス", ["Poison Cloud"] = "ポイズンブレス",
  ["Aqua Spread"] = "アクアスプレッド", ["Sea Rage"] = "シーレイジ", ["Water Jail"] = "ウォータージェイル",
  ["Direct Scissors"] = "ダイレクトシザーズ", ["Gem's Anger"] = "ジェムズアンガー",
  ["Crystal Lancer"] = "クリスタルランサー", ["Trick Fish"] = "トリックフィッシュ",
  -- Sasquatch
  ["Big Breath"] = "ビッグブレス", ["Big Banana"] = "ビッグトラップ", ["Big Blow"] = "ビッグブロウ",
  ["Big Towers"] = "ビッグタワーズ", ["Big Typhoon"] = "ビッグタイフーン", ["Big Freezer"] = "ビッグフリーザ",
  ["Big Swing"] = "ビッグスイング", ["Big Sledge"] = "ビッグスレッジ", ["Big Brunch"] = "ビッグブランチ",
  ["Big Eisban"] = "ビッグアイスバーン", ["Big Eisbahn"] = "ビッグアイスバーン",
  -- Q-Bee
  ["Delta-A"] = "△A", ["SxP"] = "Sxp", ["OM"] = "O.M.", ["C>R"] = "C→R", ["QJ"] = "Qj", ["+B"] = "＋B",
  ["R.M."] = "R.M.",
  -- Lei-Lei
  ["Ankihou"] = "暗器砲", ["Henkyouki"] = "返響器", ["Senpuubu"] = "旋風舞", ["Houtengeki"] = "放天撃",
  ["Chireitou"] = "地霊刀", ["Tenraiha"] = "天雷破", ["Chuukadan"] = "中華弾",
  -- Lilith
  ["Shining Blade"] = "シャイニングブレイド", ["Soul Flash"] = "ソウルフラッシュ",
  ["Merry Twirl"] = "メリーターン", ["Merry Turn"] = "メリーターン",
  ["Splendor Love"] = "スプレンダーラブ", ["Mystic Arrow"] = "ミスティックアロー",
  ["Puppet Show"] = "グルーミーパペットショウ", ["Gloomy Puppet"] = "グルーミーパペットショウ",
  ["LI"] = "ルミナスイリュージョン", ["Luminous Illusion"] = "ルミナスイリュージョン",
  -- Jedah
  ["Dio Sega"] = "ディオ＝セーガ", ["Finale Rosso"] = "フィナーレ＝ロッソ",
  ["Prova di servo"] = "プロヴァ＝ディ＝セルヴォ", ["Ira Spinta"] = "イラ＝スピンタ",
  ["Ira Spinta (Air)"] = "イラ＝スピンタ（空中）", ["Nero Fatica"] = "ネロ＝ファティカ",
  ["San Bassale"] = "サングェ＝パッサーレ",
}

-- WHAT STANDS BY ITSELF: the line at the bottom, the warnings, the titles.
M.lines = {
  -- menu.lua
  ["MP: Reset to default"] = "MP：初期設定に戻す",
  ["HP: Back to tabs"] = "HP：タブへ戻る",
  ["Right or LP: Asks, then saves"] = "右/LP：確認してから保存",
  ["Right or LP: Closes the menu, then restores"] = "右/LP：メニューを閉じて戻す",
  ["Right/LP: Open details"] = "右/LP：設定を開く",
  ["LP: Place again   MP: Reset   HP: Place + close"] = "LP：置き直す  MP：OFFに戻す  HP：置いて閉じる",
  ["Right or LP: Open"] = "右/LP：開く",
  ["Right or LP: Edit"] = "右/LP：編集する",
  ["Right / LP / MP: Asks before resetting"] = "右/LP/MP：確認してから戻す",
  ["Random Guard % is 0%: the dummy never blocks."] = "ガードの確率が0%：ガードしない",
  ["Random Guard Action % is 0%: it never runs."] = "反撃の確率が0%：反撃しない",
  ["Push Block Type is None: no push block."] = "AGの押し方が「なし」：AGをしない",
  ["No absorbed projectile: OUT does not run."] = "飛び道具を吸っていない：出ない",
  -- its boxes
  ["Left: -   Right: +   MP: Reset"] = "左：減らす  右：増やす  MP：戻す",
  ["Left or LP: Back"] = "左/LP：戻る",
  ["Copy the quick take to"] = "クイック録画のコピー先",
  ["Right or LP: copy here (replaces it)  Left: back"] = "右/LP：ここへコピー  左：戻る",
  ["Left or LP: leave the slots alone"] = "左/LP：コピーしない",
  ["Right or LP: Reset the tab"] = "右/LP：タブを戻す",
  ["Left or LP: Leave it alone"] = "左/LP：何もしない",
  ["Save the state here?"] = "今の状態を保存しますか？",
  ["Right or LP: Save   Left: Back"] = "右/LP：保存  左：戻る",
  ["Left or LP: Do not save"] = "左/LP：保存しない",
  -- actionSequenceEditor.lua
  ["Up/Down: Select   Right or LP: Enter   Left: Back"] = "上下：選ぶ  右/LP：開く  左：戻る",
  ["Up/Down: Select   Right or LP: Enter   MP: Remove   Left: Back"] =
    "上下：選ぶ  右/LP：開く  MP：消す  左：戻る",
  ["Up/Down: Select   Right or LP: Open   MP: Tick   Left: Back"] =
    "上下：選ぶ  右/LP：開く  MP：チェック  左：戻る",
  ["Up/Down: Select   Right or LP: Apply   Left: Back"] = "上下：選ぶ  右/LP：決定  左：戻る",
  ["Up/Down: Select   Right or LP: Toggle   Left: Back"] = "上下：選ぶ  右/LP：切り替え  左：戻る",
  ["Left, Right or LP: Back"] = "左/右/LP：戻る",
  ["Left: fewer   Right: more   MP: Reset"] = "左：減らす  右：増やす  MP：戻す",
  ["Left: earlier   Right: later"] = "左：前へ  右：後ろへ",
  ["USE THE KEYBOARD in the other window"] = "別の窓にキーボードで入力",
  ["Use the file window that has opened"] = "開いたファイルの窓で選ぶ",
  ["Random Guard Action % is 0%, so this never runs (Dummy tab)."] =
    "反撃の確率が0%なので、これは動かない（ダミータブ）",
  ["Open this step to change what it does and when it starts."] =
    "開くと、何をするか、いつ始めるかを変えられる。",
  ["Add a step to the end of the list."] = "最後にステップを1つ足す。",
  ["Keep this list. Guard Action Type is what runs it."] = "保存する。ダミーに出させるのは「反撃」の設定。",
  ["Leave without saving. Nothing changes."] = "保存しないで戻る。何も変わらない。",
  ["What the dummy does on this step."] = "このステップでダミーがすること。",
  ["When this step starts, counted from the step before. Step one: from the trigger."] =
    "いつ始めるか。前のステップから数える（1はきっかけから）。",
  ["Held with the button. Attack takes a direction, Custom a motion."] =
    "ボタンと一緒に入れる。攻撃は方向、カスタムはコマンド。",
  ["Pressed on the last input of the motion. None does the motion alone."] =
    "コマンドの最後の入力で押す。なしなら、コマンドだけ。",
  ["Keeps the direction until the next step. Charge moves: Yes on every step before."] =
    "次のステップまで入れ続ける。タメ技は、前のステップも全部ON。",
  ["Adds a random 0 to this many Ticks after the Wait, new each time. 0 is off."] =
    "待ちの後に、0〜この値のTickを毎回ランダムに足す。0で無効。",
  ["Where this step sits in the list. Left and Right move it."] = "このステップの順番。左右で動かす。",
  ["Remove this step from the list. Asks first."] = "このステップを消す。先に確認が出る。",
  ["Empty the list back to one step. Asks first."] = "全部消して、最初の1ステップに戻す。先に確認が出る。",
  ["Back to the previous screen."] = "前の画面に戻る。",
  ["After: starts once the dummy can act. A dash after its own move: as it ends."] =
    "動けるようになったら始める。技の後のダッシュは、技の終わりと同時。",
  ["Landing: a motion goes in during the fall so its last input lands on touchdown."] =
    "落ちている間に入力し、最後の入力を着地に合わせる。",
  ["Rapid: repeats the light button off the animation, with no hit needed."] =
    "弱攻撃の連打キャンセル。当たっていなくても出る。",
  ["Chain: into the next normal at the first tick the game takes it. Missed: After."] =
    "チェーンでつながる最初のTickに押す。だめなら、動けたら出す。",
  ["Cancel: starts on contact, so the hit stop holds the whole motion. Missed: After."] =
    "当たった瞬間から入力してキャンセル。だめなら、動けたら出す。",
  ["Late Cancel: the latest tick the cancel is sure to be taken. Missed: After."] =
    "確実につながる、いちばん遅いキャンセル。だめなら、動けたら出す。",
  ["Fixed Ticks: a number of ticks you set, counted from the step before."] =
    "Tick数を自分で決める。前のステップから数える。",
  ["Fastest: the earliest tick measured for this pair, counted from the step before."] =
    "この組み合わせで測った、いちばん早いTick。前のステップから数える。",
  ["Not Measured: nobody has timed this pair yet. Pick Fixed Ticks and set a number."] =
    "この組み合わせは、まだ測っていない。Tick数を指定して使う。",
  ["Step one counts its ticks from the trigger - there is no step before it."] =
    "ステップ1は、きっかけから数える（前のステップが無いため）。",
  ["A new random number of Ticks, 0 up to this, after the Wait each time."] =
    "待ちの後に足すTick。0〜この値を、毎回ランダムに引き直す。",
  -- its windows
  ["USE YOUR KEYBOARD."] = "キーボードで入力してください。",
  ["A window has opened for the name of the new pattern."] = "新しいパターンの名前を入れる窓が開きました。",
  ["A window has opened for the name of this pattern."] = "このパターンの名前を変える窓が開きました。",
  ["The game is stopped until you close it."] = "窓を閉じるまで、ゲームは止まっています。",
  ["If it goes behind this one, it comes back on top. Click it."] =
    "後ろに隠れても、また前に出ます。クリックしてください。",
  ["Cancel there changes nothing."] = "キャンセルを押すと、何も変わりません。",
  ["A FILE WINDOW HAS OPENED."] = "ファイルを選ぶ窓が開きました。",
  ["Pick where to save the pattern file."] = "パターンのファイルを保存する場所を選んでください。",
  ["Pick where to open the pattern file."] = "読み込むパターンのファイルを選んでください。",
  ["Import adds to this list. Nothing is replaced,"] = "読み込んだものは一覧に足され、今あるものは残ります。",
  ["and what arrives starts unticked."] = "読み込んだものは、チェックなしで入ります。",
  ["CANCELLED"] = "取りやめました",
  ["ERROR: there is nothing saved to send"] = "エラー：保存したパターンがありません",
  ["ERROR: that pattern is gone"] = "エラー：そのパターンは、もうありません",
  ["ERROR: that is not a pattern file"] = "エラー：パターンのファイルではありません",
  ["ERROR: nothing usable in that file"] = "エラー：使えるパターンが入っていません",
  -- recordingWizard.lua
  ["SELECT RECORDING SLOT"] = "録画するスロットを選ぶ",
  ["Back to menu"] = "メニューに戻る",
  ["LP / Right: Choose   MP: Cancel"] = "LP/右：選ぶ  MP：やめる",
  ["Lua key 1 : Cancel wizard"] = "Lua Hotkey 1：中止",
  ["START MOVING TO RECORD!"] = "動くと録画が始まります",
  ["Control : P2"] = "操作：P2",
  ["Recording starts with first input."] = "最初の入力で録画が始まる",
  ["Positions saved - restored when done."] = "終わると、2人とも今の位置に戻る",
  ["RECORDING..."] = "録画中…",
  ["PLAYING BACK..."] = "再生中…",
  ["Watch the dummy repeat what you recorded."] = "録画した動きを、ダミーが再生します",
  ["Facing reversed - inputs mirrored."] = "向きが逆なので、入力を左右反転",
  ["LP / Right: Choose   MP: Record Again   LK: Play Again"] = "LP/右：決定  MP：録り直す  LK：もう一度再生",
  ["Lua key 1 : Cancel wizard (discards)"] = "Lua Hotkey 1：中止（録画は残らない）",
  ["Save to This Slot"] = "このスロットに保存",
  ["Record Again"] = "録り直す",
  ["Play Again"] = "もう一度再生",
  ["RECORDING WAS INTERRUPTED - DISCARDED"] = "録画が中断されました（保存していません）",
  ["RECORDING WAS EMPTY - DISCARDED"] = "何も入力されていません（保存していません）",
  ["RECORDING CANCELLED"] = "録画を中止しました",
  ["RECORDING WIZARD ERROR"] = "録画ウィザードのエラー",
}

-- LINES WITH SOMETHING IN THEM: a number, a name, what is held.
local HELD = { up = "上", down = "下", left = "左", right = "右", ["(none)"] = "なし" }
local function held(_keys) return HELD[_keys] or (_keys:gsub("%l+", HELD)) end
local function stamp(_when) return _when == "Empty" and "（空）" or _when == "Saved" and "録画あり" or _when end
local function who(_name) return M.characters[_name] or _name end
M.patterns = {
  -- menu.lua
  { "^Enable Slot (%d)$", function(_n) return "スロット" .. _n end },
  { "^Enable Slot (%d)  (.+)$", function(_n, _when) -- a time that opens with the weekday does without it
    return "スロット" .. _n .. "  " .. _when:gsub("^%a%a%a ", "")
  end },
  { "^Slot (%d)  (.+)$", function(_n, _when) return "スロット" .. _n .. "  " .. (_when == "(empty)" and "（空）" or _when) end },
  { "^(.-)  %(playing%)$", function(_name) return M.names[_name] and M.names[_name] .. "（再生中）" end },
  { "^Reset (%a+) to defaults%?$", function(_tab) return M.names[_tab] and M.names[_tab] .. "タブを初期設定に戻しますか？" end },
  { "^(.-)   HP: Back to tabs$", function(_legend)
    return M.lines[_legend] and M.lines[_legend] .. "  " .. M.lines["HP: Back to tabs"]
  end },
  -- actionSequenceEditor.lua: the result of a file window
  { "^OK  (%d+) added, (%d+) skipped$", function(_n, _not) return "OK  " .. _n .. "個を追加（" .. _not .. "個は使えません）" end },
  { "^OK  (%d+) added$", function(_n) return "OK  " .. _n .. "個を追加" end },
  { "^ERROR: that file is for (.-), not (.-)%. Nothing was added%.$", function(_of, _now)
    return "エラー：" .. who(_of) .. "用です（今は" .. who(_now) .. "）。追加していません。"
  end },
  { "^ERROR: could not read the chosen file", function() return "エラー：選んだファイルを読めませんでした" end },
  { "^ERROR: could not write the %a+ file$", function() return "エラー：一時ファイルを書けませんでした" end },
  { "^ERROR: ([ -~]+)$", function(_what) return "エラー：" .. _what end }, -- for whoever looks into it
  -- recordingWizard.lua
  { "^Slot (%d) : (.+)$", function(_n, _when) return "スロット" .. _n .. "：" .. stamp(_when) end },
  { "^Slot : (%d)$", function(_n) return "スロット：" .. _n end },
  { "^GET READY%.%.%. ([%d%.]+)$", function(_s) return "まもなく開始… " .. _s end },
  { "^Ready : yes   Held : (.*)$", function(_keys) return "準備：OK  入力中：" .. held(_keys) end },
  { "^Ready : no %- release all inputs   Held : (.*)$", function(_keys)
    return "準備：レバーとボタンを離す  入力中：" .. held(_keys)
  end },
  { "^Raw frames : (%d+)$", function(_n) return "録画したフレーム：" .. _n end },
  { "^Free%+idle : (%d+) / (%d+)$", function(_n, _of) return "何もしていないフレーム：" .. _n .. " / " .. _of end },
  { "^Auto%-complete after (%d+) free frames %((%d+) sec%)%.$", function(_n, _s)
    return "何もせず" .. _s .. "秒（" .. _n .. "フレーム）たつと終わる"
  end },
  { "^Held : (.*)$", function(_keys) return "入力中：" .. held(_keys) end },
  { "^SAVE TO SLOT (%d)%?$", function(_n) return "スロット" .. _n .. "に保存しますか？" end },
  { "^Overwrites the recording from (.+)$", function(_when)
    return _when == "Saved" and "今ある録画を上書きします" or _when .. " の録画を上書きします"
  end },
  { "^Slot (%d) is empty%.$", function(_n) return "スロット" .. _n .. "は空です" end },
  { "^(.-)   %(still moving%)$", function(_choice)
    local _open, _name, _close = _choice:match("^(<? *)(.-)( *>?)$")
    return M.lines[_name] and _open .. M.lines[_name] .. _close .. "（まだ動作中）"
  end },
  { "^COULD NOT WRITE SLOT (%d)$", function(_n) return "スロット" .. _n .. "に書けませんでした" end },
  { "^RECORDING COMPLETE %- SAVED TO SLOT (%d)$", function(_n) return "録画をスロット" .. _n .. "に保存しました" end },
}

local function value_of(_name, _value)
  local _own = M.values_of[_name]
  local _ja = _own ~= nil and _own[_value] or M.values[_value] or M.moves[_value]
  if _ja ~= nil then return _ja end
  local _n = _value:match("^Slot (%d)$")
  if _n ~= nil then return "スロット" .. _n end
  _n = _value:match("^Auto %((%d+)%)$")
  if _n ~= nil then return "自動（" .. _n .. "）" end
  -- Whose steps or patterns, and how many: "Demitri : 5 steps", "Demitri : 3/12".
  -- The number alone where the two would run into the scroll bar.
  local _who, _what = _value:match("^(.-) : (.+)$")
  if _who ~= nil then
    _n = _what:match("^(%d+) steps?$")
    _what = _n ~= nil and _n .. "個" or M.values[_what] or _what
    _who = who(_who) .. " " .. _what
    return globals.jaText.width(_who) <= 82 and _who or _what
  end
  -- Buttons and sides are written the same way in either language, numbers and
  -- the pictures of the stage too.
  if _value:match("^[LMHPK%+]+$") or _value:match("^P[12]$") or _value == "ES" or not _value:find("%a") then
    return _value
  end
  return nil
end

local function body_of(_body)
  local _ja = M.lines[_body] or M.names[_body]
  if _ja ~= nil then return _ja end
  local _name, _value = _body:match("^(.-) : (.*)$")
  if _name ~= nil then
    _name, _value = body_of(_name), value_of(_name, _value)
    if _name ~= nil and _value ~= nil then return _name .. "：" .. _value end
  end
  for _, _p in ipairs(M.patterns) do
    local _a, _b = _body:match(_p[1])
    if _a ~= nil then
      _ja = _p[2](_a, _b)
      if _ja ~= nil then return _ja end
    end
  end
  return nil
end

-- What an indented row may take before the scroll bar stands in its way (menu_layout
-- in menu.lua). A wider one gives up the space before the mark at its end.
local ROW_WIDTH = 197

-- THE JAPANESE FOR A LINE, nil when there is none. The rows are the same ones frame
-- after frame, so each is put together once and kept.
local known, known_count = {}, 0
function M.of(_text)
  local _ja = known[_text]
  if _ja == nil then
    local _open, _body, _close = _text:match("^(<? *)(.-)( *>?)$")
    _ja = body_of(_body)
    if _ja ~= nil then
      _ja = _open .. _ja .. _close:gsub("  >", " >")
      if globals.jaText.width(_ja) > ROW_WIDTH then _ja = _ja:gsub(" >$", ">") end
    end
    if known_count >= 512 then known, known_count = {}, 0 end
    known[_text], known_count = _ja or false, known_count + 1
  end
  return _ja or nil
end

-- What menu.lua and the other two call for gui.text while the menu is in Japanese.
function M.text(_x, _y, _text, _colour, _border)
  local _ja = M.of(_text)
  if _ja == nil then return gui.text(_x, _y, _text, _colour, _border) end
  globals.jaText.put(_x, _y, _ja, _colour, _border)
end

-- THE STEP EDITOR. A row there is made of parts - which step, when, what - and
-- each of them has its own column.
M.groups = {
  ["Attack"] = "攻撃", ["Special"] = "必殺技", ["EX Special"] = "EX必殺技", ["Pursuit"] = "追い打ち",
  ["Dash"] = "ダッシュ", ["Air Dash"] = "空中ダッシュ", ["Jump"] = "ジャンプ",
  ["Super Jump"] = "スーパージャンプ", ["Stand"] = "立ち", ["Crouch"] = "しゃがみ", ["Custom"] = "カスタム",
}
M.parts = {
  -- rows, and the headings of what they open
  ["Wait"] = "待ち", ["Random Delay"] = "ランダムな遅れ", ["Action"] = "行動", ["Direction"] = "方向",
  ["Motion"] = "コマンド", ["Button"] = "ボタン", ["Hold"] = "入れっぱなし", ["Move Step"] = "順番",
  ["Remove This Step"] = "このステップを消す", ["Remove"] = "消す", ["Position"] = "位置",
  ["+ Add Step"] = "＋ ステップを足す", ["Save"] = "保存", ["Back Without Saving"] = "保存せずに戻る",
  ["Clear All Steps"] = "全部のステップを消す", ["Clear All"] = "全部消す", ["Back"] = "戻る",
  ["Edit"] = "ステップを編集", ["Use in Random"] = "ランダムの候補に入れる",
  ["Rename"] = "名前を変える", ["Copy"] = "コピー", ["Move"] = "順番を変える", ["Delete"] = "削除",
  ["Export this Pattern"] = "このパターンをファイルに書き出す",
  ["New"] = "新しく作る", ["Add from current Steps"] = "今のアクションステップから作る", ["Add"] = "今のステップから作る",
  ["Export to a File"] = "全部をファイルに書き出す", ["Export"] = "書き出す",
  ["Import from a File"] = "ファイルから読み込む", ["Import"] = "読み込む", ["Close"] = "閉じる",
  -- when a step starts
  ["After"] = "動けるようになったら", ["Landing"] = "着地に合わせる", ["Rapid"] = "連打キャンセル",
  ["Chain"] = "チェーン", ["Cancel"] = "キャンセル", ["Late Cancel"] = "遅めのキャンセル",
  ["Fixed Ticks"] = "Tick数を指定", ["Fastest (Not Measured)"] = "最速（未測定）",
  ["Auto (Fastest)"] = "自動（最速）", ["Auto (After)"] = "自動（動けたら）", ["Auto (Landing)"] = "自動（着地）",
  ["Auto (Rapid Fire)"] = "自動（連打）", ["Auto (Chain)"] = "自動（チェーン）", ["Auto (Cancel)"] = "自動（キャンセル）",
  ["Auto (Late Cancel)"] = "自動（遅めキャンセル）", ["Auto (Not Measured)"] = "自動（未測定）",
  -- what it does
  ["Charge Back-Forward"] = "後ろタメ前", ["Charge Down-Up"] = "下タメ上",
  ["Forward Cancel"] = "前キャンセル", ["Back Cancel"] = "後ろキャンセル", ["Nothing"] = "何もしない",
  ["None"] = "なし", ["Elec.MP"] = "電撃中P", ["Elec.HP"] = "電撃強P", ["Elec.MK"] = "電撃中K", ["Elec.HK"] = "電撃強K",
  -- the questions
  ["Yes"] = "ON", ["No"] = "OFF",
  ["No, keep it"] = "いいえ、残す", ["Yes, remove it"] = "はい、消す",
  ["Yes, delete this pattern"] = "はい、このパターンを削除する",
  ["No, keep them"] = "いいえ、残す", ["Yes, clear all steps"] = "はい、全部消す",
  ["Save and go back"] = "保存して戻る", ["Go back without saving"] = "保存せずに戻る",
  ["Save and Close"] = "保存して閉じる", ["Close Without Saving"] = "保存せずに閉じる",
}
local KEEP_EDITING = "編集を続ける" -- "Cancel" where the question is whether to leave

-- _short: in fewer words, for a list with a row too wide for the panel.
local function part(_text, _short)
  _text = _text:gsub(" +$", "")
  local _ja = M.parts[_text] or DIRECTIONS[_text] or MOTIONS[_text] or M.moves[_text] or M.groups[_text]
  if _ja == nil then
    -- "Auto (8)", "Fastest (8)", "5 Ticks", "0-5 Ticks", and a value being moved.
    local _what, _n = _text:match("^(%a+) %((%d+)%)$")
    if _what == "Auto" then _ja = "自動（" .. _n .. "）" elseif _what == "Fastest" then _ja = "最速（" .. _n .. "）" end
    _n = _text:match("^(.*%d) Ticks$")
    if _n ~= nil then _ja = _n .. " Tick" end
    local _open, _middle, _close = _text:match("^(< )(.*)( >)$")
    if _open ~= nil then _ja = _open .. part(_middle) .. _close end
  end
  if _ja ~= nil and _short then
    _ja = _ja:gsub("^自動（(.*)）$", function(_when) return tonumber(_when) and "自動" .. _when or _when end)
  end
  return _ja or _text
end

-- An item of a list, or what a row is set to: there "Back" is a direction.
local function item(_group, _text)
  if _text == "Neutral" and (_group == "Jump" or _group == "Super Jump") then return "垂直" end
  return DIRECTIONS[_text] or part(_text)
end

-- Longest first, "Super Jump" before "Jump": where the list has " : " between the
-- group and the item, the screen of one step has a space.
local GROUPS_IN_ORDER = {}
for _en in pairs(M.groups) do GROUPS_IN_ORDER[#GROUPS_IN_ORDER + 1] = _en end
table.sort(GROUPS_IN_ORDER, function(_a, _b) return #_a > #_b end)

-- "Attack : Down Back (Hold 30t) + LP"
local function action(_text, _short)
  local _what, _button = _text:match("^(.-) %+ (.+)$")
  _what = _what or _text
  local _held, _for = _what:match("^(.-) %(Hold ?(%d*t?)%)$")
  _what = _held or _what
  local _group, _item = _what:match("^(.-) : (.*)$")
  local _between = _group ~= nil and "：" or " "
  if _group == nil then
    for _, _g in ipairs(GROUPS_IN_ORDER) do
      if _what:sub(1, #_g + 1) == _g .. " " then
        _group, _item = _g, _what:sub(#_g + 2)
        break
      end
    end
  end
  local _ja = M.groups[_group] == nil and part(_what)
    or _short and _group:find("Special$") and item(_group, _item) -- the move says it is one
    or M.groups[_group] .. _between .. item(_group, _item)
  if _held ~= nil then
    _ja = _ja .. (_short and "（入れ" .. _for or "（入れっぱ" .. (_for ~= "" and " " .. _for or "")) .. "）"
  end
  return _ja .. (_button ~= nil and "＋" .. part(_button) or "")
end

local function parts_of(_label, _kind, _group, _short)
  if _kind == "no" and _label == "Cancel" then return { KEEP_EDITING } end
  local _n, _wait, _what = _label:match("^(%d+)  +(.-)  +(.+)$")
  if _n ~= nil then
    local _when, _more = _wait:match("^(.-)( %+0%-%d+t)$")
    return { _n, part(_when or _wait, _short) .. (_more or ""), action(_what, _short) }
  end
  local _in, _body = _label:match("^( *)(.*)$")
  local _name, _value = _body:match("^(.-) : (.*)$")
  if _name ~= nil and M.parts[_name] ~= nil then
    return { _in .. M.parts[_name] .. "：" .. (_name == "Action" and action(_value) or item(nil, _value)) }
  end
  return { _in .. (_kind == nil and item(_group, _body) or part(_body)) }
end

-- One row as its columns, and in .width the dots each of them takes. _kind and
-- _group say what row it is and which group's list it is in, where the words alone
-- do not. What the player typed, the name of a pattern, stays in gui.text's font.
local cells, cells_count = {}, 0
function M.cells(_label, _kind, _group, _short)
  local _key = table.concat({ _kind or "", _group or "", _short and "short" or "", _label }, "\n")
  local _row = cells[_key]
  if _row == nil then
    if _kind == "pattern" then
      _row = { _label, width = { #_label * 4 } }
    else
      _row = parts_of(_label, _kind, _group, _short)
      _row.width = {}
      for _i = 1, #_row do _row.width[_i] = globals.jaText.width(_row[_i]) end
    end
    if cells_count >= 4096 then cells, cells_count = {}, 0 end
    cells[_key], cells_count = _row, cells_count + 1
  end
  return _row
end

-- The heading, from its parts (place in actionSequenceEditor.lua). The name of a
-- pattern gives way to the rest, then the spaces.
function M.title(_at, _width)
  local _head = (_at.what == "ACTION PATTERNS" and "アクションパターン" or _at.number and "パターン"
    or "アクションステップ") .. "：" .. who(_at.who)
  if _at.number ~= nil then _head = _head .. " > " .. _at.number end
  local _tail = ""
  for _, _crumb in ipairs(_at.crumbs) do
    local _step = _crumb:match("^STEP (%d+)$")
    _tail = _tail .. " > " .. (_step ~= nil and "ステップ" .. _step or part(_crumb))
  end
  local _room = _width - globals.jaText.width(_head .. _tail)
  if _room < 0 then return ((_head .. _tail):gsub(" > ", ">")) end
  return _head .. (_at.name ~= nil and _room >= 40 and globals.jaText.cut(" " .. _at.name, _room) or "") .. _tail
end

return M
