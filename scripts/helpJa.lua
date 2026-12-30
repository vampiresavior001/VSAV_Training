-- THE MENU'S HELP TEXTS IN JAPANESE (Display > Language; user, 2026-12-26).
--
-- The key is the English text exactly as menu.lua has it. So a text reworded there
-- is not found here and is shown in English until its Japanese is brought up to
-- date - never an old translation of something that has changed since.
-- analysis/test_help_ja.lua lists the texts without one, and the ones left over.
--
-- What stands in 「」 is a row, a value or a button of a box, by the name menuJa.lua
-- has for it. The words a readout prints stay in English. The terms are the
-- Japanese manual's: AG, GC, Tick.
-- A text has thirteen lines of fourteen characters; the test measures that too.
-- A kanji the font lacks: analysis/make_ja_font.py.
local M = {}

M.texts = {
  -- Recording
  -- Quick Recording
  ["Coin: you take P2 and a take begins (its own slot, not the numbered ones).\nCoin again: it ends, P1 is yours and the take plays (Looped Playback and the\nstart wait apply). Coin while anything plays stops it and starts a take.\nOff: Coin only swaps sides. Not in the Recording Wizard."] =
    "Coinを押すと操作がP2に移り、録画が始まる（専用の枠に入り、スロット1〜5には入らない）。\nもう一度押すと終わって自分に戻り、録画した動きを再生する（「ループ再生」と「開始前のランダム待ち」も効く）。\n再生中に押すと、止めて新しい録画を始める。\nOFF：操作側を切り替えるだけ。\n「録画ウィザード」中は使えない。",
  -- Auto Trim
  ["Cuts the frames before the first input and after the last of a quick take.\nThe take starts where that first input was made from (Reset Distance Each\nLoop uses it). Pauses and held inputs in the middle are kept."] =
    "クイック録画から、最初の入力の前と、最後の入力の後を切る。\n始まりは、最初の入力をした位置になる（「ループごとに間合いを戻す」が使う）。\n途中の待ちや押しっぱなしは残る。",
  -- Coin Saves To
  ["Own Slot: a take stays in this dummy's quick slot. Copy to Slot puts it in a\nnumbered one.\nPlayback Slot: Coin to finish also writes the take over the Playback Slot\nbelow - WITHOUT ASKING. What was in that slot is lost."] =
    "専用の枠：ダミーごとの枠だけに入る。番号のスロットへは、「スロットへコピー」で入れる。\n再生スロット：Coinで終えたとき、下の「再生スロット」で選んだスロットにも確認なしで書く。そのスロットの元の録画は消える。",
  -- Play Quick Recording
  ["Plays this dummy's quick take, the way it plays after Coin. Press again\nto stop it. Volume Down stops it too."] =
    "Coinで録画した動きを、録画の直後と同じように再生する。\nもう一度押すと止まる。Volume Downでも止まる。",
  -- Copy to Slot
  ["Copies this dummy's quick take into a numbered slot. A window lists Slot 1\nto 5 with the date of each take: Up / Down choose, Right or LP copies (that\nslot's take is replaced), Left goes back. Coin Saves To above can do it at\nevery Coin instead."] =
    "クイック録画を、番号のスロットへコピーする。\n窓にスロット1〜5と録画の日時が出る。上下で選び、右かLPでコピー（元の録画は置き換わる）、左で戻る。\n上の「Coinの保存先」なら、Coinのたびに自動で書ける。",
  -- Recording P1 Guard
  ["While you record P2 (Coin or the Recording Wizard), P1 guards with the game's\nown Auto Guard, as Dummy > Guard = Auto Guard does for P2. No input is sent,\nso nothing of P1 goes into the take. It ends with the take.\nAuto Guard needs no lever and blocks highs and lows alike. Not throws."] =
    "P2を録画している間（Coinか「録画ウィザード」）、P1がゲームのオートガードでガードする。ダミータブの「ガード」のオートガードと同じ働き。\n入力は送らないので、P1の動きは録画に入らない。録画と一緒に終わる。\nレバー不要で、立ち・しゃがみに関係なくガードする。投げは防げない。",
  -- Save State
  ["Saves the game as it stands (Volume Up twice). Asks first: Yes saves. One\nstate, for this match and these characters. A playback or Action Steps keep\nrunning. Not while recording."] =
    "今の状態を保存する（Volume Up 2回と同じ）。確認が出て、「はい」で保存。\n保存は1つだけで、この試合とこのキャラの組み合わせ用。\n再生やアクションステップは動いたまま続く。録画中は保存できない。",
  -- Restore State
  ["Closes the menu and goes back to the state saved with Save State (Volume Up\nonce). What runs is stopped first. Not a state from another character select\nor game speed."] =
    "メニューを閉じて、「状態を保存」で保存した状態へ戻す（Volume Up 1回と同じ）。\n動いているものは先に止める。\nキャラを選び直す前の保存と、ゲーム速度が違う保存には戻せない。",
  -- Play After Restore
  ["A restore (Volume Up once, or Restore State) starts the recording you played\nlast from its start: the quick take or the Playback Slot. Nothing played\nsince the character select: nothing starts.\nRandom Start Wait and Looped Playback apply. A loop restores no state."] =
    "状態を戻したとき（Volume Up 1回か「状態を戻す」）、最後に再生した録画を最初から再生する。クイック録画か「再生スロット」が対象。\nキャラ選択の後に何も再生していなければ、始まらない。\n「開始前のランダム待ち」と「ループ再生」も効く。ループでは状態を戻さない。",
  -- Play Recording
  ["Play back the current recording slot, the same as the playback hotkey\n(Volume Down). LP or Right starts it; press again while running to stop it.\nWhich slot is used follows Playback Slot and Use Random Recording Slot below."] =
    "今のスロットの録画を再生する（Volume Downと同じ）。\nLPか右で始まり、再生中にもう一度押すと止まる。\n使うスロットは、下の「再生スロット」と「ランダム再生」で決まる。",
  -- Use Character Specific Slots
  ["Recording slots are kept per dummy character, so picking a different dummy\ngives you a different set of five.\nOff uses one set of five for everybody."] =
    "録画のスロットを、ダミーのキャラごとに分ける。ダミーを変えると、別の5つになる。\nOFF：全キャラ共通の5つを使う。",
  -- Playback Slot: Slot 1
  ["The slot Volume Down and Play Recording play, and Reversal / Counter Attack -\nRecording uses. Use Random Recording Slot picks among the enabled ones instead.\nRecording is Coin (Quick Recording, then Copy to Slot) or the Recording Wizard,\nwhich pick their own slot."] =
    "Volume Down、「録画を再生」、反撃の「リバーサル・録画を再生」と「カウンター・録画を再生」が使うスロット。\n「ランダム再生」がONなら、ONにしたスロットから選ぶ。\n録画はCoin（後で「スロットへコピー」）か「録画ウィザード」で行い、入れるスロットはそちらで選ぶ。",
  -- Looped Playback
  ["The playback slot will be played back when the current recording ends.\nThis works with random playback slots enabled below\nas well as with guard actions"] =
    "再生が終わるたびに、もう一度再生する。\n下の「ランダム再生」や、反撃での再生とも一緒に使える。",
  -- Loop Interval (Frames)
  ["Repeat interval shown as (Before/After).\nRight opens the child settings, where the stick alone sets both\nvalues. Before is counted after Reset Distance Each Loop warps\nthe characters back."] =
    "ループの間の待ち。（再生の前/再生の後）の順に、表示フレームで示す。\n右で設定が開き、レバーだけで両方を変えられる。\n「再生の後」：再生と動作が終わってから、位置を戻すまで。\n「再生の前」：「ループごとに間合いを戻す」が位置を戻してから、次の再生まで。",
  -- Random Start Wait
  ["Waits a random number of game Ticks, 0 up to this, before a recording starts\nplaying - drawn again every time. 0 is off.\nPlay Recording, the playback hotkey, every Looped Playback pass (after Loop\nInterval), and the Recording guard actions on the Dummy tab.\nThe Recording Wizard's check playback does not wait.\nThe same setting as Dummy > Random Start Wait."] =
    "再生を始める前に、0からこの値までのTickをランダムに待つ。毎回引き直す。0で無効。\n対象：「録画を再生」、Volume Down、ループの各回（ループの間隔の後）、ダミータブの録画を使う反撃。\n「録画ウィザード」の確認の再生は待たない。\nダミータブの「開始前のランダム待ち」と同じ設定。",
  -- Reset Distance Each Loop
  ["Puts both characters back to the distance the recording was made from, at the\nstart of every loop. Without it the two drift apart over the passes and the\nsetup you were practising stops happening.\nOnly works on recordings made from v11.4.1 on - the distance is stored in the\nrecording itself. A quick take stores where its first input was made from."] =
    "ループのたびに、2人を録画したときの間合いへ戻す。戻さないと少しずつずれて、練習したい状況が起きなくなる。\nv11.4.1以降の録画だけで使える（間合いは録画の中にある）。\nクイック録画は、最初の入力をした時点の間合いになる。",
  -- Auto-Flip Inputs on Side Switch
  ["On: the dummy's recordings, Action Steps and Specified inputs swap left and\nright when the characters switch sides. Off: each playback, run or loop lap\nuses the orientation at its first input, with no automatic left/right swap.\nDirection changes in the recording or Steps still occur as defined.\nUse Off to test cross-up option selects. The dummy's guard is unaffected.\nThe same setting as Dummy > Auto-Flip Inputs on Side Switch."] =
    "ON：左右が入れ替わると、ダミーの録画、アクションステップ、入力指定の反撃も、入力の左右を入れ替える。\nOFF：再生・実行・ループの各回の、最初の入力の向きのまま。録画やステップに入れた方向の変化は、そのまま出る。\nめくりのオプションセレクトを試すときはOFF。ダミーのガードには影響しない。\nダミータブの同じ行と共通の設定。",
  -- Use Random Recording Slot
  ["This can be used in two ways:\n 1) Random playback file on reversal.\n 2) Using looped playback mode a random playback file will be \n    played back when the current recording ends"] =
    "使い方は2つ。\n1) 反撃のとき、録画をランダムに選んで再生する。\n2) 「ループ再生」と合わせ、1つ終わるたびに次をランダムに選んで再生する。",
  -- Enable Slot 1
  ["Enable this slot for random recording"] =
    "このスロットを、ランダム再生の候補に入れる。",
  -- Recording Wizard
  ["Guided dummy recording. LP or Right to begin. Pick a slot, control switches to\nP2, and recording starts on your first input.\nIt auto-stops after 2 seconds of the dummy standing still, then plays it back\nonce so you can check it.\nAt the prompt: LP saves, MP records again, LK plays again. Lua key 1 cancels.\nBoth return to their starting positions first, inputs mirrored if facing flips."] =
    "案内つきで録画する。LPか右で開始。\nスロットを選ぶと操作がP2に移り、最初の入力で録画が始まる。\nダミーが2秒止まっていると終わり、確認の再生が1回流れる。\n確認画面：LPで保存、MPで録り直し、LKでもう一度再生。Lua Hotkey 1で中止。\n録り直しと再生の前に開始位置へ戻し、向きが変われば入力も左右を入れ替える。",

  -- Gauge
  -- P1 Max Life
  ["The value written to both life bars when the refill timer fires.\n288 is what the game itself starts a round with on the standard VITALITY\nsetting: it reads $FF815A, filled from a four entry table at ROM 0x0092B6\n(144 / 288 / 432 / 576) chosen by the cabinet's VITALITY dip.\nTwo bats is 288. A cabinet set to another entry starts somewhere else."] =
    "体力が戻るときに、赤と白の両方の体力へ書く値。\n288は、標準のVITALITY設定でラウンドを始める値。ゲームは$FF815Aを読み、元はROM 0x0092B6の表（144 / 288 / 432 / 576）で、筐体のVITALITYの設定で決まる。\nコウモリ2つで288。筐体の設定が違えば、始まりの値も違う。",
  -- P1 Refill Timer (seconds)
  ["This timer controls when the life meter will be refilled.\nOccurs this many seconds after being hit"] =
    "体力をいつ戻すか。やられやガードが終わってから、戻るまでの秒数。",
  -- P1 Infinite Dark Force
  ["The darkforce timer will be held at a value.\nDeactivate to end!"] =
    "ダークフォースの残り時間を、一定の値に保つ。\n終わらせるときはOFFにする。",

  -- Dummy
  -- Position: Off
  ["Places both characters on the stage. 1 is you, 2 is the dummy, | is the wall.\nWalls put the two touching; the middle puts them exactly where a round starts.\nOff leaves everyone alone. Left/Right pick an arrangement; the move starts\nonce the value has settled.\nLP places the pair at this setting again - practice walks them out of it.\nHP also closes the menu. Both do nothing on Off. MP resets to Off."] =
    "2人をステージに置く。1が自分、2がダミー、|が壁。\n壁ぎわは密着、中央はラウンド開始と同じ位置。\n左右で配置を選び、値が落ち着くと動く。OFFなら動かさない。\nLP：この配置へもう一度戻す（練習で位置がずれたとき）。HP：戻してメニューも閉じる。どちらもOFFでは働かない。MP：OFFに戻す。",
  -- Pose: None
  ["The dummy will hold this direction."] =
    "ダミーが、この方向にレバーを入れ続ける。",
  -- Wakeup: None
  ["Determines which direction the dummy will roll on knockdown"] =
    "ダウンしたダミーが、どちらへ移動起き上がりをするか。",
  -- Anak Projectile: None
  ["Choose Which Projectile Anakaris has eaten"] =
    "アナカリスが飲み込んでいる飛び道具を選ぶ。",
  -- Gloomy Puppet Show
  ["Select which Gloomy Puppet Show Lilith will perform.\n0 = random"] =
    "リリスのグルーミーパペットショウで、どれを出すかを選ぶ。\n0はランダム。",
  -- Lei-Lei Always Stun Item
  ["Lei-Lei will always toss a stun item"] =
    "レイレイが投げるものを、いつも相手をピヨらせるアイテムにする。",
  -- Random Throw Tech %: 0%
  ["How often the dummy escapes a throw.\nRolled once per throw, not per frame - a roll every frame would come out as\n100% whatever this said, which is what Random Guard Action % used to do.\n0% leaves the throw alone."] =
    "ダミーが投げ抜けする確率。\n投げ1回につき、1度だけ抽選する。毎フレーム抽選すると、何%にしても100%になってしまうため（以前の「反撃の確率」がそうだった）。\n0%なら投げ抜けしない。",
  -- Auto Mash: Off
  ["Mashes while grabbing, grabbed, or in a special hit reaction that mashing\nshortens: PPP + up and KKK + down by turns, never forward or back, so it\ndoes not tech the throw. Normal every 7 Ticks, Fast every 4, Fastest every\nTick: the most the game counts, not the fastest escape (random).\nNot while you control P2, a recording plays or records, in the wizard, or in\nthe menu. Show Mash Meter on the Display tab works even with this Off."] =
    "つかみ、つかまれ、レバガチャで短くなる特殊なやられで、PPP＋上とKKK＋下を交互に入れる。前と後ろは入れないので、投げ抜けしない。\n「普通」は7 Tick、「速い」は4 Tick、「毎Tick」は1 Tickごと。毎Tickは回数が最大で、最速の脱出とは限らない（乱数）。\nP2の操作中、再生中、録画中、ウィザード中、メニュー中は入れない。表示タブの「レバガチャの残り」はOFFでも使える。",
  -- Guard: None
  ["The dummy does not guard."] =
    "ダミーはガードしない。",
  -- Guard: Stand Block
  ["Stand Block holds Back while an attack is in range, by the game's own\nproximity check - projectiles too. Standing only."] =
    "攻撃が届く間合いにある間、後ろを入れてガードする。間合いはゲーム自身の判定で、飛び道具も含む。\n立ちガードだけ。",
  -- Guard: Auto Guard
  ["Auto Guard writes the game's own guard flag: it blocks without holding Back,\nhighs and lows alike. Not throws."] =
    "ゲーム内部のガードのフラグを書く。後ろを入れず、立ち・しゃがみに関係なくガードする。投げは防げない。",
  -- Guard: All Guard
  ["All Guard holds Back while an attack is in range and picks the height each\nhit needs: down for lows, standing for overheads and jump attacks, the Pose\nfor everything else."] =
    "攻撃が届く間合いにある間、後ろを入れ、攻撃ごとに必要な高さを選ぶ。下段はしゃがみ、中段とジャンプ攻撃は立ち、それ以外は「レバー方向」に従う。",
  -- Guard: Push Block (All Light)
  ["Push Block (All ...) guards like All Guard and pushes, at that strength,\nwithout needing Guard Action Type - so that stays free for what you test next."] =
    "「全部ガード」と同じようにガードし、選んだ強さでAGも出す。\n「反撃」の行を使わないので、次に試したいことをそちらで選べる。",
  -- Guard: After Hit Guard
  ["After Hit Guard takes the first hit, then guards as All Guard does - a gap in\na combo is guarded. It starts over 12 Ticks after the dummy can act (later\nwhile the attacker is still in an attack)."] =
    "最初の1発は食らい、その後は「全部ガード」と同じようにガードする。コンボに隙間があれば、そこでガードする。\nダミーが動けるようになって12 Tickたつと、最初からやり直す（相手がまだ攻撃中なら、もっと後）。",
  -- Guard: First Guard Only
  ["First Guard Only guards the first attack as All Guard does, then takes the\nrest. It starts over 12 Ticks after the dummy can act (later while the\nattacker is still in an attack)."] =
    "最初の攻撃だけ「全部ガード」と同じようにガードし、その後は食らう。\nダミーが動けるようになって12 Tickたつと、最初からやり直す（相手がまだ攻撃中なら、もっと後）。",
  -- Random Guard %: 0%
  ["How often the dummy blocks. 0% never blocks.\nRead by Stand Block, All Guard and Push Block (Guard row). While one of those\nis set and this is 0%, the dummy will not block at all: this row is orange\nwhen the cursor is on another row, and the bottom line says why."] =
    "ダミーがガードする確率。0%ではガードしない。\n「ガード」が「立ちガード」「全部ガード」「全部ガード＋AG」のときに使う。\nこのどれかを選んで0%のままだと、まったくガードしない。カーソルが別の行にある間、この行がオレンジになり、理由が一番下に出る。",
  -- Guard Action Type: None
  ["No Guard Action will be performed"] =
    "反撃しない。",
  -- Guard Action Type: Guard Cancel
  ["The dummy will input a guard cancel manually.\nYou can delay this with the delay option in order to get later GC's.\nRandom Guard Action % sets how often it is performed."] =
    "ダミーがガードキャンセルのコマンドを入力する。\n下の「GC入力の遅れ（Tick）」で遅らせられる。\n出す確率は、「反撃の確率」で決める。",
  -- Guard Action Type: Push Block
  ["The dummy will input a push block manually.\nThe game counts button presses inside a 14 Tick window from the block\n($1AB, set to 14 at ROM 0x023966) and rolls on each: presses 1-2 never,\n3rd 25%, 4th 50%, 5th 75%, 6th always (the table at ROM 0x028D50).\nYou can delay this with the delay option in order to get later PB's.\nRandom Guard Action % sets how often it is performed."] =
    "ダミーがAGを入力する。\nゲームは、ガードから14 Tickの受付（$1AB、ROM 0x023966で14になる）で押した回数を数え、1回ごとに抽選する。1〜2回目は出ず、3回目25%、4回目50%、5回目75%、6回目は必ず（ROM 0x028D50の表）。\n下の「ボタンまでの待ち」で遅らせられる。確率は「反撃の確率」。",
  -- Guard Action Type: Reversal - Char. Specific
  ["Specify a character specific special move\nto be performed after the dummy hurt, block, or wakeup."] =
    "ダミーがやられ・ガード・起き上がりの後に出す、キャラ別の必殺技を選ぶ。",
  -- Guard Action Type: Reversal - Recording
  ["A recording will be played after the opponent guards, is hurt,\nor wakes up.\nThe recording played can be set in the 'Recording' tab.\nThis can be specified or random."] =
    "ダミーがガード・やられ・起き上がりの後に、録画を再生する。\nどの録画かは、録画タブで決める。1つに決めても、ランダムでもよい。",
  -- Guard Action Type: Reversal - Specified
  ["Specify an input to be performed after the dummy hurt, block,\nor wakeup."] =
    "ダミーがやられ・ガード・起き上がりの後に出す入力を選ぶ。",
  -- Guard Action Type: Counter - Char. Specific
  ["USE AT YOUR OWN RISK (OFTEN CRASHES).\nA character specific special move, after the dummy blocks or is hit."] =
    "注意：ゲームがよく落ちる。承知の上で使うこと。\nダミーがガード・やられの後に、キャラ別の必殺技を出す。",
  -- Guard Action Type: Counter Attack - Specified
  ["Specify an action to be performed after the dummy blocks or is hit.\nSame timing machinery as Reversal, minus the wake-up."] =
    "ダミーがガード・やられの後に出す行動を選ぶ。\nタイミングのしくみはリバーサルと同じで、起き上がりだけ対象外。",
  -- Guard Action Type: Counter Attack - Recording
  ["A recording will be played after the dummy guards or is hurt on the ground.\nNot after an air hit, a knockdown or a throw. After Air Guard says what\nhappens after a guard in the air.\nThe recording played can be set in the 'Recording' tab.\nThis can be specified or random."] =
    "ダミーが地上でガードした後と、地上でやられた後に、録画を再生する。\n空中でのやられ、ダウン、投げられた後は再生しない。空中でガードした後は、「空中ガードの後」で決める。\nどの録画かは、録画タブで決める。1つに決めても、ランダムでもよい。",
  -- Guard Action Type: PB Recording
  ["After it guards, the dummy does the push block set in Push Block Type (none if\nthat is None), then a recording is played.\nAfter it is hurt or wakes up, the recording is played without a push block.\nThe recording played can be set in the 'Recording' tab.\nThis can be specified or random."] =
    "ダミーがガードすると、「AGの押し方」で選んだAGを行い、その後に録画を再生する。\n「AGの押し方」が「なし」なら、AGは行わない。\nやられ・起き上がりの後は、AGなしで録画を再生する。\nどの録画かは、録画タブで決める。1つに決めても、ランダムでもよい。",
  -- Guard Action Type: Reversal - Action Steps
  ["Runs the list of steps set in 'Reversal Action Steps', in order.\nEach step is one action and one answer to when it starts.\nThe first step's Wait replaces Button Wait, so that row is off."] =
    "「アクションステップ」に並べたステップを、順番に出す。\n1ステップに、行動が1つと、いつ始めるかが1つ。\n最初のステップの「待ち」が「ボタンまでの待ち」の代わりになるので、その行は使わない。",
  -- Guard Action Type: Reversal - Action Patterns
  ["Runs one of the patterns ticked in 'Reversal Action Patterns'.\nWith several ticked, one is picked at random each time.\nRandom Guard Action % decides whether it runs at all."] =
    "「アクションパターン」でチェックを付けたパターンを1つ出す。\n2つ以上なら、毎回ランダムに1つ選ぶ。\n出すかどうかは、「反撃の確率」で決める。",
  -- Random Guard Action %: 0%
  ["How often the dummy does what Guard Action Type is set to, rolled once per\nchance. 0% never does it: while a Guard Action Type is set, this row is\norange when the cursor is on another row, and the bottom line says why."] =
    "「反撃」で選んだことをする確率。機会ごとに1回抽選する。\n0%では反撃しない。種類を選んで0%のままだと、カーソルが別の行にある間、この行がオレンジになり、理由が一番下に出る。",
  -- Guards Before Action
  ["How many hits in a row the dummy guards before its guard action answers a\nguard. 1 answers every guard. A Reversal or Counter Attack needs a gap after\nthat hit: with none, the next hit can catch the dummy's input.\nStarts over when the dummy is hit, once it has acted, and 12 Ticks after it\ncan act (later while the attacker is still in an attack).\nAfter a hit and on wake-up the count holds nothing back."] =
    "反撃するまでに続けてガードするヒット数。1なら、ガードするたびに反撃する。\nリバーサルとカウンターは、隙間の直前のヒット数に合わせる。隙間が無いと、入力の途中に次の攻撃が当たることがある。\n数え直すのは、食らったとき、反撃した後、動けるようになって12Tick後（相手が攻撃中なら、その後）。\n食らった後と起き上がりの反撃は、数に関係なく出る。",
  -- After Air Guard
  ["Whether Guard Action Type also answers a guard in the air.\nNo Action: it does not.\nIn the Air: on the first Tick the dummy can act, before it lands. What the\ncharacter cannot do in the air does not come out.\nOn Landing: on the first Tick back on the ground.\nChar. Specific: once the dummy stands after the landing, on both."] =
    "ダミーが空中でガードした後にも、「反撃」で選んだことをするか。\n反撃しない：何もしない。\n空中で反撃：空中で動けるようになったら、すぐに出す。そのキャラが空中で出せないものは出ない。\n着地で反撃：着地したら、すぐに出す。\nどちらを選んでも、「必殺技」の種類は、着地して立ってから出す。",
  -- Random Start Wait
  ["Waits a random number of game Ticks, 0 up to this, before the dummy's own\naction starts - drawn again every time. 0 is off: as fast as before.\nReversal and Counter Attack of every kind, and each Loop Steps lap.\nDefence never waits: Guard, Push Block, Guard Cancel, throw tech.\nA reversal that waits goes in once the dummy can act, so it is never sooner\nthan its input takes. The same setting as Recording > Random Start Wait."] =
    "ダミーが行動を始める前に、0からこの値までのTickをランダムに待つ。毎回引き直す。0で無効（最速のまま）。\n対象：リバーサルとカウンターの全種類、「ステップをループ」の各周。ガード、AG、GC、投げ抜けは待たない。\n待った反撃は、動けるようになってから入力する。その入力にかかる時間より早くは出ない。\n録画タブの「開始前のランダム待ち」と同じ設定。",
  -- Input Motion: None
  ["The motion to be input on reversal or counters.\nPlaced by the tick hook so the last entry lands on the actionable Tick,\nwhichever motion is chosen - it is no longer late by the number of inputs."] =
    "反撃で入れるコマンド（レバーの動き）。\nどのコマンドでも、最後の入力がちょうど動けるTickに乗る。入力の数だけ遅れることはない。",
  -- Button: None
  ["In general the strength of move used.\nIf stick is set to none this can be used as a counterpoke."] =
    "反撃で押すボタン。技の強さが決まる。\n「コマンド」が「なし」なら、通常技の暴れに使える。",
  -- Button Lever: As Is
  ["The lever held at the moment the BUTTON goes in. The motion itself is untouched.\nAs Is keeps whatever the motion ended on - for a dash that is the dash attack.\nNeutral releases it, which is how a dash-neutral normal comes out.\nOn a dash cancel this replaces the reverse direction, so the cancel will not\nhappen. With Button None it replaces the motion's last direction instead;\nNeutral is ignored then, so the motion goes in as it is (Up still jumps)."] =
    "ボタンを押す瞬間のレバー。コマンドは変わらない。\n「そのまま」：コマンドの最後の方向のまま。ダッシュならダッシュ攻撃。\n「ニュートラル」：レバーを離す。ダッシュ中のニュートラル通常技用。\nダッシュキャンセルは出ない（逆方向と置き換わる）。\n「ボタン」がなしなら、コマンドの最後の方向と置き換える（ニュートラルは無視）。",
  -- Guard Cancel Button: None
  ["The button the dummy presses for the guard cancel.\nThree Punch and Three Kick are the two button-pair guard cancels."] =
    "ガードキャンセルでダミーが押すボタン。\n「PP（ES）」と「KK（ES）」は、ボタンを2つ同時に押す、ES版のガードキャンセル。",
  -- Push Block Type: None
  ["No push block will be performed"] =
    "AGを出さない。",
  -- Push Block Type: All Light
  ["A light Push block will be input.\n(lp, no input) x 6, one entry per Tick, so all six presses land\ninside the game's 14 Tick window."] =
    "弱のボタンでAGを入力する。\n（LP、無入力）を6回、1 Tickに1つずつ入れる。6回とも、ゲームの14 Tickの受付に収まる。",
  -- Push Block Type: All Medium
  ["A medium Push block will be input.\n(mp, no input) x 6, one entry per Tick, so all six presses land\ninside the game's 14 Tick window."] =
    "中のボタンでAGを入力する。\n（MP、無入力）を6回、1 Tickに1つずつ入れる。6回とも、ゲームの14 Tickの受付に収まる。",
  -- Push Block Type: All Heavy
  ["A heavy Push block will be input.\n(hp, no input) x 6, one entry per Tick, so all six presses land\ninside the game's 14 Tick window."] =
    "強のボタンでAGを入力する。\n（HP、無入力）を6回、1 Tickに1つずつ入れる。6回とも、ゲームの14 Tickの受付に収まる。",
  -- Push Block Type: Ascending
  ["An ascending push block will be input.\nSix presses, light up to heavy: LP, LK, MP, MK, HP, HK."] =
    "弱から強へ順に押して、AGを入力する。\nLP、LK、MP、MK、HP、HKの6回。",
  -- Push Block Type: Descending
  ["A descending push block will be input.\nSix presses, heavy down to light: HP, HK, MP, MK, LP, LK."] =
    "強から弱へ順に押して、AGを入力する。\nHP、HK、MP、MK、LP、LKの6回。",
  -- Button Wait
  ["How long after the MOTION the button is pressed, in game Ticks. The motion still\ncomes out at the earliest moment: Forward Dash + HP with 14 gives the fastest\ndash, then HP 14 Ticks later.\nAuto uses the character's own dash attack timing, and only means anything for a\ndash - anything else treats it as 0. Three displayed frames are four Ticks.\nMeasured after a GUARD; after a HIT it is not always enough (Morrigan, Jedah)."] =
    "コマンドの後、ボタンを押すまでのTick数。コマンドは最速で出る。例：前ダッシュ＋HPで14なら、最速のダッシュの14 Tick後にHP。\n「自動」：キャラごとのダッシュ攻撃のタイミング。ダッシュ以外では0と同じ。\n表示3フレームが4 Tick。\nガード後に測った値で、やられの後は足りないことがある（モリガン、ジェダ）。",
  -- Random Delay
  ["A random 0 to this many Ticks on top of the Button Wait above, drawn again\nfor every reversal or counter. 0 is off. The motion still goes in at once and\nonly the button moves, so a dash or jump attack lands at a different point.\nToo late and the game decides: a special's motion is kept 14-19 Ticks, then a\nnormal comes out; once a dash or jump is over there is no dash or jump attack."] =
    "上の「ボタンまでの待ち」に、0からこの値までのTickをランダムに足す。反撃ごとに引き直す。0で無効。\n遅れるのはボタンだけなので、ダッシュ攻撃やジャンプ攻撃の当たる所が変わる。\n遅すぎるとゲームしだい。必殺技のコマンドは14〜19 Tickで消えて通常技になり、ダッシュやジャンプが終わるとその攻撃は出ない。",
  -- Loop
  ["Runs the same reversal or counter again after it ends, until the guard\naction changes or a new one arms. The first still needs its usual chance.\nAn airborne action comes back on the landing, as Auto (Landing) does; one\non the ground comes back when the dummy can act again.\nButton Wait, Random Delay and Random Start Wait apply to every repeat."] =
    "反撃が終わるたびに、同じ反撃を出す。反撃の種類を変えるか、新しい反撃が始まるまで続く。最初の1回には、いつものきっかけが要る。\n空中で終わる行動は着地に合わせ（「自動（着地）」と同じ）、地上の行動は動けるようになってから出す。\n「ボタンまでの待ち」「ランダムな遅れ」「開始前のランダム待ち」は毎回かかる。",
  -- GC Input Delay (Ticks)
  ["Holds the guard cancel back by this many game Ticks,\nto simulate human input speed. Not a frame count."] =
    "ガードキャンセルの入力を、このTick数だけ遅らせて、人の入力の速さに近づける。\n表示フレームの数ではない。",
  -- Beast Cannon Turn 1: None
  ["Gallon's Beast Cannon after the guard cancel turns this way: the direction\n+ LP, put in only while the cannon is out. Forward is the way Gallon faces\nthen. One turn for the normal cannon (Punch), four for ES (Three Punch)."] =
    "ガードキャンセルで出したガロンのビーストキャノンを、この方向へ曲げる。キャノンが出ている間だけ、方向＋LPを入れる。\n前は、そのときガロンが向いている側。\n通常のキャノン（P）は1回、ES（PP）は4回。",
  -- Turn 1 Delay (Ticks)
  ["Ticks from the Tick the Beast Cannon came out to this turn."] =
    "ビーストキャノンが出たTickから、この方向転換までのTick数。",
  -- Turn 2 Delay (Ticks)
  ["Ticks from the Tick the turn before came out to this turn."] =
    "前の方向転換が出たTickから、この方向転換までのTick数。",
  -- P2 Reversal List
  ["These are 1f reversals triggered with code hacks. The inputs are not performed.\nPlease use caution! For instance throws cannot be done with lights.\nEX should be done with the ES value."] =
    "1フレーム目に出るリバーサル。内部の操作で出すので、コマンドは入力しない。\n注意：投げは弱では出せない。EXの技には、ESの強さを選ぶ。",
  -- Reversal Strength: Light
  ["The strength of the reversal.\nPlease use normal game values (e.g. EX for EX moves)"] =
    "反撃の技の強さ。\nゲームでの普通の強さに合わせて選ぶ（EXの技はES）。",
  -- Reversal Action Patterns
  ["Named Action Steps lists, saved so they can be picked again.\nTick the ones to use: one ticked runs that one, several ticked pick between them.\nNothing here changes when you edit Reversal Action Steps - they are separate."] =
    "名前を付けて保存した、アクションステップの一覧。\n使うものにチェックを付ける。1つならそれを、2つ以上ならその中から選んで出す。\n「アクションステップ」を編集しても、ここの中身は変わらない（別のもの）。",
  -- Reversal Action Steps
  ["A list of actions the dummy runs in order when it reverses.\nEach step is one action and one answer to when it starts.\nNothing is saved until you Save. Set Guard Action Type to\nReversal - Action Steps to make the dummy run it."] =
    "反撃のとき、ダミーが順番に出す行動の一覧。\n1ステップに、行動が1つと、いつ始めるかが1つ。\n「保存」を選ぶまで保存されない。ダミーに出させるには、「反撃」を「リバーサル・アクションステップ」にする。",
  -- Loop Steps
  ["Runs the list again when it ends, until the guard action changes or a\nnew reversal arms.\nLoop Wait below says how long after the last step the first one comes\nback round."] =
    "最後まで終わると、最初からもう一度出す。反撃の種類を変えるか、新しい反撃が始まるまで続く。\n最後のステップから最初のステップに戻るまでの待ちは、下の「ループの待ち」で決める。",
  -- Loop Wait
  ["How long after the last step the first one starts again, in game Ticks.\nAuto (After) starts it when the dummy can act - fine for a blocking drill,\nbut NOT the fastest: the input begins then, so a dash is three Ticks later.\nAuto (Landing) starts it so the first step arrives ON the touchdown, which\nis what a hop into an air normal needs to loop at full speed.\nA number lands the first step on that Tick, counted from the last one."] =
    "最後のステップから、最初のステップがまた始まるまでのTick数。\n「自動（動けたら）」：動けるようになって入力を始める。ガードの練習なら十分だが、最速ではない（ダッシュは3 Tick遅い）。\n「自動（着地）」：着地ちょうどに出る。跳んで空中通常技の攻めを、最速で繰り返せる。\n数字：最後のステップからそのTickで、最初のステップが出る。",
  -- Auto-Flip Inputs on Side Switch
  ["On: the dummy's recordings, Action Steps and Specified inputs swap left and\nright when the characters switch sides. Off: each playback, run or loop lap\nuses the orientation at its first input, with no automatic left/right swap.\nDirection changes in the recording or Steps still occur as defined.\nUse Off to test cross-up option selects. The dummy's guard is unaffected.\nThe same setting as Recording > Auto-Flip Inputs on Side Switch."] =
    "ON：左右が入れ替わると、ダミーの録画、アクションステップ、入力指定の反撃も、入力の左右を入れ替える。\nOFF：再生・実行・ループの各回の、最初の入力の向きのまま。録画やステップに入れた方向の変化は、そのまま出る。\nめくりのオプションセレクトを試すときはOFF。ダミーのガードには影響しない。\n録画タブの同じ行と共通の設定。",
  -- Pit of Blame: None
  ["Off."] =
    "使わない。",
  -- Pit of Blame: Normal
  ["While down, Anakaris swallows the opponent's follow-up hit.\nOne kick."] =
    "咎めの穴。アナカリスがダウンしている間に、相手の追い打ちを飲み込む。\nキック1つ。",
  -- Pit of Blame: ES
  ["The ES version. Two kicks.\nCosts meter, and is the one that catches more."] =
    "咎めの穴のES版。キック2つ。\nゲージを使う。こちらの方がよく捕まえる。",
  -- Pit of Blame: Random
  ["None, Normal or ES, picked at random once per knockdown - so whether it comes\nat all is part of the guess."] =
    "なし、通常、ESのどれかを、ダウン1回ごとにランダムに選ぶ。出すかどうかも読み合いになる。",

  -- Game
  -- Game Speed
  ["Change the game speed.\n0 = normal, 1-3 = turbo 1-3."] =
    "ゲームの速度。\n0は通常、1〜3はターボ1〜3。",
  -- BGM On
  ["Background music on or off.\nIt only takes proper effect after a trip through character select - switch it\nhere and the music comes back quiet. Return to Character Select below does\nthat, and so does Lua Hotkey 4."] =
    "BGMのあり・なし。\nキャラ選択を通ってから、正しく反映される。ここで切り替えただけだと、戻したBGMの音が小さい。下の「キャラ選択へ戻る」かLua Hotkey 4で通れる。",
  -- Mute Idle Sounds
  ["Stops the sounds a character makes over and over while standing idle - Gallon's\ngrowl, Jedah's dripping. Attacks, guards, hits and BGM are left alone, and the\nidle animation still plays. Both players. A sound already playing finishes.\nOnly the idle sounds found so far are covered - see the manual."] =
    "立っている間に繰り返す音を止める（ガロンのうなり声、ジェダの水滴の音など）。P1とP2の両方。\n攻撃、ガード、やられの音とBGM、待機の動きはそのまま。鳴り始めた音は最後まで鳴る。\n止まるのは、これまでに見つけた音だけ（マニュアルを参照）。",
  -- P1 Min PB Presses: Normal
  ["How many presses YOU must make before a push block is allowed. P1 only - it\ndoes not make the dummy work harder.\nNormal leaves the game alone: it counts presses in a 14 Tick window and rolls\nper press - never on 1-2, then 25/50/75%, and the 6th always pushes.\n4/5/6 rewrite the count the game reads to zero whenever you pressed fewer than\nthat (ROM 0x02760E), so it rolls as if you had not pressed at all."] =
    "自分のAGに必要な、押す回数の下限。P1だけで、ダミーには影響しない。\n「ゲームのまま」：14 Tickの受付で押した回数を数え、1回ごとに抽選する（1〜2回目は出ず、次から25/50/75%、6回目は必ず）。\n4/5/6：足りない間、ゲームが読む回数を0に書き換える（ROM 0x02760E）。押していないのと同じ抽選になる。",
  -- Return to Character Select
  ["Ends the match and goes back to the character select screen, the same as\nLua Hotkey 4. LP or Right does it.\nRecordings stop, the saved state can no longer be restored, and the trainer\nreadouts are cleared - none of them describe the next match."] =
    "試合を終えて、キャラ選択へ戻る（Lua Hotkey 4と同じ）。LPか右で実行。\n録画と再生は止まり、保存した状態には戻せなくなり、練習タブの表示も消える。どれも次の試合のものではないため。",

  -- Display
  -- Language
  ["The language of the menu: its rows, their values and this help. What the trainers show during play stays in English.\n日本語にするには、右を押してJapaneseを選ぶ。"] =
    "メニューの言語。行の名前、値、説明文が変わる。\n練習中に画面へ出る表示は、英語のまま。\n左を押すと英語に戻る。（Press Left for English.）",
  -- HUD (Life / Meter)
  ["Red and white life for both players at the top of the screen, the meter, and\nthe character specific readouts - curse, Dark Force timer, and the count left\non P2 in Aulbath's Water Jail (Bubble).\nTech hit has its own row under this one.\nThe trainers and the input bar are not part of this; they have their own rows."] =
    "画面上の両者の体力（赤と白）、ゲージ、キャラ固有の表示。固有の表示は、呪い、ダークフォースの残り時間、P2がオルバスのウォータージェイル（泡）に入っているときの残り。\nAGの残りと回数は、すぐ下の行で決める。\n練習タブの表示と入力の帯は別で、それぞれの行がある。",
  -- Show Tech Hit Mash
  ["Timer and Mash under the characters while the tech hit window is open - the\nraw $1AB and $170, straight from the game.\nShow PB Counter on the Trainer tab reads the same two bytes and draws them as a\nhistory, so this is the same information twice.\nPart of the HUD row above - it comes off with that as well."] =
    "AGの受付中、キャラの下にTimer（残り）とMash（回数）を出す。ゲームの値（$1ABと$170）そのまま。\n練習タブの「AGの入力回数」は、同じ2つの値を履歴で見せる。中身は同じ。\n上の「体力・ゲージ（HUD）」の一部なので、それをOFFにすると一緒に消える。",
  -- Show Character Specific
  ["Two readouts that exist for one character each, from before this menu had rows\nfor them: Anakaris's swallowed projectile, and Aulbath's Direct Scissors with\nits command lighting up green as 2,2 + PP goes in.\nNothing on screen says what either one is, which is why they ship off.\nPart of the HUD row above - it comes off with that as well."] =
    "1キャラ専用の表示が2つ。アナカリスが飲み込んだ飛び道具と、オルバスのダイレクトシザーズ（2,2＋PPの入力に合わせて緑になる）。\n何の表示か画面には書かれないので、初期設定はOFF。\n上の「体力・ゲージ（HUD）」の一部なので、それをOFFにすると一緒に消える。",
  -- Movelist
  ["Shows a character specific move list"] =
    "キャラの技表を出す。",
  -- Display Hitboxes
  ["Display hitboxes for P1 and P2"] =
    "P1とP2の当たり判定を出す。",
  -- Display Pushbox X Center
  ["Display the x center of the pushbox"] =
    "押し合い判定の、横の中心を出す。",
  -- Pushbox Distance: Off
  ["Gives a numerical / visual representation of the distances between characters"] =
    "2人の距離を、数字と図で出す。",
  -- Show Damage Calc (on P2)
  ["This shows a damage calculation.\nDamage calculations are recalculated on hit"] =
    "P2が受けたダメージの計算を出す。\n当たるたびに計算し直す。",
  -- Recording GUI
  ["Top left: what records or plays (Slot n or Quick: Recording / Playing /\nPaused). Under it, for about two seconds, what a state save or restore and\nQuick Recording just did (State saved, State not saved: playback, ...)."] =
    "左上に、録画や再生の状態を出す（Slot nかQuick、Recording / Playing / Paused）。\nその下に、状態の保存・復元とクイック録画の結果を約2秒出す（State saved、State not saved: playbackなど）。",
  -- Show Scrolling Input
  ["The input bar along the bottom of the screen: YOUR inputs, newest at the right.\nShow P2 Inputs is the same thing for the dummy, down the right edge.\nThe four rows under this one all draw into this bar and come off with it."] =
    "画面の下に、自分の入力の帯を出す。右が新しい。\nダミーの入力は、「P2の入力」が右端に出す。\nすぐ下の4つの行は、どれもこの帯に描くので、一緒に消える。",
  -- Scrolling Input History
  ["How far back into the Scrolling Input bar above to look. 0 is the newest input.\nRaising it slides the bar along so inputs that have gone off the left come\nback into view. It does not pause anything - new inputs still arrive."] =
    "上の入力の帯を、どこまでさかのぼって見るか。0が最新。\n増やすと帯がずれて、左へ消えた入力が戻ってくる。止める機能ではないので、新しい入力は入り続ける。",
  -- Show Button Releases
  ["Draws a hollow marker on the frame a button is let go, in its own one-frame\ncolumn. Off leaves presses and holds only, and a release just ends the column\nthe button was held in - the way the input bar read before the marker existed.\nHide Negative Edge Inputs below does not touch these columns."] =
    "ボタンを離したフレームに、中が空の印を出す（1フレーム分の列）。\nOFF：押した印と押しっぱなしだけ。離すと、押していた列が終わるだけになる。\n下の「余分な列を隠す」は、この列を隠さない。",
  -- Hide Negative Edge Inputs
  ["Hides the columns that carry nothing new: same direction as the one before and\nno button newly pressed - the clutter a release leaves behind.\nNot the release marker itself. Show Button Releases above owns that, and this\nrow leaves those columns alone."] =
    "新しい内容のない列を隠す。方向が前と同じで、新しく押したボタンもない列のこと。ボタンを離した後に残る、余分な列が消える。\n離した印は隠さない。それは上の「ボタンを離した印」で決める。",
  -- Show GC Trainer
  ["This option shows the GC window in the input viewer.\nThe Green GC shows when the window begins,\nand Red when it is performed or ends.\nG / GP n on the tick before it: the block landed there\n(GP n: tick n of the persistence, the tick back is let go being 1)."] =
    "入力の帯に、GCの受付を出す。\n緑のGCは受付の始まり、赤はGCが出たか、受付が終わったところ。\nその1つ前のTickのGとGP nは、攻撃をガードしたところ。GP nは持続のn Tick目で、後ろを離したTickが1。",
  -- Show P2 Inputs
  ["The dummy's inputs, as icons down the right edge of the screen.\nShow Scrolling Input above is the same thing for YOUR side, along the bottom.\nThis used to come off only with the whole HUD."] =
    "ダミーの入力を、画面の右端にアイコンで出す。\n自分の入力は、上の「入力履歴」が画面の下に出す。\n以前は、HUD全体と一緒でないと消せなかった。",
  -- Frame Meter
  ["Both players, one tile per game Tick, along the bottom: green startup, red\nactive, blue recovery, yellow hurt, orange projectile. White bottom: invuln.\nStartup / Total / Recovery / Advantage of the last action: P1 above, P2 below.\nA black dot each side of a border: those two Ticks shared one frame (turbo).\nMagenta top: reversal-only tick. Gray top: frozen in hitstop, not counted.\nOnce it stops, hold down-back or down-forward to scroll it."] =
    "画面の下に、1 Tick 1マスで並べる。緑：発生、赤：持続、青：戻り、黄：やられ、橙：飛び道具、下半分が白：無敵。\n最後の行動のStartup / Total / Recovery / Advantageは、上がP1、下がP2。\n境目の両側の黒い点：同じ表示フレームの2 Tick（ターボ）。\n上端のマゼンタ：リバーサルのみ。灰色：ヒットストップで数えない。\n停止後は下後ろ・下前で動かす。",
  -- Show Throw Invulnerability
  ["Marks the Ticks a character cannot be thrown ($143): red and white stripes on\nthe lower half of the tile, over its own colour. Display only - the numbers\ndo not change, and the meter keeps recording while it lasts either way.\nA fully invulnerable Tick shows solid white instead; neither while hit or down."] =
    "投げられないTick（$143）を、マスの下半分の赤と白の縞で出す。元の色は残る。\n表示だけで、数値は変わらない。投げ無敵の間も、メーターは記録を続ける。\n打撃も当たらないTickは、縞ではなく白になる。やられ中とダウン中は、どちらも出さない。",
  -- Include Jumps / Dashes
  ["Puts jumps and dashes on the Frame Meter, as light blue tiles. Off: attacks and\nreactions only. Walking is not shown either way."] =
    "フレームメーターに、ジャンプとダッシュを水色のマスで出す。\nOFF：攻撃とやられ・ガードだけ。\n歩きは、どちらでも出ない。",
  -- Show P1 Inputs
  ["Draws YOUR inputs over the P1 row of the Frame Meter, one icon per change.\nHitstop Ticks and the AG window are shown with them: inputs are taken during\nhitstop, and this is for seeing when they went in. A gray top marks a Tick a\ncharacter spent frozen - it is not counted, so the numbers stay the same."] =
    "フレームメーターのP1の行の上に、自分の入力を、変わるたびに1つずつ出す。\nヒットストップ中のTickとAGの受付も出す。その間も入力は受け付けるので、いつ入れたかを見るため。\n上端が灰色のマスは、キャラが止まっていたTick。数えないので、数値は変わらない。",
  -- Show Blocking Direction
  ["Over a player's head, the lever they held when a guard landed - added when it\ndiffers from the last, stacked, each up for about two seconds. Either player.\nAuto Guard holds no lever and shows none."] =
    "ガードしたときに入れていたレバーの方向を、頭の上に出す。前と違う方向なら積み重なり、それぞれ約2秒で消える。P1とP2の両方。\nオートガードはレバーを入れないので、出ない。",
  -- Show Mash Meter
  ["The remaining mash count over the character who is grabbed (Mash Escape)\nor in a hit that mashing shortens (Mash Recovery). A fixed-width cyan bar\nand the count the game is using - not seconds left. Works with Auto Mash Off.\nMoved here from Analysis; the old setting is kept."] =
    "レバガチャの残りの数を、つかまれた側（Mash Escape）と、レバガチャで短くなるやられの側（Mash Recovery）の頭の上に出す。\n長さが決まった水色のバーと、ゲームが使っている数。残り秒数ではない。\n「自動レバガチャ」がOFFでも使える。\n解析タブから移した。前の設定は残っている。",
  -- Reset This Tab
  ["Puts every row on this tab back to the value it ships with. It asks first -\nRight, LP and MP all open the same OK / Cancel box, which lands on Cancel.\nIn the box: Up/Down choose, Right or LP confirms, Left cancels.\nOnly this tab. The others and Language are left alone.\nRows hidden behind another setting are reset too - they are still holding a\nvalue, and it comes back into view when that setting is turned on."] =
    "このタブの全部の行を、初期設定に戻す。ほかのタブと「言語（Language）」は変わらない。\n右、LP、MPのどれでも、先に「OK」「やめる」の確認が出る。最初は「やめる」。上下で選び、右かLPで決定、左でやめる。\n隠れている行も戻す。値は残っていて、親の設定を入れるとまた出てくるため。",

  -- Trainer
  -- Tick Data
  ["Startup, active, recovery, advantage, total, hitstun, hitfreeze - in Ticks.\nThe first three come from the ATTACK HITBOX, so they do not move with distance.\nStartup and active share the tick the box appears: 4 + 3 + 7 - 1 = 13 Total.\nTotal includes gaps between hits, minus the attacker's hitfreeze; * = not frozen.\nACTION TIMELINE (third row, green): one action on a clock, each entry stamped\nwith its Tick. LP..HK and Action Steps names. 1t PreJump > 4t Air > 10t MP."] =
    "Startup（発生）、Active（持続）、Recovery（硬直）、Advantage、Total、Hitstun、HitfreezeをTickで出す。\n最初の3つは攻撃判定から測り、間合いで変わらない。発生と持続は1 Tick重なる：4+3+7-1=13。\nTotalは多段の隙間を含み、攻撃側の停止は除く。*は攻撃側が止まらなかった。\n3行目の緑は、1つの流れを始まりからのTickで並べる。1t PreJump > 4t Air > 10t MP。",
  -- Tick Data Side
  ["WHICH PLAYER the rows above measure. P1 is you.\nP2 measures the DUMMY: its move gets Startup / Active / Recovery, the Action\nTimeline follows what the DUMMY did, and YOUR side supplies the hit or guard\nit ran into. This is how to see what a recorded Action Steps pattern really\ncame out as.\nOne side at a time. Both readouts say P2 while it is on."] =
    "上の行で、どちらを測るか。P1は自分。\nP2：ダミーの技をStartup / Active / Recoveryで出し、「行動の流れ」もダミーを追う。ヒットやガードは自分の側から取る。作ったアクションステップが、実際にどう出たかが分かる。\n測るのは片方ずつ。P2の間は、どちらの表示にもP2と出る。",
  -- Show Meaty Timing
  ["After a wake-up, guard, hit or air recovery: how many Ticks after the\nopponent's reversal Tick your attack touched them, and on which Tick of its\nactive frames (2:3t = 3rd Tick of the 2nd run; - : projectile or throw).\nWake-up only: Landed Rev+2t = your jump landed 2 Ticks after their reversal\nTick, hitstop left out. P2 Hit First: their attack landed first.\nFirst hit or guard from +0 to +30t. Q-Bee: Actionable +Nt. Not a verdict."] =
    "起き上がり、ガード、やられ、空中復帰の後、相手のリバーサルTickの何Tick後に当たったかと、持続の何Tick目かを出す（2:3tは2回目の持続の3 Tick目、-は飛び道具か投げ）。\n起き上がりだけ：Landed Rev+2tは2 Tick後に着地（ヒットストップは除く）。P2 Hit Firstは相手が先に当てた。\n+0〜+30tの最初の接触だけ。Q-BeeはActionable +Nt。成否の判定ではない。",
  -- Show Action Timeline
  ["The green row under Tick Data: one action on a clock, each entry stamped with\nits Tick, as in 1t PreJump > 4t Air > 10t MP. Off hides that row only - the\nTick Data rows above stay, and Timeline Cut below is hidden with it."] =
    "「Tickデータ」の下の緑の行。1つの流れを、始まりからのTickで並べる。例：1t PreJump > 4t Air > 10t MP\nOFFで消えるのはこの行だけで、上の「Tickデータ」は残る。下の「区切る空き（Tick）」は一緒に隠れる。",
  -- Timeline Cut (Free Ticks)
  ["How many Ticks the character stands free, doing nothing, before the Action\nTimeline (green row) is cut. A shorter pause joins what comes next onto the\nsame row; at this length the next action starts a new row. 10 by default.\n0 cuts it on the first free Tick. Walking does not count as standing.\nThe Free entry is the first free Tick either way."] =
    "何もせずに立っている時間が何Tick続いたら、「行動の流れ」（緑の行）を区切るか。\n短い間なら、次の行動も同じ行に続く。この長さになると、次から新しい行になる。初期設定は10。\n0なら、動ける最初のTickで区切る。歩きは立っている時間に数えない。\nFreeは、どの値でも動ける最初のTick。",
  -- Show Step Wait Ticks
  ["Shows what each Action Step actually waited, in game Ticks.\nThe Wait row names a mode - Auto (After), Auto (Chain) - without saying how\nlong it came to. This measures it: Step.2 Wait:13 is step two connecting 13 Ticks\nafter step one. Act is the Ticks that step spends entering its own inputs.\nLoop Wait is the gap a loop restart waited, which is not step one own wait.\nMeasured only - what the row is set to is on the row."] =
    "アクションステップの各ステップが、実際に待ったTickを出す。\n「待ち」の行は自動（動けたら）や自動（チェーン）と名前だけなので、長さを測る。Step.2 Wait:13は、1の13 Tick後に2がつながった。Actは、その入力にかかったTick。\nLoop Waitはループで戻る間の待ちで、ステップ1の待ちとは別。\n測るだけ。設定した値はその行にある。",
  -- Show PB Counter
  ["Push block presses the game counted ($170), plus any after it grants - a lucky\nthree would read three however hard you mash. Green once granted; the count\ncarries a blocked string. Right: the TICK timeline of the last window (Guard\nopens it, | closes it, digit = buttons that tick; 2+ red is simultaneous).\nMultiPush counts those. LateMash: buttons pressed AFTER the 14 ticks - they\nLEAK A NORMAL when guard stun ends. Cap 14t. The dummy shows as P2."] =
    "ゲームが数えたAGの押し（$170）に、成立後の押しも足した数（足さないと、3回で成立したら何回押しても3）。緑は成立。連続ガード中は続けて数える。\n右：最後の受付のTickの帯。Guardから|まで。数字は押したボタン数で、2以上（赤）は同時押し＝MultiPush。\nLateMash：14 Tickの後の押し（14tまで）。硬直後に通常技が漏れる。P2はダミー。",
  -- Show PB Stats
  ["Push block, over every touch on the ground you pressed a button in: Total.\nPass: it pushed. Fail: it did not, or you were hit. Unpressed touches: ignored.\nAvg: the PB Count line's own values, over the touches you pressed in and guarded.\nMulti / Late: its MultiPush and LateMash. A blocked string is one touch.\nA guard cancel that came out is left out. Counts stop at 99999.\nOff and on starts at 0."] =
    "地上で攻撃に触れ、ボタンを押した回を数える（Total）。押さなかった回は数えない。\nPass：AGが出た。Fail：出なかったか、食らった。\nAvg：押してガードした回の、PB Countの行の平均。\nMulti / Late：その行のMultiPushとLateMash。\n連続ガードは1回と数え、GCが出た回は除く。99999で止まる。\nOFFにして戻すと、0から数える。",
  -- Show GC Command Trainer
  ["Every direction the GAME TOOK on the way to a guard cancel, with the tick it\ntook it, the button that finished it, and how it ended.\nDrawn once a guard happens - the motion is followed before that, so a command\nstarted early still shows. Numbers count from the input above, or from the\nguard or expiry once one of those cut the count. GC Expired is the 14 tick\nwindow running out. Cmd Expired is the motion not staying together."] =
    "ガードキャンセルまでにゲームが受け付けた方向、そのTick、最後のボタン、結果を出す。\nガードすると出る。その前から追うので、早く入れ始めたコマンドも出る。\n数字は、上の入力からのTick。間にガードや失効があれば、そこから数える。\nGC Expired：14 Tickの受付が終わった。Cmd Expired：コマンドが途切れた。",
  -- Show GC Stats
  ["Guard cancels, one per blocked string in which the game took a direction of your\nGC motion (begun before the block counts too). Pass: a GC came out. Fail: none.\n1P / 2P: the side your character was on - on the left, facing right, is 1P.\nAverages of ticks to the GC, over Passes only. Smaller is a faster GC.\nGC t: from the window opening. Input t: from the final motion's first direction.\nOff and on starts at 0. Counts stop at 99999."] =
    "GCコマンドの方向が受け付けられた連続ガードを、1本1回で数える（ガード前からも含む）。\nPass：GCが出た。Fail：出ない。\n1P / 2P：自分がいた側。左で右向きが1P。\n平均TickはPassの回だけ。小さいほど早い。GC tは受付の始まりから、Input tは成立したコマンドの最初の方向から。\nOFFにして戻すと0から。99999で止まる。",
  -- Chain Trainer: Off
  ["What the game's chain check did with your presses after each hit of a normal.\nOne mark per tick from 1t, the first tick a new press counts:\n- hit stop (the press is held and judged when it ends).\n= judged on the tick.\n. outside it.\nP/K: your presses.\n|: the cancel came out.\nCHAIN 6t: taken from the 6t press.\nLATE/EARLY: outside it.\nMULTI: 2+ buttons pending.\nNO CHAIN: not from the move.\nLINK 2t/4t: linked from your 2nd free tick, up to 4t would.\nGAP/EARLY: did not."] =
    "通常技が当たるたびに、次の押しの結果を出す。1マス1 Tick、1tは押しを数える最初のTick。\n- ヒットストップ（後で判定）\n= そのTickで判定　. 受付の外\nP/K 押し　| キャンセル成立\nCHAIN 6t：6tの押しで成立\nLATE/EARLY：受付の外\nMULTI：2つ以上のボタン\nNO CHAIN：その技からは不可\nLINK 2t/4t：動ける2t目で目押し。4tまで可\nGAP/EARLY：つながらず",
  -- Show Air Guard Gaps
  ["After each hit of an air chain you BLOCKED. Gap: the ticks you could act before\nthe next hit (|) or your landing (L). 1t is your first tick. A press before it:\nIn Blockstun 14t at 9,13t and P/K after | (row above): thrown away. * your hit.\nPress>Hit: LP 1t>5t (5t) = LP pressed on tick 1, hit on tick 5. (nt) is startup\nas Tick Data counts it. LATE 4t: 4t past the last winning press. NO GAP: (nt)>Gap.\nDash > 12t J.LK(5t): theirs, Auto (10) in Action Steps. PreJump > Guard: yours."] =
    "空中ガードした1発ごとに出す。\nGap：次の攻撃|か着地Lまで動けるTick（最初が1t）。前の押しは無効（In Blockstun 14t at 9,13t、上の行の|の後のP/K）。*は自分の攻撃。\nLP 1t>5t (5t)：1tに押し5tに当たる。(nt)は発生。LATE 4t：間に合う押しより4t遅い。NO GAP：発生がGapより長い。\nDash > 12t J.LK(5t)：相手。ステップの自動（10）。PreJump > Guard：自分。",
  -- Seq. Command Trainer: Off
  ["What the game's own command recognizer took, step by step, for one command\nP1 can do: the ticks between the inputs it accepted and how the attempt ended.\nLeft / right: Off and P1's character's commands. Picking one turns it on.\nGC Command Trainer is hidden only while this trainer is displayed."] =
    "P1の順押しの技1つについて、ゲームが受け付けた入力を順に出す。入力の間のTickと、最後の結果が分かる。\n左右で、OFFとP1のキャラの技を選ぶ。選ぶと始まる。\n表示している間だけ、「GCコマンドの確認」は隠れる。",
  -- Reversal Trainer: Off
  ["How many Ticks early or late you pressed, after a wake-up, a guard, a hit, an air recovery or a throw escape.\n-2t: 2 Ticks early.\n0t: the first Tick the move can come out on.\n+3t: 3 Ticks late.\nSP: a special, ES or EX. Its 0t is the reversal Tick, magenta on Frame Meter.\nLP to HK, DF, Dash: 0t is the Tick after that.\nBar: one mark a Tick, | is 0t, P/K your presses, the judged one in colour.\nLP to HK though you did a motion: the command was not completed.\n?: no move came out."] =
    "起き上がり、ガード、やられ、空中復帰、投げ抜けの後の押しを見る。-2tは2 Tick早い、+3tは3 Tick遅い。\n0t：技が出る最初のTick。SP（必殺技、ES、EX）はリバーサルTick（フレームメーターのマゼンタ）、LP〜HK、DF、Dashはその次。\n帯：1つ1 Tickで|が0t。P/Kは押し、色つきが判定した押し。\nコマンドを入れてもLP〜HKなら、未完成。?は技が出なかった。",
  -- Show Frame Trap Trainer
  ["Shows the gap between p2 recovering from hit or block stun\nand the next one, in game Ticks."] =
    "P2のやられ・ガード硬直が解けてから、次の硬直までの隙間を、Tickで出す。",
  -- Show IAD Trainer
  ["This option shows the HEIGHT of your last few air dashes.\nGreen is best! Red is Worst!"] =
    "最近の空中ダッシュの、高さを出す。\n緑が一番よく、赤が一番悪い。",
  -- Show Dashes Interval
  ["Shows how many DISPLAYED frames between dashes - not game Ticks.\nGreen is best! Red is Worst!"] =
    "ダッシュとダッシュの間を、表示フレームで出す（Tickではない）。\n緑が一番よく、赤が一番悪い。",
  -- Show Dash Time
  ["Shows how many DISPLAYED frames you dashed for - not game Ticks.\nIf Sas then Smileys describe short hop success.\nGreen is best! Red is Worst!"] =
    "ダッシュしていた長さを、表示フレームで出す（Tickではない）。\nサスカッチでは、ショートホップの成否を顔の印で出す。\n緑が一番よく、赤が一番悪い。",
  -- Show Dash Attack Cancel Trainer
  ["Shows the DISPLAYED frames between starting a dash\nand the start of an attack - not game Ticks.\nThis is printed under Dash ATK in the gui."] =
    "ダッシュを始めてから攻撃が始まるまでを、表示フレームで出す（Tickではない）。\n画面のDash ATKの下に出る。",
  -- Show Attack Dash Gap Trainer
  ["Shows the DISPLAYED frames between an attack recovering\nand the start of a dash - not game Ticks.\nThis is printed under Gap BTW ATK Dash in the gui."] =
    "攻撃の硬直が終わってからダッシュを始めるまでを、表示フレームで出す（Tickではない）。\n画面のGap BTW ATK Dashの下に出る。",
  -- Show Unblockable
  ["Shows \"Unblockable\" over the side just hit when the game did not let it guard: no guard pose allowed in time, the pose dropped with back still held, or an attack no guard stops (Water Jail).\nAny character and move, by the game's own guard rules.\nNothing for a hit that could have been guarded, a throw, the rest of a combo, or a ground attack that hits it in the air.\nStays until that side is next hit, guards or is thrown."] =
    "ゲームがガードさせなかった攻撃が当たると、その側の上にUnblockableと出す。\n対象：構えが間に合わない、後ろを入れたまま構えが解けた、ガードできない攻撃（ウォータージェイル）。全キャラ・全技を、ゲームの決まりで見る。\nガードできた攻撃、投げ、コンボの続き、空中の相手に当てた地上技では出ない。\n次に当たるか、ガードするか、投げられるまで残る。",
  -- Show Short Hop Counter (Sas)
  ["Shows how many short hops you\nhave done in a row on Sasquatch"] =
    "サスカッチで、ショートホップを続けて何回出せたかを出す。",
  -- Show Bishamon UBK Trainer
  ["While you play Bishamon: over P2, Both, Standing (blue) or Crouching\n(yellow) when the push box distance is unblockable for Karame Dama or\nBricks against that opponent, else No UBK. On the ground, a line in the\nsame colours shows where the tip of your shadow has to be."] =
    "自分がビシャモンのとき、絡め魂か閻魔石がガード不能になる間合いなら、P2の上にBoth（両方）、Standing（青、立ち）、Crouching（黄、しゃがみ）と出す。ならない間合いはNo UBK。\n地面の同じ色の線は、影の先を合わせる位置。",

  -- Analysis
  -- Show Invuln Timer
  ["The invulnerability timer ($147), over each character's head: a green bar and\nthe number, labelled Inv. Counts down while the character cannot be hit.\nA raw value read straight from the game, not a measurement."] =
    "無敵の残り（$147）を、頭の上に緑のバーと数字で出す。表示はInv。攻撃が当たらない間、減っていく。\nゲームの値そのままで、測った値ではない。",
  -- Show Throw Invuln Timer
  ["The throw invulnerability timer ($143), over each character's head, labelled\nThrow Inv. Counts down while a throw cannot connect.\nA raw value read straight from the game, not a measurement."] =
    "投げ無敵の残り（$143）を、頭の上に出す。表示はThrow Inv。投げが決まらない間、減っていく。\nゲームの値そのままで、測った値ではない。",
  -- Show Curse Timer
  ["The curse timer ($156), over each character's head, labelled Curse.\nCounts down while the character is cursed.\nA raw value read straight from the game, not a measurement."] =
    "呪いの残り（$156）を、頭の上に出す。表示はCurse。呪われている間、減っていく。\nゲームの値そのままで、測った値ではない。",
  -- Show PB Timer
  ["The push block window ($1AB), over each character's head, labelled PB.\nA blocked hit sets it to 14 (ROM 0x023966) and it counts down from there;\npresses are only counted while it is above zero.\nA raw value read straight from the game, not a measurement."] =
    "AGの受付の残り（$1AB）を、頭の上に出す。表示はPB。\n攻撃をガードすると14になり（ROM 0x023966）、減っていく。0より大きい間だけ、押しが数えられる。\nゲームの値そのままで、測った値ではない。",
  -- Show PB PushBack Timer
  ["The push block pushback timer ($1B0), over each character's head, labelled\nPB PushBack.\nA raw value read straight from the game. Show Hit Strength + PB PushBack\nprints the same two numbers at the top left instead of over the heads."] =
    "AGで押し返す残り（$1B0）を、頭の上に出す。表示はPB PushBack。\nゲームの値そのまま。「攻撃の強さとAGの残り」は、同じ2つの数字を左上に出す。",
  -- Show Pursuit Indicator
  ["Opponent OK at the top left, from the game's pursuit (OTG) state.\nINCOMPLETE. Two of its three lines have never been drawn - the option that\nguards them exists nowhere - and the labels on the other two disagree about\nwhich side they describe.\nSee ISSUE-PURSUIT-INDICATOR-001.md in analysis before trusting it."] =
    "ゲームの追い打ちの状態から、左上にOpponent OKを出す。\n未完成。3行のうち2行は、出たことがない（条件の設定がどこにもない）。ほかの表示も、どちらの側のことかが食い違っている。\n使う前に、analysisにあるISSUE-PURSUIT-INDICATOR-001.mdを読むこと。",
  -- Show Jump In Trainer
  ["Displays the gap between p2 being hit or guarding and your character landing,\nin DISPLAYED frames - not game Ticks. A landing that touched nothing is left\nout. For a jump on a wake-up, Meaty Timing's Landed (Trainer, under Tick\nData) gives the landing in Ticks."] =
    "P2がやられ・ガードになってから、自分が着地するまでを、表示フレームで出す（Tickではない）。何にも当たらなかった着地は除く。\n起き上がりへのジャンプなら、練習タブの「重ねのタイミング」が、着地（Landed）をTickで出す。",
  -- Show Hit Strength + PB PushBack
  ["Four lines at the top left: the strength of the attack each character was last\nhit by ($59), and each one's push block pushback timer ($1B0).\nAdded while chasing a delayed-pushback bug. Raw values, no measurement."] =
    "左上に4行出す。両者が最後に受けた攻撃の強さ（$59）と、AGで押し返す残り（$1B0）。\n押し返しが遅れる不具合を追うために足した。ゲームの値そのままで、測った値ではない。",
  -- Show Projectile Allocation
  ["The projectile allocation value ($FFF9BE) in hex, near the top of the screen.\nThe game's own budget for what can be on screen at once.\nA readout, not a limiter - nothing here changes the value."] =
    "飛び道具の割り当ての値（$FFF9BE）を、画面の上の方に16進数で出す。\n画面に同時に出せるものの、ゲーム側の予算。\n表示だけで、値は変えない。",
  -- Random Guard Action % Check
  ["The dummy's Random Guard Action %, counted: does it act as often as set?\nopp = chances the dummy had, roll+ = how many the roll allowed,\narm = guard actions started, seq = later sequence steps sent.\nGreen when roll+/opp matches the setting. seq above opp means\nleftover steps from an earlier chance are still coming out."] =
    "ダミーが「反撃の確率」の設定どおりに動くかを数える。\nopp：機会の数。roll+：抽選で通った数。arm：始めた反撃の数。seq：その後に送ったステップの数。\nroll+/oppが設定に合えば緑。seqがoppより多いのは、前の機会の残りのステップがまだ出ているとき。",
  -- Knockdown Logger
  ["Writes a JSON trace of every recovery to scripts/reversal_logs.\nFor investigating timing. Leave it off unless you are measuring something -\nit writes a file per recovery.\nAir guards go to airg_s01..s30.json, one file per air-blocked chain.\nIdle sound requests (Game > Mute Idle Sounds) go to idle_sound.json.\nInvulnerability bytes and Q-Bee's wake-up, tick by tick: invuln_log.jsonl."] =
    "復帰のたびに、ログをscripts/reversal_logsへ書く（JSON）。タイミングの調査用。復帰ごとにファイルが増えるので、測るとき以外はOFFにする。\n空中ガードはairg_s01〜s30.json（1チェーンに1つ）。\n待機音の要求（ゲームタブの「待機中の音を消す」）はidle_sound.json。\n無敵の値とQ-Beeの起き上がりは、1 Tickごとにinvuln_log.jsonl。",
}

