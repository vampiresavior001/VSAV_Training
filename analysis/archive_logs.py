"""
Move the current reversal logs into a versioned archive.

Replaces deleting them. The rule that matters is that the folder the tool
writes into must not contain two script versions at once - pooling them
produces averaged nonsense. Deleting satisfies that rule and also throws away
the evidence, which has now cost three separate follow-up analyses: the
question that comes after "here are the numbers" is almost always "why did
those particular ones fail", and by then the traces are gone.

Moving satisfies the same rule and keeps them. Archives are named after the
script version that produced them, so an old batch can be re-analysed:

    python explain_leads.py ../scripts/reversal_logs_archive/v81-wider-sweep.1

Usage:  python archive_logs.py
"""
import glob
import json
import os
import shutil
import sys

# THE REPOSITORY MOVED. These pointed at C:\fightcade, which CLAUDE.md says
# is migrated and not to be touched - so a run from the new tree archived 66
# recordings into the OLD one and they had to be carried back by hand
# (2026-09-20).
LOG_DIR = r"C:\fightcaVSAV-Debug\emulator\fbneo\scripts\reversal_logs"
ARCHIVE = r"C:\fightcaVSAV-Debug\emulator\fbneo\scripts\reversal_logs_archive"


def main():
    log_dir = sys.argv[1] if len(sys.argv) > 1 else LOG_DIR
    paths = sorted(glob.glob(os.path.join(log_dir, "kd_*.json")))
    # airGuardLog.lua's recordings carry script_version the same way.
    paths += sorted(glob.glob(os.path.join(log_dir, "airg_*.json")))
    # ag_prox.json is All Guard's own log. It is rewritten whole rather than
    # rotated, so it has to be moved out with the batch or the next session
    # silently overwrites it. idle_sound.json (Mute Idle Sounds, written while
    # Knockdown Logger is on) is the same kind of file, and so is
    # invulnLog.lua's log: invuln_log.jsonl since 2026-10-08 (the Q-Bee fields,
    # appended a line per row), invuln_log.json before it. command_log.jsonl
    # is commandLog.lua's (Darkness Illusion's recognizer, 2026-10-11), and
    # chain_log.jsonl chainLog.lua's (the chain cancel check, 2026-10-14), and
    # grab_log.jsonl grabMashing.lua's (Grab Mashing, 2026-10-15), and
    # shadow_log.jsonl shadowGuide.lua's check (the Shadow Guide, 2026-10-16),
    # and freeze_log.jsonl gameFreeze.lua's (what changed under the menu's
    # freeze, 2026-10-17), reversal_trainer.jsonl reversalTrainer.lua's (the
    # Ticks around each recovery) and unblockable_log.jsonl unblockable.lua's
    # (the Ticks before each of Zabel's hits), both 2026-12-24.
    extra = [p for p in (os.path.join(log_dir, "ag_prox.json"),
                         os.path.join(log_dir, "idle_sound.json"),
                         os.path.join(log_dir, "invuln_log.json"),
                         os.path.join(log_dir, "invuln_log.jsonl"),
                         os.path.join(log_dir, "command_log.jsonl"),
                         os.path.join(log_dir, "chain_log.jsonl"),
                         os.path.join(log_dir, "grab_log.jsonl"),
                         os.path.join(log_dir, "shadow_log.jsonl"),
                         os.path.join(log_dir, "freeze_log.jsonl"),
                         os.path.join(log_dir, "reversal_trainer.jsonl"),
                         os.path.join(log_dir, "unblockable_log.jsonl"))
             if os.path.exists(p)]
    if not paths and not extra:
        print("nothing to archive in", log_dir)
        return

    versions = set()
    if not paths:
        versions.add('ag-only')
    for p in paths:
        try:
            with open(p, encoding='utf-8') as fh:
                versions.add(json.load(fh).get('script_version'))
        except Exception:
            versions.add('unreadable')
    name = sorted(versions, key=str)[0] if len(versions) == 1 else \
        "mixed-" + "+".join(sorted(str(v) for v in versions))

    dest = os.path.join(ARCHIVE, str(name))
    n = 1
    while os.path.exists(dest):
        n += 1
        dest = os.path.join(ARCHIVE, "%s_%d" % (name, n))
    os.makedirs(dest)
    for p in paths + extra:
        shutil.move(p, os.path.join(dest, os.path.basename(p)))
    print("archived %d recordings%s -> %s"
          % (len(paths), "".join(" + " + os.path.basename(p) for p in extra), dest))
    if len(versions) > 1:
        print("  (mixed versions in one batch: %s)" % sorted(str(v) for v in versions))


if __name__ == "__main__":
    main()
