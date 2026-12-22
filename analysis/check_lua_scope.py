# -*- coding: utf-8 -*-
"""Find names that are read as globals but that nothing ever sets.

Lua turns an undeclared name into a global read, so a helper placed above the
table it needs, or a name that is a local of another file, compiles cleanly and
is nil at runtime:

    guardCancel.lua:694: attempt to index global 'SEQ_LEN' (a nil value)

`luac -p` cannot catch this - the reference is legal syntax. Every time it cost
a test session, or worse, nothing: `if x and x.y then` around a nil x is a
feature that never runs and never says so.

    python analysis/check_lua_scope.py                  # all scripts
    python analysis/check_lua_scope.py guardCancel.lua  # report on one

run_all_tests.py runs it too.

HOW. The compiler already knows which names are globals: luac's listing has a
GETGLOBAL for every read and a SETGLOBAL for every write. A name read somewhere
and written nowhere, that is neither Lua's nor the emulator's, is reported.
This replaced a search of the source text for a use above its `local` line
(2026-12-22), which could not tell two functions' locals apart - 90-odd reports,
nearly all false - and which looked in a folder the project had moved out of.

WHAT IT DOES NOT SEE: a global set in one file and read in another before that
file has run, a field missing from a table, and a name set only on _G by a
string. Quiet means "no such name", not "correct".
"""
import glob
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRIPTS = os.path.join(ROOT, "scripts")

# Lua 5.1's own, FBNeo's, the bit operators FBNeo adds, and gd, which
# require "gd" sets.
PROVIDED = set("""
_G assert collectgarbage dofile error getfenv getmetatable ipairs load loadfile
loadstring module next pairs pcall print rawequal rawget rawset require select
setfenv setmetatable tonumber tostring type unpack xpcall
coroutine debug io math os package string table
emu gd gui input joypad memory savestate bit AND OR XOR SHIFT NOT
""".split())

# Other emulators' tables: these scripts ask which emulator they are in.
OTHER_EMULATORS = set("FCEU fba gens mame pcejin pcsx psxjin snes9x vba".split())

# Reads that are nil and are known to be, by file. Each one is a line that does
# nothing today. Take a name out when its line is fixed; do not add one to
# quiet a new report without knowing why it is nil.
KNOWN = {
    # Came with the fork: unset switches, dead branches.
    "guardCancel.lua": {"_debug", "frame_number", "block_stun_timer"},
    "hud.lua": {"default_x_offset"},
    "inputHistory.lua": {"gather_graph_data"},
    "menu.lua": {"_player_id", "frame_number"},
    "vsav_training_master_script.lua": {
        "display_hud", "display_movelist", "display_recording_gui", "finalize",
        "mo_enable_frame_data", "recinputstream"},
    "vsavscriptv2.lua": {"rescale_icons"},
    # As they came from their authors.
    "MemoryReferenceInfo.lua": {"i"},
    "framemeter.lua": {"i", "rawState", "s"},
}

LINE = re.compile(r"\[(\d+)\]\s+(GET|SET)GLOBAL\s.*;\s(\w+)\s*$")


def listing(luac, path):
    """[(line, 'GET' or 'SET', name)] of one file, or None if it will not
    compile."""
    r = subprocess.run([luac, "-l", "-p", path], capture_output=True)
    if r.returncode != 0:
        return None
    out = []
    for text in r.stdout.decode("latin-1").splitlines():
        m = LINE.search(text)
        if m:
            out.append((int(m.group(1)), m.group(2), m.group(3)))
    return out


def check(only=None):
    """(number of files read, [problem text])."""
    luac = shutil.which("luac5.1") or shutil.which("luac")
    if luac is None:
        return 0, ["luac5.1 が PATH に無い"]
    reads, written, problems = {}, set(), []
    paths = sorted(glob.glob(os.path.join(SCRIPTS, "*.lua")))
    for path in paths:
        name = os.path.basename(path)
        got = listing(luac, path)
        if got is None:
            problems.append("%s: コンパイルできない" % name)
            continue
        for line, kind, word in got:
            if kind == "SET":
                written.add(word)
            else:
                reads.setdefault((name, word), set()).add(line)
    skip = PROVIDED | OTHER_EMULATORS | written
    for (name, word), lines in sorted(reads.items()):
        if only and name not in only:
            continue
        if word in skip or word in KNOWN.get(name, ()):
            continue
        problems.append("%s:%s: '%s' はどこでも代入されていない (いつも nil)"
                        % (name, ",".join(map(str, sorted(lines))), word))
    # An entry that no longer matches anything would hide the next one.
    for name, words in sorted(KNOWN.items()):
        for word in sorted(words):
            if (name, word) not in reads or word in written:
                problems.append("KNOWN の %s '%s' はもう当たらない - 外すこと"
                                % (name, word))
    # NOTHING READ IS A FAILURE. The old version looked in a folder that was
    # not there and said all was well.
    if not paths:
        problems.append("%s に .lua が 1 本も無い" % SCRIPTS)
    return len(paths), problems


def main():
    only = {os.path.basename(a) for a in sys.argv[1:]}
    count, problems = check(only)
    missing = [n for n in only if not os.path.isfile(os.path.join(SCRIPTS, n))]
    problems += ["%s が scripts/ に無い" % n for n in missing]
    for p in problems:
        print("  NG " + p)
    print("未定義の名前: %d 本を検査 / NG %d" % (count, len(problems)))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
