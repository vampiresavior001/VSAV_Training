"""Build the release zip the same way every previous one was built, with the
manifest DERIVED FROM THE CURRENT TREE instead of a frozen list.

The v11.7.6 and v11.7.7 zips shipped without scripts/pattern_file.ps1 and
scripts/name_prompt.ps1: the manifest was copied from v11.7.5, and both
PowerShell helpers were added later by the Action Pattern Library. In a
release install the file dialog and the name window therefore never opened -
"ERROR: pattern_file.ps1 not found" (user, 2026-09-21). Deriving the list
from the tree makes the next added file ship by default.

AND ONLY WHAT IS COMMITTED. The walk alone also took whatever lay in scripts/:
a settings backup under another name, a "copy" of a script, recordings changed
on this machine. Listing only what git tracks would drop a forgotten new file
without a word, which is the v11.7.6 mistake again. So the walk stays, and a
file in it that git does not track, or that differs from the commit, stops the
build. Build from a worktree of the version's tag:

    git worktree add --detach <somewhere>/rel/emulator/fbneo <tag>

Usage (from the fbneo repo root):
    python analysis/make_release_zip.py [version]

    version  the tag suffix, default "v11.7.7". Writes
             ..\\..\\dist\\VSAV_Training_<version>.zip - the built zip is never
             left in the repository.

Exclusions (the same list every handoff section 7 has carried):
    training_settings.json        the user's live settings, logger state and all
                                  (scripts/ until v11.7.23; training_data/ since,
                                  which is not walked at all)
    training_settings_pre_action_patterns.json
    *.log, action_patterns_transfer.json, action_patterns_request.txt
    scripts/reversal_logs/  scripts/reversal_logs_archive/  scripts/savestate/
    macro/last_recording.mis  macro/wizard_temp.mis  macro/*/test/
"""
import os
import subprocess
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIST = os.path.join(os.path.dirname(os.path.dirname(ROOT)), "dist")

# The Japanese README, both manuals and both release notes ship too: the
# README links to them, and a link to a file that is not in the zip is a
# dead end for anyone reading it offline (user, 2026-09-29).
ROOT_FILES = [
    "README.md",
    "README.ja.md",
    "docs/RELEASE_NOTES.md",
    "docs/RELEASE_NOTES.ja.md",
    "docs/PLAYER_MANUAL.en.md",
    "docs/PLAYER_MANUAL.ja.md",
    "run_vsav_training.bat",
    "run_vsav_training.sh",
    "run_vsav_training_flatpak.sh",
    "training_modes.json",
    "vsav_training_flatpak.desktop",
]

EXCLUDE_FILES = {
    "training_settings.json",
    "training_settings_pre_action_patterns.json",
    "action_patterns_transfer.json",
    "action_patterns_request.txt",
    "last_recording.mis",
    "wizard_temp.mis",
    # Quick Recording's take (macro.lua quick_file): the user's, per dummy.
    "quick_recording.mis",
    # Named savestates FBNeo writes beside the scripts (Save State, and the old
    # Use Savestate Upon Recording).
    "training_state",
    "current_recording",
    # The recording wizard's scratch name: "macro/<char>/test" is a work
    # recording, not a slot (handoff section 7, "*/test 作業用の録画").
    "test",
}

EXCLUDE_DIRS = {"reversal_logs", "reversal_logs_archive", "savestate"}


def excluded(name):
    return name in EXCLUDE_FILES or name.endswith(".log")


def walk(rel_dir, out):
    full = os.path.join(ROOT, rel_dir.replace("/", os.sep))
    for entry in sorted(os.listdir(full)):
        rel = rel_dir + "/" + entry
        full_entry = os.path.join(full, entry)
        if os.path.isdir(full_entry):
            if entry in EXCLUDE_DIRS or entry == ".svn":
                continue
            walk(rel, out)
        else:
            if excluded(entry):
                continue
            out.append(rel)


def git_names(*args):
    out = subprocess.run(["git"] + list(args), cwd=ROOT, check=True,
                         capture_output=True).stdout
    # -z: names outside ASCII come quoted otherwise.
    return {n for n in out.decode("utf-8").split("\0") if n}


def problems_with(names):
    """Why this list must not be shipped; empty when it may be."""
    try:
        tracked = git_names("ls-files", "-z")
        changed = git_names("diff", "--name-only", "-z", "HEAD")
    except (OSError, subprocess.CalledProcessError) as e:
        return ["git で確かめられない: %s" % e]
    bad = ["git に無い: " + n for n in names if n not in tracked]
    bad += ["コミットと違う: " + n for n in names if n in tracked and n in changed]
    # The other way round: tracked, not excluded, and gone from the folder.
    bad += ["フォルダーに無い: " + n for n in sorted(changed)
            if n.startswith(("scripts/", "support/ips/", "docs/images/"))
            and not excluded(os.path.basename(n))
            and not os.path.exists(os.path.join(ROOT, n))]
    for must in ("scripts/pattern_file.ps1", "scripts/name_prompt.ps1"):
        if must not in names:
            bad.append("入っていない: " + must)
    # docs/development is for developers and lives on GitHub only; the zip is
    # for players (user, 2026-09-30).
    for must_not in ("scripts/training_settings", "training_data",
                     "scripts/reversal_logs",
                     "scripts/action_pattern_trace.log", "docs/development"):
        bad += ["入れてはいけない: " + n for n in names if n.startswith(must_not)]
    return bad


def main():
    version = sys.argv[1] if len(sys.argv) > 1 else "v11.7.7"
    names = []
    missing = []
    for f in ROOT_FILES:
        if os.path.isfile(os.path.join(ROOT, f.replace("/", os.sep))):
            names.append(f)
        else:
            missing.append(f)
    # The IPS patches ship in the zip (user, 2026-09-30) and are tracked in the
    # repository since then, so a clean clone has them too. The existence test
    # stays: before that they lived only on the machine that built the zip, and
    # walk() stopped a clean clone's build on the missing folder. The documents
    # do not describe the patches either way.
    if os.path.isdir(os.path.join(ROOT, "support", "ips")):
        walk("support/ips", names)
    else:
        print("support/ips not found: IPS patches not included")
    walk("scripts", names)
    # The manuals' screenshots, beside the manuals that show them.
    if os.path.isdir(os.path.join(ROOT, "docs", "images")):
        walk("docs/images", names)
    # Before anything is written: a stopped build leaves no zip behind, and an
    # earlier zip of the same version stays as it was.
    bad = ["ルートのファイルが無い: " + f for f in missing] + problems_with(names)
    if bad:
        for b in bad:
            print("  NG " + b)
        print("zip は作っていない (%d 件)" % len(bad))
        return 1

    out = os.path.join(DIST, "VSAV_Training_%s.zip" % version)
    os.makedirs(DIST, exist_ok=True)
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for n in names:
            z.write(os.path.join(ROOT, n.replace("/", os.sep)), n)
    print("entries:", len(names))
    print("wrote", out, os.path.getsize(out), "bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
