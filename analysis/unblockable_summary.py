"""
Is "Show Unblockable" right about the hits in its log?

Reads scripts/unblockable.lua's log (reversal_logs/unblockable_log.jsonl, or an
archive's copy): every hit it judged, guarded ones too, with the Ticks before
it. The word is worked out from the game's guard rules as read from the ROM;
this holds it against what the game did (2026-12-24). A side that holds back
all the time tells (Dummy > Guard = None, Pose = Back, or Down Back against a
low):

  - the guard test passes: the guard pose is taken on that Tick; it does not:
    it is not
  - a hit with the word is not guarded. It says something only of a side that
    held back as it hit: those are counted apart, and it takes ENOUGH of them
  - a hit without it, at the height that side stood for, is guarded, unless a
    move of that side's own ended on that very Tick, before the pose was taken
  - the guard pose outlasts the test by no more Ticks than the readout allows
  - an attack that goes through a guard at the right height ("held") always does

First a line for each attack that hit: how often it was guarded, how often it
had the word and why (unblockable.lua, at the top), and how often it had not.

Usage:  python analysis/unblockable_summary.py [unblockable_log.jsonl] [--detail]
"""
import collections
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SCRIPTS = os.path.join(HERE, "..", "scripts")
LOG = os.path.join(SCRIPTS, "reversal_logs", "unblockable_log.jsonl")
CHARS = {
    0x00: "Bulleta", 0x01: "Demitri", 0x02: "Gallon", 0x03: "Victor",
    0x04: "Zabel", 0x05: "Morrigan", 0x06: "Anakaris", 0x07: "Felicia",
    0x08: "Bishamon", 0x09: "Aulbath", 0x0A: "Sasquatch", 0x0B: "Zabel",
    0x0C: "Q-Bee", 0x0D: "Lei-Lei", 0x0E: "Lilith", 0x0F: "Jedah",
    0x12: "Dark Gallon", 0x18: "Oboro",
}
MOVES_OF = {"Dark Gallon": "Gallon", "Oboro": "Bishamon"}
SPECIAL = {0x0E: "", 0x10: " ES", 0x12: " EX"}      # $06
MARK = 0x02020400
READY = (0x00, 0x04, 0x0C)      # $06: standing or crouching, walking, the guard pose
POSE_TICKS = 9                  # unblockable.lua
ENOUGH = 5
SHOWN = 20                      # lines of what is against the rule


class Tick:
    def __init__(self, a):
        self.t, self.test, self.why, self.cel = a[0], a[1], a[2], a[3]
        self.c17, self.attacking, self.foe_air, self.objects = a[4], a[6], a[7], a[8]
        self.state = int(a[9], 16)
        self.asks = a[11] != 0 or int(a[10], 16) & 1 == 1
        self.air = a[15] != 0


def s05(state):
    return (state >> 16) & 0xFF


def posed(state):
    return s05(state) == 0 and (state >> 8) & 0xFF == 0x0C


def taken(state):
    """The guard pose as taken, not running on after the test ($07 02 / 06)."""
    return posed(state) and state & 0xFF in (0x00, 0x04, 0x08)


def ready(state):
    return state == MARK or (s05(state) == 0 and (state >> 8) & 0xFF in READY)


def move_names():
    """{character: {$106: name}}, the names the menu shows (scripts/charMoves.lua)."""
    with open(os.path.join(SCRIPTS, "charMoves.lua"), encoding="utf-8") as fh:
        text = fh.read()
    shown = dict(re.findall(r'\["([^"]+)"\]\s*=\s*\{[^\n]*?display_name="([^"]+)"', text))
    return {name: {int(v, 16): shown.get(n, n)
                   for v, n in re.findall(r'^\s*\{value = 0x(\w+), name = "([^"]+)"', body, re.M)}
            for name, body in re.findall(r"^function get_moves_(\w+)\(\)(.*?)^end", text, re.S | re.M)}


