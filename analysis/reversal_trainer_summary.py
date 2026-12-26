"""
Does the Reversal Trainer's rule hold for the presses in its log?

Reads scripts/reversalTrainer.lua's log (reversal_logs/reversal_trainer.jsonl,
or an archive's copy): the Ticks around the end of each recovery of the measured
player, as they were read. The rule was measured on the dummy, whose inputs the
tool writes itself; this counts it over a player's own (2026-12-24):

  R is the first Tick after $04-$07 = 02 02 04 00.
  - a special's command completed on R comes out on R
  - completed before R, nothing comes out by R
  - a button that completes nothing, on R, brings nothing out on R
  - on R + 1 it comes out on R + 1

"Completed" is the trainer's own reading of the command blocks, so a special
that came out with no block falling is listed too: it would be a command the
trainer cannot see early.

And turbo: two Ticks out of four share one displayed frame, and the pad is read
once a frame, so a hand might never press on the second of them. The last lines
count the R that fell on such a Tick, and the presses there were on them.

Usage:  python analysis/reversal_trainer_summary.py [reversal_trainer.jsonl] [--detail]
"""
import json
import os
import sys

LOG = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                   "..", "scripts", "reversal_logs", "reversal_trainer.jsonl")
BUTTON = {0x0100: "LP", 0x0200: "MP", 0x0400: "HP", 0x1000: "LK", 0x2000: "MK", 0x4000: "HK"}
SPECIAL = (0x0E, 0x10, 0x12)
NORMAL = 0x0A
KIENZAN = ("08", 0x300)     # Bishamon: right on R + 1


def buttons(w):
    return "+".join(n for b, n in sorted(BUTTON.items()) if w & b)


def blocks(text):
    """{address: (+0, +1, +4, +5)} of the blocks a Tick lists."""
    out = {}
    for part in text.split():
        at, v = part.split(":")
        out[int(at, 16)] = tuple(int(x, 16) for x in v.split("."))
    return out


class Tick:
    def __init__(self, a):
        self.t, self.frame = a[0], a[1]
        self.edge, self.release = int(a[2], 16) & 0x7700, int(a[3], 16) & 0x7700
        self.lever = int(a[4], 16)
        self.state = int(a[5], 16)
        self.s05, self.s06 = (self.state >> 16) & 0xFF, (self.state >> 8) & 0xFF
        self.pb, self.gc, self.hitstop = a[8], a[9], a[10]
        self.air, self.attack = a[12], a[13]
        self.blocks = blocks(a[16])