-- The Seq. Command Trainer has a text for each command: its name, whose it is, the
-- inputs, then the rules, the same for all of them.
local COMMANDS = {
  ["Darkness Illusion"] = "ダークネスイリュージョン（モリガン）",
  ["Finishing Shower"] = "フィニッシングシャワー（モリガン）",
  ["Cryptic Needle"] = "クリプティックニードル（モリガン）",
  ["Luminous Illusion"] = "ルミナスイリュージョン（リリス）",
  ["Midnight Pleasure"] = "ミッドナイトプレジャー（デミトリ）",
  ["Moment Slice"] = "モーメントスライス（ガロン）",
  ["Pharaoh Magic"] = "ファラオマジック（アナカリス）",
  ["Pharaoh Salvation"] = "ファラオサルベーション（アナカリス）",
  ["Pharaoh Decoration"] = "ファラオデコレーション（アナカリス）",
  ["Tenraiha"] = "天雷破（レイレイ）",
}
local WAYS = { forward = "前", back = "後ろ", up = "上", down = "下" }
local COMMAND_RULES_EN =
  "A press counts only when it is the step waited for and nothing else starts\nthat tick: LK+F is not forward. A held input does not count - press it anew.\nThe next step must come within 13 to 18 ticks of the last, rolled at random:\n13 or less always gets through, 14 or more only on the roll - shown orange.\nRed x: where it expired. Beside a step: what was pressed instead (F forward)."