def attack_name(r, names):
    b = [int(x, 16) for x in r["attack"].split()]      # $06, $100-$106
    char = CHARS.get(int(r["foe"], 16), r["foe"])
    if b[0] in SPECIAL:
        moves = names.get(MOVES_OF.get(char, char).replace("-", ""), {})
        text = moves.get(b[7], "$106 %02X" % b[7]) + SPECIAL[b[0]]
    elif b[6] != 0 and r["by"] != "object":
        where = "J." if Tick(r["ticks"][-1]).foe_air else "2" if b[1] == 2 else "5"
        text = where + {0: "L", 2: "M", 4: "H"}.get(b[3], "%02X" % b[3]) + ("K" if b[2] else "P")
    else:
        text = "-"
    return char, text, r["by"] if r["by"] != "object" else "object %s" % r["id"]


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    detail = "--detail" in sys.argv
    path = args[0] if args else LOG
    rows, old = [], 0
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if line:
                r = json.loads(line)
                if "seq" in r and "why" in r:
                    rows.append(r)
                elif "seq" in r:
                    old += 1
    if old:
        print("%d hits logged by v11.7.40 are left out: record them again" % old)

    names = move_names()
    table = collections.defaultdict(collections.Counter)
    count = {k: [0, 0] for k in ("pass", "fail", "word", "guard")}
    odd, nothing, unheld, longest, held = [], 0, 0, 0, 0

    def tally(key, good, r, what):
        count[key][1] += 1
        count[key][0] += 1 if good else 0
        if not good:
            odd.append("  seq %d (%s %s, %s): %s" % ((r["seq"],) + attack_name(r, names) + (what,)))

    for r in rows:
        ticks = [Tick(a) for a in r["ticks"]]
        state, last = int(r["state"], 16), len(ticks) - 1
        if not r["stun"]:
            nothing += 1
            continue
        key = attack_name(r, names) + (r["type"], r["height"])
        table[key]["guarded" if r["guarded"] else r["why"] if r["shown"] else "-"] += 1
        # The Ticks since that side could act: the first one's update began in
        # the stun. A gap in the log (it was off for a while) ends the count.
        first = last
        while first > 0 and s05(ticks[first - 1].state) == 0 and ticks[first - 1].t == ticks[first].t - 1:
            first -= 1
        if detail:
            print("seq %-4d %s, %s by %s  type %s %s  x %s  tests %s  ago %d  %s%s" % (
                (r["seq"],) + attack_name(r, names) + (r["type"], r["height"], r["x"],
                "".join("?01"[k.test + 1] for k in ticks[first:]), r["ago"],
                "guarded" if r["guarded"] else "hit", "  UNBLOCKABLE (%s)" % r["why"] if r["shown"] else "")))

        # Tick by Tick: the state the update left. On the last one the hit has
        # written over it, so it is the one kept from just before.
        run = None
        for j in range(max(first, 1), last + 1):
            k, before = ticks[j], ticks[j - 1]
            after = state if j == last else k.state
            if k.test == 1:
                run = 0
            elif run is not None and posed(after):
                run += 1
                longest = max(longest, run)
            else:
                run = None
            # The guard in the air has no pose to look for, and a move of its own
            # may start on that Tick.
            if s05(state) != 0 or k.air or before.t != k.t - 1 or not k.asks or k.test < 0 \
                    or not ready(before.state) or not ready(after):
                continue
            what = "Tick %d, %s, cel %s +17 %s, $105 %d, objects [%s]: state %08X" % (
                k.t, k.why, k.cel, k.c17, k.attacking, k.objects, after)
            if k.test == 1:
                tally("pass", taken(after), r, "the test passed and no guard pose. " + what)
            else:
                tally("fail", not taken(after), r, "the test did not pass, and the pose was taken. " + what)

        if r["shown"] and r["why"] == "held":
            continue                # the table's
        if r["why"] not in ("", "held"):
            tally("word", not r["guarded"], r, "Unblockable by the rule (%s), and it was guarded" % r["why"])
            held += 1 if r["back"] or r["auto"] else 0
            continue
        # Without the word it is guarded, if back was held from the last time the
        # test passed and that side could have guarded this height.
        since = last - r["ago"] if r["ago"] >= 0 else first
        right = r["height"] == "mid" or r["auto"] or (r["height"] == "low") == (r["crouch"] != 0)
        # Out of a move of its own on this very Tick, it has not taken the pose
        # yet (a normal that ended as Shadow Blade hit, 2026-12-24). A landing
        # takes it on the same Tick.
        free = s05(state) != 0 or ready(state)
        if last > first and not ready(ticks[last - 1].state) and not posed(state):
            free = False
        if r["air"] or not right or not free \
                or not all(k.asks for k in ticks[max(since, 0):]) or not (r["back"] or r["auto"]):
            unheld += 1
            continue
        tally("guard", r["guarded"] == 1, r, "back held, and hit without the word")

    print("%s: %d hits judged (%d more came to nothing)" % (os.path.basename(path), len(rows) - nothing, nothing))
    print()
    print("%-11s %-26s %-16s %4s %6s  %7s  %11s  %7s" % (
        "attacker", "attack", "struck by", "type", "height", "guarded", "Unblockable", "no word"))
    through = 0
    for (char, text, by, kind, height), c in sorted(table.items()):
        through += c["held"]
        if c["held"] and c["guarded"]:
            odd.append("  %s %s, %s: %d times through a guard at the right height, and guarded %d times" % (
                char, text, by, c["held"], c["guarded"]))
        why = ", ".join("%s %d" % (w, c[w]) for w in ("never", "gone", "lost", "type", "held") if c[w])
        up = sum(c[w] for w in ("never", "gone", "lost", "type", "held"))
        print("%-11s %-26s %-16s %4s %6s  %7d  %11d  %7d%s" % (
            char, text, by, kind, height, c["guarded"], up, c["-"], "  (%s)" % why if why else ""))
    print()
    print("the test passed, the guard pose taken on that Tick:   %d of %d (all, by the rule)" % tuple(count["pass"]))
    print("it did not pass, the pose not taken:                  %d of %d (all, by the rule)" % tuple(count["fail"]))
    print("Unblockable, not guarded:                             %d of %d (all, by the rule)" % tuple(count["word"]))
    print("  with back held as it hit:                           %d" % held)
    print("no word, back held, the height right: guarded:        %d of %d (all, by the rule)" % tuple(count["guard"]))
    print("the guard pose outlasted the test by up to %d Ticks (%d are allowed for)" % (longest, POSE_TICKS))
    print("left out of the fourth: %d, back not held, the wrong height, in the air or in a move of its own" % unheld)
    if through:
        print("%d hits went through a guard at the right height (held): why is not read yet, so please send this" % through)
    if longest > POSE_TICKS:
        odd.append("  a guard pose outlasted the test by %d Ticks" % longest)
    if odd:
        print()
        print("against the rule:")
        print("\n".join(odd[:SHOWN]))
        if len(odd) > SHOWN:
            print("  and %d more" % (len(odd) - SHOWN))
    print()
    if odd:
        print("CHECK")
    elif held < ENOUGH or count["guard"][1] < ENOUGH:
        print("NOT ENOUGH: %d Unblockable and %d guarded with back held (%d of each wanted)"
              % (held, count["guard"][1], ENOUGH))
    else:
        print("OK: nothing against the rule")


if __name__ == "__main__":
    main()
