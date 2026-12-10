#!/usr/bin/env bash
set -euo pipefail
ROOT=$PWD
EVID=~/.no-mistakes/evidence/01M9FKHWNEYQEKMVP56FDJN5F1
LAB=$ROOT/.v/lab
mkdir -p "$LAB" "$LAB/home/config" "$LAB/home2/config" "$LAB/projects/My Proj" "$LAB/projects/My-Proj" "$LAB/projects/Beta" "$LAB/wt/1" "$LAB/wt/2" "$LAB/user" "$LAB/ambient"
export HOME="$LAB/user" XDG_STATE_HOME="$LAB/ambient/state" XDG_CONFIG_HOME="$LAB/ambient/config" XDG_DATA_HOME="$LAB/ambient/data"
export FM_HC_LAB_DIR="$LAB/cores" FM_HC_BIN=$(command -v hc)
SES=fm-hclab-spaces
APP_PID=
cleanup() {
  rc=$?
  trap - EXIT
  if [ -n "$APP_PID" ]; then kill "$APP_PID" 2>/dev/null || true; wait "$APP_PID" || true; fi
  "$ROOT/bin/fm-hc-lab.sh" teardown "$SES" || rc=1
  echo "FINAL_EXIT=$rc"
  exit "$rc"
}
trap cleanup EXIT
"$ROOT/bin/fm-hc-lab.sh" provision "$SES"
export HC_SESSION="$SES" FM_HC_SOCKET=$("$ROOT/bin/fm-hc-lab.sh" socket "$SES")
CORE="$FM_HC_LAB_DIR/$SES"
export XDG_STATE_HOME="$CORE/env/xdg-state" XDG_CONFIG_HOME="$CORE/env/xdg-config" XDG_DATA_HOME="$CORE/env/xdg-data"
unset HC_SOCKET HC_TERMINAL_ID HC_TERMINAL_SOCKET HC_SCOPE FM_CONFIG_OVERRIDE FM_STATE_OVERRIDE FM_DATA_OVERRIDE FM_PROJECTS_OVERRIDE FM_HC_SPACE
export FM_HOME="$LAB/home" FM_ROOT_OVERRIDE="$LAB/home"
. "$ROOT/bin/fm-backend.sh"
fm_backend_source hc
fm_backend_hc_container_ensure
for proj in 'My Proj' My-Proj Beta; do git -C "$LAB/projects/$proj" init -q; done
create() { fm_backend_hc_create_task "$SES" "$1" "$2" "$3"; }
get() { "$ROOT/bin/fm-hc-lab.sh" run "$SES" get "$1" --json; }
space() { get "$1" | jq -r '.labels["herdr.space"]'; }
assert_eq() { [ "$1" = "$2" ] || { echo "FAIL $3: $1 != $2"; exit 1; }; }
assert_ne() { [ "$1" != "$2" ] || { echo "FAIL $3: equal $1"; exit 1; }; }
a=$(create fm-default "$LAB/projects/Beta" "$LAB/projects/Beta")
base=$(space "$a")
printf 'home\n' > "$FM_HOME/config/hc-spaces"
b=$(create fm-home "$LAB/projects/My Proj" "$LAB/projects/My Proj")
assert_eq "$base" "$(space "$b")" 'default and home grouping'
: > "$FM_HOME/config/hc-spaces"
c=$(create fm-empty "$LAB/projects/My-Proj" "$LAB/projects/My-Proj")
assert_eq "$base" "$(space "$c")" 'empty grouping'
echo "DEFAULT absent/home/empty -> $base ($a $b $c)"
printf '# grouping\n  project  # enabled\n\n' > "$FM_HOME/config/hc-spaces"
d=$(create fm-space1 "$LAB/projects/My Proj" "$LAB/projects/My Proj")
e=$(create fm-space2 "$LAB/wt/2" "$LAB/projects/My Proj")
f=$(create fm-dash "$LAB/projects/My-Proj" "$LAB/projects/My-Proj")
g=$(create fm-beta "$LAB/projects/Beta" "$LAB/projects/Beta")
sd=$(space "$d"); sf=$(space "$f"); sg=$(space "$g")
assert_eq "$sd" "$(space "$e")" 'same project different worktree'
assert_ne "$sd" "$sf" 'colliding sanitized names'
assert_ne "$sd" "$sg" 'distinct projects'
assert_eq "$LAB/wt/2" "$(fm_backend_hc_current_path "$SES:$e" fm-space2)" 'project does not alter cwd'
echo "PROJECT My Proj -> $sd ($d $e); My-Proj -> $sf ($f); Beta -> $sg ($g)"
printf 'project\n' > "$LAB/home2/config/hc-spaces"
h=$(FM_HOME="$LAB/home2" FM_ROOT="$LAB/home2" create fm-other "$LAB/projects/My Proj" "$LAB/projects/My Proj")
assert_ne "$sd" "$(space "$h")" 'other home isolated'
echo "OTHER_HOME $(space "$h") ($h)"
count() { "$ROOT/bin/fm-hc-lab.sh" run "$SES" ls --json | jq '.terminals|length'; }
before=$(count)
for invalid in per-project $'home\nproject'; do
  printf '%s\n' "$invalid" > "$FM_HOME/config/hc-spaces"
  if create fm-invalid "$LAB/wt/1" "$LAB/projects/Beta"; then echo 'FAIL invalid accepted'; exit 1; fi
  assert_eq "$before" "$(count)" 'invalid must create nothing'
done
p=$(FM_HC_SPACE=manual-pinned create fm-pinned "$LAB/projects/Beta" "$LAB/projects/Beta")
assert_eq manual-pinned "$(space "$p")" 'override wins invalid config'
echo "CONFIG malformed refused with $before terminals unchanged; override -> $(space "$p") ($p)"
printf 'home\n' > "$FM_HOME/config/hc-spaces"
assert_eq "$sd" "$(space "$d")" 'existing task not migrated'
fm_backend_hc_send_text_line "$SES:$d" 'printf "LIVE_STEERING_OK\n"' fm-space1
for i in {1..30}; do fm_backend_hc_capture "$SES:$d" 30 fm-space1 > "$EVID/terminal-capture.txt"; grep -qx LIVE_STEERING_OK "$EVID/terminal-capture.txt" && break; sleep .2; done
grep -qx LIVE_STEERING_OK "$EVID/terminal-capture.txt"
"$ROOT/bin/fm-hc-lab.sh" run "$SES" label "$d" herdr.space=manually-relabeled >/dev/null
fm_backend_hc_target_ready "$SES:$d" fm-space1
fm_backend_hc_capture "$SES:$d" 30 fm-space1 >/dev/null
fm_backend_hc_kill "$SES:$d" '' fm-space1
if get "$d"; then echo 'FAIL terminal survived'; exit 1; fi
echo 'LIFECYCLE setting switch preserved labels; steering worked; changed presentation label did not prevent capture or close'
"$ROOT/bin/fm-hc-lab.sh" run "$SES" ls --json > "$EVID/terminals.json"
# Keep the lab alive briefly for an isolated native-app view, then the caller releases it.
touch "$LAB/ready"
for i in {1..240}; do [ -e "$LAB/finish" ] && break; sleep 1; done
