local default_training_settings = {
	infinite_time = true,
  gc_button = 1,
  gc_freq = 1,
  gc_delay = -1,   -- -1 = Auto (per-character dash attack timing)
  stage_position = 1,   -- 1 = Off; 2..7 place the two on the stage
  counter_attack_lever = 1,   -- 1 = As Is; 2 = Neutral; 3..10 = the eight directions
  gc_input_delay = 0,
  -- Gallon's Beast Cannon turns after a Guard Cancel (guardCancel.lua
  -- GA.bc_turn_tick): 1 = None, 2..9 the eight directions; delays in Ticks.
  bc_turn1 = 1, bc_turn2 = 1, bc_turn3 = 1, bc_turn4 = 1,
  bc_turn1_delay = 10, bc_turn2_delay = 10, bc_turn3_delay = 10, bc_turn4_delay = 10,
  roll_direction = 1,
  guard_action = 1,
  pb_type = 1,
  dummy_neutral = 1,
  display_pushbox_axis = false,
  guard = 1,
  counter_attack = 1,
  counter_attack_random_upback = 1,
  enable_slot_3 = false,
  display_movelist = false,
  -- The Playback Slot: 1..5 is Slot 1..5 (v11.7.28, settings_version 6; before,
  -- 1 was Last Recording and the slots 2..6 - utilities.lua migrates).
  recording_slot = 1,
  random_playback = false,
  enable_slot_1 = false,
  p1_refill_timer = 1,
  p2_refill_timer = 1,
  show_hitboxes = false,
  enable_slot_2 = false,
  push_block_type=1,
  p1_max_life= 288,
  p2_max_life= 288,
  enable_slot_4=false,
  enable_slot_5=false,
  mo_enable_frame_data=false,
  -- 1 = P1, 2 = P2. A 1-based index into the list on the menu row, and P1 is
  -- how the readout has always behaved.
  mo_frame_data_side = 1,
  -- Free Ticks that end an Action Timeline row. actionRoute's GAP_TICKS, which
  -- is what the row read before it could be set (user, 2026-10-04).
  mo_route_gap = 10,
  -- The Action Timeline row under Tick Data. Shown, as it always was
  -- (user, 2026-10-05). Same key as tirsod's fork.
  display_action_timeline = true,
  -- Show Meaty Timing (user, 2026-10-07): on, for a new install and for a
  -- settings file written before it existed. A saved off stays off.
  display_meaty_timing = true,
  display_recording_gui= false,
  display_hitbox_default = true,
  display_hud=true,
  -- OFF. Two hand-written readouts for one character each, with nothing
  -- on screen to say what they are (user, 2026-09-23).
  display_char_specific = false,
  -- OFF. A readout for working on guard cancels, not something to have up
  -- all the time.
  display_gc_command_trace = false,
  -- OFF. Show PB Counter reads the same two bytes and gives them a
  -- history; this is the raw pair drawn by the characters' feet.
  display_tech_hit = false,
  input_event_type = 0,
  inp_history_scroll = 0,
  graph_data_index = 0,
  counter_attack_button = 1,
  -- Bumped when a stored value changes meaning; utilities.lua migrates on
  -- load. 1 = pre-11.4 numbering of counter_attack_stick.
  settings_version = 6,
  counter_attack_stick = 1,
  delay_after = false,
  p1_reversal_list = 1,
  p1_reversal_strength = 1,
  p2_reversal_list = 1,
  p2_reversal_strength = 1,
  p1_infinite_df = false,
  p2_infinite_df = false,
  use_character_specific_slots = true,
  enable_custom_palette = true,
  p1_char_palette = 0,
  p2_char_palette = 0,
  -- Index into menu.lua p2_throw_tech_chance. 5 = 100%, which is what the
  -- old boolean true did.
  p2_throw_tech = 5,
  -- Auto Mash (grabMashing.lua): 1 Off, 2 Normal, 3 Fast, 4 Fastest. A
  -- settings file without it reads Off.
  grab_mashing = 1,
  p2_block_chance = 1,
  looped_playback = false,
  -- Quick Recording (quickRecording.lua): Coin begins and ends a take of its
  -- own. Both on by default (handoff, 2026-10-15).
  quick_recording = true,
  quick_auto_trim = true,
  -- Coin Saves To (quickRecording.lua): 1 Own Slot, 2 Playback Slot (the take
  -- is written over it too). Play After Restore (trainingState.lua). Both off
  -- by default (user, 2026-10-21).
  coin_saves_to = 1,
  play_after_restore = false,
  -- Recording P1 Guard (autoguard.lua): 1 Off, 2 Auto Guard (user,
  -- 2026-10-22). Off by default.
  p1_guard_while_recording = 1,
  -- Show Blocking Direction (Display; timers.lua). Off by default (user,
  -- 2026-10-24). Guard 8 / 9 are After Hit Guard / First Guard Only (autoguard.lua).
  show_blocking_direction = false,
  pb_type_rec = 1,   -- 1 is None; 0 was out of range for the list
  anak_projectile = 1,
  lei_lei_stun_item = 0,
  -- THESE SHIP false, NOT 0.
  --
  -- Every one of them is read as `if globals.options.X then`, and IN LUA ZERO IS
  -- TRUE. Shipping 0 turned the whole Analysis tab on for anyone who unzipped a
  -- build without carrying a settings file over - which is the fresh install,
  -- and exactly the case nobody tests. Reported 2026-09-19 as "why do these
  -- lines appear after deleting scripts and setting up again".
  --
  -- The menu rows already declare false; only this table said 0.
  show_move_strength = false,
  show_pb_pushback_timer = false,
  show_pb_timer = false,
  show_throw_invuln_timer = false,
  show_mash_timer = false,
  show_pursuit_indicator = false,
  show_invuln_timer = false,
  -- Frame Meter (end of the Display tab), from tirsod/VSAV_FrameMeter. Off.
  -- Of its rows, Include Jumps / Dashes (fm_movement_data, since 2026-10-06) and
  -- Show Throw Invulnerability (fm_no_throw, since 2026-10-07) are on for a new
  -- install (user). A saved setting is kept either way.
  display_frame_meter = false,
  fm_no_throw = true,
  fm_movement_data = true,
  -- Show P1 Inputs also brings in the hitstop Ticks and the AG window. It
  -- replaced Include Hitstop (fm_hitstop, 2026-10-07): a saved value of that is
  -- read by nothing now.
  fm_input_p1 = false,
  display_airdash_trainer = 0,
  show_x_distance = 1,
  display_dash_interval_trainer = false,
  display_dash_length_trainer = false,
  display_short_hop_counter = false,
  display_dash_attack_cancel_trainer = false,
  display_attack_dash_gap_trainer = false,
  display_frame_trap_trainer = false,
  show_projectile_count_limiter = false,
  display_bishamon_ubk_trainer = false,
  -- Show Unblockable, on the Trainer tab (unblockable.lua).
  display_unblockable = false,
  -- Use Savestate Upon Recording: gone in v11.7.28 (trainingState.lua). Kept so
  -- an old settings file reads cleanly; nothing reads it.
  use_recording_savestate = false,
  -- Per-trigger action sequences, keyed "guard"/"counter"/"reversal". Written
  -- by the action sequence editor, which stores motions and buttons as the
  -- strings make_input_sequence takes rather than as list indices.
  action_sequences = {},
  -- Whether an Action Steps list starts again when it ends. How long the
  -- gap is belongs to the Wait below.
  action_steps_loop = false,
  -- Game ticks from the last step to the next pass's first one. -1 is Auto,
  -- the same promise a step's own Wait makes.
  action_steps_loop_wait = -1,
  -- Whether Reversal / Counter Attack - Specified runs again after it finishes
  -- (one switch for both). The next one always waits as Auto (Landing) does;
  -- the two Action Steps keys above are that list's and are not read for it.
  specified_loop = false,
  -- Pit of Blame. 1 = None, 2 = Normal, 3 = ES, 4 = Random (one of the three
  -- per knockdown) - list_menu_item indices, not values. The row only appears
  -- while the dummy is Anakaris.
  pit_of_blame = 1,
  -- Guards Before Action, 1-20. The guard action answers a guard once the dummy
  -- has guarded this many hits in a row; 1 is every guard (guardCancel.lua,
  -- gc_guards).
  guards_before_action = 1,
  -- After Air Guard: what the guard action does after a guard in the air.
  -- 1 = nothing, 2 = in the air, 3 = on the landing (guardCancel.lua, GA.air_chance).
  after_air_guard = 1,
  -- Random Start Wait, game Ticks, 0-60. Each of the dummy's own actions and
  -- each recording playback waits a fresh draw of 0..this before it starts.
  -- 0 is off. Shown on both the Dummy and the Recording tab (randomStartWait.lua).
  random_start_wait = 0,
  -- Random Delay under Button Wait (Reversal / Counter Specified only), game
  -- Ticks, 0-60. Every reversal or counter adds a fresh 0..this to the wait
  -- between the motion and the button. 0 is off (randomStartWait.lua).
  button_random_delay = 0,
  loop_interval_before_frames = 0,
  loop_interval_after_frames = 0,
  restore_recorded_position = false,
  -- AUTO-FLIP INPUTS ON SIDE SWITCH (inputOrientation.lua). On, as in every
  -- version before it: the dummy's automated inputs follow a side switch. A
  -- settings file without the key reads on.
  auto_flip_inputs = true,
  display_pb_stats = false,
  -- OFF, like the GC Command Trace it sits with. Counting runs either way.
  display_gc_stats = false,
  -- Command Trainer, on the Trainer tab: 1 is Off, then the commands in
  -- commandLog.lua's PROFILES order.
  command_trainer = 1,
  -- Chain Trainer, on the Trainer tab: 1 Off, 2 P1, 3 P2 - the side measured,
  -- whichever one is being controlled (chainTrainer.lua).
  chain_trainer = 1,
  -- Reversal Trainer, on the Trainer tab: 1 Off, 2 P1, 3 P2 - the side whose
  -- reversals are timed (reversalTrainer.lua).
  reversal_trainer = 1,
  display_jump_in_trainer = false,
  game_speed = 3,
  bgm_on = false,
  -- Off: the idle sounds play as the game has them (user, 2026-10-06).
  mute_idle_sounds = false,
  -- Display/Etc defaults set from the maintainer's own working setup, so a
  -- fresh install comes up the way the tool is actually used. These three had
  -- no entry here at all and fell back to nil, which reads as off.
  display_pb_counter = true,
  -- Diagnostic readout for Guard Action Frequency. Off by default: it is
  -- there to settle a question, not to sit on screen.
  display_gc_freq_counter = false,
  show_scrolling_input = true,
  -- The dummy's input icons at the right edge. On, because that is what
  -- the tool has always drawn - the row is new, the behaviour is not.
  display_p2_inputs = true,
  show_curse_timer = false,
  lilith_gps = 0,
  min_pb_inputs = 1,
  -- ON since the release marker got its own switch. All this can remove now
  -- is a column carrying nothing new - a direction change, a new press, a
  -- release and anything holding a GC or PB event are all kept - and with
  -- columns per tick there are more of those leftovers to clear.
  skip_nedge_displays = true,
  -- ON, so the input bar looks the way it already did. A settings file written
  -- before this key existed keeps this value: load_training_data() lays the
  -- saved JSON OVER these defaults rather than replacing them.
  show_button_releases = true,
  -- Both of these were read but never declared here, so a fresh install had
  -- them as nil - off, but nowhere written down. Stated at the value the
  -- tool has always shipped with.
  show_damage_calc = false,
  show_gc_trainer = true,
  -- The menu and its help: 1 English, 2 Japanese (Display > Language).
  help_language = 1,
  -- Measured Action Step waits, on the Trainer tab. Off: it is a readout
  -- for building a list, not something to train under.
  display_step_wait_ticks = false,
  -- Air Guard Gaps, on the Trainer tab. Off like the other trainers.
  display_air_guard_gap = false,
  -- OFF for a release. It writes a JSON trace per recovery into
  -- scripts/reversal_logs, which is what the timing work was built on and
  -- is pure cost for anyone just training. Toggle it in the Analysis tab.
  knockdown_logger_enable = false,
  -- The folder of the last ACCEPTED Export/Import dialog, remembered across
  -- sessions. One for the whole tool, not per character. Empty means no
  -- memory yet and the dialog opens where it always did; a folder that has
  -- since been deleted falls back the same way, inside the dialog itself.
  -- Written by the Action Pattern Library's file transfer, never shipped.
  pattern_dir = "",
}

local configModule = {
  ["default_training_settings"] = default_training_settings,
  ["registerBefore"] = function()
    local config_matrix = training_settings
    return config_matrix
  end
}

return configModule