local COMMAND_RULES_JA =
  "受け付けるのは、待っている入力を単独で押し始めたときだけ。LK+Fは前にならず、押しっぱなしも無効。\n次の入力まで13〜18 Tickの乱数。13以下は必ず通り、14以上は乱数しだい（オレンジ）。\n赤いx：切れた所。横の文字：代わりに押したもの（F＝前）。"

-- The Japanese for a help text, nil when there is none.
function M.of(_text)
  local _ja = M.texts[_text]
  if _ja ~= nil then return _ja end
  local _first, _rest = _text:match("^([^\n]*)\n(.*)$")
  if _first == nil then return nil end
  if _rest == COMMAND_RULES_EN then
    local _name, _inputs = _first:match("^(.-), .-: (.-)%.$")
    if COMMANDS[_name] == nil then return nil end
    return COMMANDS[_name] .. "：" .. _inputs:gsub("%l+", WAYS) .. "。\n" .. COMMAND_RULES_JA
  end
  -- Reversal Action Patterns counts its patterns in front of its text.
  local _on, _saved = _first:match("^(%d+)/(%d+): %d+ ticked of %d+ saved%.$")
  if _on ~= nil and M.texts[_rest] ~= nil then
    return _on .. "/" .. _saved .. "：保存" .. _saved .. "個のうち、" .. _on .. "個にチェック。\n" .. M.texts[_rest]
  end
  return nil
end

return M
