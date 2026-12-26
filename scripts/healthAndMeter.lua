
local p2_last_hit_frame = 0
local p1_last_hit_frame = 0
local p2_last_hurt = false
local last_red = 0
local last_white = 0
local last_meter = 0
-- THE LIFE DOES NOT COME BACK IN THE MIDDLE OF A COMBO (user, 2026-12-25).
--
-- The seconds run from the end of the last hit, and a new one did not stop
-- them: hit as it got up, the dummy was full again a second after the wake-up,
-- in the middle of the combo (10 of 19 restores in the logs of 2026-12-24), and
-- the damage readout lost what had been dealt before that. Due while the
-- character is in a hit, a block, a knockdown or a throw, the refill is owed,
-- and comes on the frame that ends.
--
-- Not a second after it: with the next attack inside that second it would never
-- come, and nothing else keeps the dummy's life from running out.
local p1_refill_owed, p2_refill_owed = false, false
-- $05: 0x02 in a hit, a block or a knockdown, 0x06 held in a throw.
local function held_up(addr)
    local state = memory.readbyte(addr + 0x005)
    return state == 0x02 or state == 0x06
end
-- What a saved state's refill was waiting on, by the name the emulator hands
-- both callbacks: the frames the last hits ended, P1's and P2's, whether each
-- was in one on the frame before, and whether each is owed a refill.
local noted = {}
local healthAndMeter = {
    -- A STATE LOAD TAKES THE FRAME COUNT AND THE CHARACTERS BACK, not what is
    -- kept here. Restored while the dummy was being hit, it read as out of it
    -- just now: the life was filled a second later, in the middle of the next
    -- combo, and the damage readout came out short by that much. And a wait
    -- begun after the state was saved went off at its count in the new pass.
    -- So the wait goes with the state. A state from another session has none:
    -- nothing is filled until the next hit ends.
    ["registerSave"] = function(slot)
        if slot == nil then return end
        noted[slot] = { p1_last_hit_frame, p2_last_hit_frame, p1_last_hurt, p2_last_hurt,
            p1_refill_owed, p2_refill_owed }
    end,
    ["registerLoad"] = function(slot)
        local n = (slot ~= nil and noted[slot]) or {}
        p1_last_hit_frame, p2_last_hit_frame = n[1], n[2]
        p1_last_hurt, p2_last_hurt = n[3] == true, n[4] == true
        p1_refill_owed, p2_refill_owed = n[5] == true, n[6] == true
    end,
    ["registerBefore"] = function()
        -- THE GAME STANDS UNDER THE MENU (gameFreeze.lua; v11.7.28.1, review of
        -- 7643e09: "メニュー中に体力が回復し、保存する場面が変わる"). The refill
        -- fires on emulator frames, so it went off under a menu the game was
        -- not running under, and Save State saved whatever the wait had come
        -- to. Frozen, the refill does not fire, and the hit frames move on
        -- with the clock so the wait keeps what was left of it.
        local frozen = globals.game_frozen == true
        if frozen then
            if p1_last_hit_frame ~= nil then p1_last_hit_frame = p1_last_hit_frame + 1 end
            if p2_last_hit_frame ~= nil then p2_last_hit_frame = p2_last_hit_frame + 1 end
        end
        -- Meter
        function hurt(addr) 
            return memory.readbyte(addr + 0x005) == 0x02 
        end
        local p2_max_life = globals.options.p2_max_life
        local p2_is_hurt = hurt(0xFF8800)
        local p1_is_hurt = hurt(0xFF8400)
        local meter = memory.readword(0xFF8800 + 0x10A)

        local p1_refill_timer = globals.options.p1_refill_timer
        local p2_refill_timer = globals.options.p2_refill_timer

        local p1_seconds_before_refill = 60 * p1_refill_timer
        local p2_seconds_before_refill = 60 * p2_refill_timer

        local p1_red_health = memory.readword(0xFF8400 + 0x52)
        local p1_white_health = memory.readword(0xFF8400 + 0x50)

        local p2_red_health = memory.readword(0xFF8800 + 0x52)
        local p2_white_health = memory.readword(0xFF8800 + 0x50)

        local p2_red_health_delta = p2_max_life - last_red
        local p2_white_health_delta = p2_max_life- last_white

        globals.dmg_calc.p2_red_life = p2_red_health_delta
        globals.dmg_calc.p2_white_life = p2_white_health_delta

        if p2_red_health_delta ~= p2_max_life and 
            p2_white_health_delta ~= p2_max_life and
            globals.dmg_calc.red_life ~= 0 and
            globals.dmg_calc.white_life ~= 0 and 
            globals.options.show_damage_calc == true
        then
            gui.text( 23, 87, "Red Dmg  : "..globals.dmg_calc.p2_red_life)
            gui.text( 23, 95, "White Dmg: "..globals.dmg_calc.p2_white_life)
            gui.text( 23, 103, "Total Dmg: "..globals.dmg_calc.p2_red_life + globals.dmg_calc.p2_white_life)
        end
        
        if p2_is_hurt == true then
            p2_last_hurt = true
        elseif p2_last_hurt == true and p2_is_hurt == false then
            p2_last_hit_frame = emu.framecount()
            p2_last_hurt = false
            last_white = p2_white_health 
            last_red = p2_red_health
        end
        if p1_is_hurt == true then
            p1_last_hurt = true
        elseif p1_last_hurt == true and p1_is_hurt == false then
            p1_last_hit_frame = emu.framecount()
            p1_last_hurt = false
        end

        if not frozen and p2_last_hit_frame ~= nil
            and (p2_last_hit_frame + p2_seconds_before_refill) == emu.framecount()
        then
            p2_refill_owed = true
        end
        if not frozen and p2_refill_owed and not held_up(0xFF8800) then
            p2_refill_owed = false
            memory.writeword(0xFF8800 + 0x50, globals.options.p2_max_life)
            memory.writeword(0xFF8800 + 0x52, globals.options.p2_max_life)
        end

        if not frozen and p1_last_hit_frame ~= nil
            and (p1_last_hit_frame + p1_seconds_before_refill) == emu.framecount()
        then
            p1_refill_owed = true
        end
        if not frozen and p1_refill_owed and not held_up(0xFF8400) then
            p1_refill_owed = false
            memory.writeword(0xFF8400 + 0x50, globals.options.p1_max_life)
            memory.writeword(0xFF8400 + 0x52, globals.options.p1_max_life)
        end


        -- Dark Force
        --
        -- TWO ROWS, TWO IFS. This was an if/elseif, so P2's switch did nothing
        -- at all while P1's was on - and both shipped ON, which is the state a
        -- fresh install started in. They are independent settings and one
        -- cannot stand in for the other (2026-09-14).
        if globals.options.p1_infinite_df then
            memory.writeword(0xFF8400 + 0x176, 0x60)
        end
        if globals.options.p2_infinite_df then
            memory.writeword(0xFF8800 + 0x176, 0x60)
        end
    end
}
return healthAndMeter
