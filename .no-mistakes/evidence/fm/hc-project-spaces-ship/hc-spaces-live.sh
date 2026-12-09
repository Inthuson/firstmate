#!/usr/bin/env bash
# Live hc-spaces scenarios against a real hc lab session (bin/fm-hc-lab.sh).
set -u
ROOT=$1
. "$ROOT/tests/lib.sh"
HC_BIN=$(command -v hc); export FM_HC_BIN=$HC_BIN
. "$ROOT/tests/hc-test-safety.sh"
TMP_ROOT=$(fm_test_tmproot fm-hc-spaces-live)
HC_TEST_SES=$("$ROOT/bin/fm-hc-lab.sh" name spaces)
cleanup_lab() { local rc=$?; trap - EXIT; hc_test_safe_teardown "$ROOT" "$HC_TEST_SES" || rc=1; echo "teardown rc=$rc"; fm_test_cleanup; exit "$rc"; }
trap cleanup_lab EXIT
"$ROOT/bin/fm-hc-lab.sh" provision "$HC_TEST_SES" || fail provision
HC_TEST_SOCK=$("$ROOT/bin/fm-hc-lab.sh" socket "$HC_TEST_SES")
hc_test_refuse_if_unsafe "$HC_TEST_SES" || fail unsafe
HC_LAB_DIR=$(hc_test_lab_dir)/$HC_TEST_SES
export HC_SESSION=$HC_TEST_SES FM_HC_SOCKET=$HC_TEST_SOCK
export XDG_STATE_HOME="$HC_LAB_DIR/env/xdg-state" XDG_CONFIG_HOME="$HC_LAB_DIR/env/xdg-config" XDG_DATA_HOME="$HC_LAB_DIR/env/xdg-data"
unset HC_TERMINAL_ID HC_TERMINAL_SOCKET HC_SCOPE HC_SOCKET FM_HC_SPACE FM_CONFIG_OVERRIDE
H=$TMP_ROOT/home; mkdir -p "$H/config" "$TMP_ROOT/projects/My Proj" "$TMP_ROOT/projects/My-Proj" "$TMP_ROOT/projects/alpha"
export FM_HOME=$H FM_ROOT_OVERRIDE=$H
. "$ROOT/bin/fm-backend.sh"; fm_backend_source hc || fail source
SES=$(fm_backend_hc_container_ensure) || fail ensure
TAG=$(fm_backend_hometag); echo "hometag=$TAG session=$SES"
space_of() { local a; a=$("$ROOT/bin/fm-hc-lab.sh" run "$HC_TEST_SES" ls --json --label "firstmate.task=$1" | jq -r '.terminals[0].address // empty'); [ -n "$a" ] || return 0; "$ROOT/bin/fm-hc-lab.sh" run "$HC_TEST_SES" get "$a" --json | jq -r '.labels["herdr.space"] // empty'; }
mk() { fm_backend_hc_create_task "$SES" "$1" "$TMP_ROOT/projects/$2" "$TMP_ROOT/projects/$2"; }

echo "== S1 default (no config/hc-spaces)"
mk fm-def alpha >/dev/null || fail "create default"
"$ROOT/bin/fm-hc-lab.sh" run "$HC_TEST_SES" get "$("$ROOT/bin/fm-hc-lab.sh" run "$HC_TEST_SES" ls --json --label firstmate.task=fm-def | jq -r ".terminals[0].address")" --json | jq -c "{address,cwd,labels}"
s=$(space_of fm-def); echo "herdr.space=$s"; assert_equals "$s" "fm-$TAG" "default is one space per home"; pass S1
echo "== S2 explicit home"
printf '# comment\n  home  \n' > "$H/config/hc-spaces"
mk fm-home alpha >/dev/null || fail "create home"
s=$(space_of fm-home); echo "herdr.space=$s"; assert_equals "$s" "fm-$TAG" "home mode"; pass S2
echo "== S3 project mode, alpha + 'My Proj' + 'My-Proj'"
echo project > "$H/config/hc-spaces"
mk fm-a alpha >/dev/null || fail a; mk fm-b "My Proj" >/dev/null || fail b; mk fm-c "My-Proj" >/dev/null || fail c; mk fm-a2 alpha >/dev/null || fail a2
a=$(space_of fm-a); b=$(space_of fm-b); c=$(space_of fm-c); a2=$(space_of fm-a2)
echo "alpha=$a"; echo "My Proj=$b"; echo "My-Proj=$c"; echo "alpha(2nd task)=$a2"
case "$a" in "fm-$TAG-alpha-"????????) ;; *) fail "alpha space shape $a";; esac
case "$b" in "fm-$TAG-My-Proj-"????????) ;; *) fail "My Proj shape $b";; esac
[ "$b" != "$c" ] || fail "My Proj and My-Proj collide"; [ "$a" = "$a2" ] || fail "same project split"
[ "$a" != "fm-$TAG" ] || fail "project mode still home space"
pass S3
echo "== S4 typo refused, no terminal created"
echo projet > "$H/config/hc-spaces"
if out=$(mk fm-typo alpha 2>&1); then fail "typo accepted: $out"; fi; echo "refusal: $out"
n=$("$ROOT/bin/fm-hc-lab.sh" run "$HC_TEST_SES" ls --json --label firstmate.task=fm-typo | jq '.terminals|length'); assert_equals "$n" 0 "no terminal on typo"; pass S4
echo "== S5 two value lines refused"
printf 'home\nproject\n' > "$H/config/hc-spaces"
if out=$(mk fm-two alpha 2>&1); then fail "two lines accepted"; fi; echo "refusal: $out"; pass S5
echo "== S6 FM_HC_SPACE pins over config"
echo project > "$H/config/hc-spaces"
FM_HC_SPACE=pinned-space mk fm-pin alpha >/dev/null || fail pin
s=$(space_of fm-pin); echo "herdr.space=$s"; assert_equals "$s" pinned-space "pin wins"; pass S6
echo "== S7 live tasks not migrated after switching back to home"
rm -f "$H/config/hc-spaces"
s=$(space_of fm-a); echo "fm-a still herdr.space=$s"; assert_equals "$s" "$a" "no migration"; pass S7
for t in fm-def fm-home fm-a fm-b fm-c fm-a2 fm-pin; do
  addr=$("$ROOT/bin/fm-hc-lab.sh" run "$HC_TEST_SES" ls --json --label firstmate.task=$t | jq -r '.terminals[0].address')
  fm_backend_kill hc "$SES:$addr" || fail "kill $t"
done
echo "== S8 hc-spaces not in secondmate inheritance"
. "$ROOT/bin/fm-config-inherit-lib.sh"
items=$(fm_config_inherit_items); echo "$items" | tr '\n' ' '; echo
echo "$items" | grep -qx 'config/hc-spaces\|hc-spaces' && fail "hc-spaces inherited"; pass S8
echo FM_TEST_COMPLETE