def completed(p, s):
    """The blocks that fell to rest with time left, as the trainer reads them."""
    out = []
    for at, (ph, _, tm, _) in p.blocks.items():
        if ph and s.blocks.get(at, (0, 0, 0, 0))[0] == 0:
            if tm >= 2 or (tm == 0 and (ph == 8 or (ph == 4 and s.lever & 0x0A))):
                out.append(at)
    return out


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    detail = "--detail" in sys.argv
    path = args[0] if args else LOG
    rows = []
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if line:
                r = json.loads(line)
                if "seq" in r:
                    rows.append(r)

    kinds, shown = {}, {}
    count = {k: [0, 0] for k in ("on_R", "early", "btn_R", "btn_R1", "unseen", "twin", "single")}
    odd = []

    def tally(key, good, r, what):
        count[key][1] += 1
        count[key][0] += 1 if good else 0
        expected = {"on_R": True, "early": False, "btn_R": False, "btn_R1": True}.get(key)
        if expected is not None and good != expected:
            odd.append("  seq %d (%s, char %s): %s" % (r["seq"], r["kind"], r["char"], what))

    for r in rows:
        kinds[r["kind"]] = kinds.get(r["kind"], 0) + 1
        if r["line"]:
            name, off = r["line"].split(" ", 1)
            by = shown.setdefault(name, {})
            by[off] = by.get(off, 0) + 1
        ticks = [Tick(a) for a in r["ticks"]]
        at = {k.t: (i, k) for i, k in enumerate(ticks)}
        R = r["sp"]
        if r["sp"] == r["other"] or R not in at or at[R][0] == 0:
            continue                      # Q-Bee's wake-up has no R
        i, now = at[R]

        def out_on(j, states):
            return ticks[j].s05 == 0 and ticks[j].s06 in states and ticks[j - 1].s06 not in states

        # A hit on R or R + 1 takes the move away, on time or not.
        def struck(j):
            return ticks[j].hitstop > ticks[j - 1].hitstop

        twin = now.frame == ticks[i - 1].frame
        count["twin" if twin else "single"][1] += 1
        if now.edge:
            count["twin" if twin else "single"][0] += 1

        for j in range(1, i + 1):
            s, p = ticks[j], ticks[j - 1]
            if s.pb or s.gc or not (s.edge or s.release):
                continue
            done = completed(p, s)
            kienzan = r["char"] == KIENZAN[0] and done == [KIENZAN[1]]
            what = "%s at R%+d" % (buttons(s.edge or s.release), s.t - R)
            if detail and s.t >= R - 12:
                print("seq %-4d %-8s %-12s %s" % (r["seq"], r["kind"], what,
                      "completed " + " ".join("%X" % d for d in done) if done else ""))
            if j == i:
                if done and not kienzan and not struck(i):
                    tally("on_R", out_on(i, SPECIAL), r, what + ", a command completed, no special on R")
                elif s.edge and not done:
                    came = out_on(i, SPECIAL)
                    tally("btn_R", out_on(i, (NORMAL,)), r, what + ", a normal on R")
                    if came:
                        count["unseen"][0] += 1
                        odd.append("  seq %d (%s, char %s): %s, a special no block was seen to complete (blocks before: %s)"
                                   % (r["seq"], r["kind"], r["char"], what,
                                      " ".join("%X:%02X/%02X" % (k, v[0], v[2]) for k, v in p.blocks.items()) or "none"))
            elif done:
                tally("early", any(out_on(k, SPECIAL) for k in range(j, i)), r, what + ", came out before R")
        if i + 1 < len(ticks):
            n = ticks[i + 1]
            if n.edge and now.s05 == 0 and now.s06 in (0x00, 0x02, 0x04) and not completed(now, n) and not struck(i + 1):
                tally("btn_R1", n.s06 != now.s06 and n.s06 != 0x06 or n.attack == 1, r,
                      "%s at R+1, nothing started on R + 1 (state %08X)" % (buttons(n.edge), n.state))

    print("%s: %d recoveries (%s)" % (os.path.basename(path), len(rows),
          ", ".join("%s %d" % k for k in sorted(kinds.items())) or "none"))
    print("lines shown (offset x times):" + ("" if shown else " none"))
    for name in sorted(shown):
        by = sorted(shown[name].items(), key=lambda k: int(k[0].split("t")[0]))
        print("  %-5s %s" % (name, "  ".join("%s x%d" % k for k in by)))
    print()
    print("special completed on R, came out on R:            %d of %d (all, by the rule)" % tuple(count["on_R"]))
    print("special completed before R, came out before R:    %d of %d (none, by the rule)" % tuple(count["early"]))
    print("another press on R, a normal came out on R:       %d of %d (none, by the rule)" % tuple(count["btn_R"]))
    print("a press on R + 1, something started on R + 1:     %d of %d (all, by the rule)" % tuple(count["btn_R1"]))
    print("specials out on R that no block was seen to complete: %d" % count["unseen"][0])
    print()
    print("R sharing its frame with the Tick before: a press on it in %d of %d recoveries" % tuple(count["twin"]))
    print("R on a frame of its own:                  a press on it in %d of %d recoveries" % tuple(count["single"]))
    if odd:
        print()
        print("against the rule:")
        print("\n".join(odd))
    print()
    if odd:
        print("CHECK")
    elif count["on_R"][1] == 0 or count["btn_R1"][1] == 0:
        print("NOT ENOUGH: no special on R, or nothing else on R + 1, to test the rule with")
    else:
        print("OK: nothing against the rule")


if __name__ == "__main__":
    main()
