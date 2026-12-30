# Delivery commands in the isolated lab

The publication target was rewritten for these commands only to example.invalid/fixtures/firstmate.

## Refused promotion without consent

```text
Exit code 2
WARNING: watcher still down (same stale episode; last beat: never, grace 300s) - full banner already printed this episode.
error: promotion refused for intake-scout: this home runs as firstmate user/operator and holds no publication authority for example.invalid/fixtures/firstmate
error: to let this home publish to example.invalid/fixtures/firstmate, write 'maintainer example.invalid/fixtures/firstmate' into <worktree>/.l/config/firstmate-role (docs/configuration.md "Firstmate role"), or pass --upstream-consent example.invalid/fixtures/firstmate for this one task with the captain's explicit approval
exit=1
meta-unchanged
brief-unchanged
```

## Approved promotion

```text
WARNING: watcher still down (same stale episode; last beat: never, grace 300s) - full banner already printed this episode.
promoted intake-scout to ship mode=direct-PR yolo=off (teardown protection restored)
wrote ship instructions for mode=direct-PR: <worktree>/.l/data/intake-scout/ship-instructions.md
next: FM_HOME=<worktree>/.l bin/fm-send.sh fm-intake-scout "$(cat <worktree>/.l/data/intake-scout/ship-instructions.md)"
exit=0
===META
project=<worktree>
base_branch=release/1
kind=ship
mode=direct-PR
yolo=off
branch=fix/intake-scout
upstream_consent=example.invalid/fixtures/firstmate
total 40
drwxr-xr-x@ 4 inthuson  staff    128 Dec 30 18:25 .
drwxr-xr-x@ 9 inthuson  staff    288 Dec 30 18:22 ..
-rw-r--r--@ 1 inthuson  staff  14981 Dec 30 18:25 brief.md
-rw-r--r--@ 1 inthuson  staff   4066 Dec 30 18:25 ship-instructions.md
```

## Generated ship brief and rejected mismatched base

```text
Registered prefix: fix/
scaffolded: <worktree>/.l/data/intake-ship/brief.md (ship, mode=direct-PR; replace {TASK} and {FIRSTMATE_SPEC})
Base branch: release/1
1. First action: create your branch: `git checkout -b fix/intake-ship --`
Delivery contract: mode=direct-PR upstream-consent=example.invalid/fixtures/firstmate
fm-gate-refuse: gate agent lifecycle permitted only against lab home <worktree>/.l
WARNING: watcher still down (same stale episode; last beat: never, grace 300s) - full banner already printed this episode.
error: <worktree>/.l/data/intake-ship/brief.md must record Base branch: release/wrong and no other Base branch line to spawn with --base-branch release/wrong; scaffold it with bin/fm-brief.sh --base-branch release/wrong
Spawn exit with mismatched base: 1
No task record was created.
```
