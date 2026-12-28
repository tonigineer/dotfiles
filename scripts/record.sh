#!/usr/bin/env bash
#
# Record the README's clips: set the desktop up, play a clip's shots while
# wf-recorder records the screen, convert the recording, and put the desktop
# back. docs/recording.md has the settings and how to add a clip.
# Usage: record.sh [--dry-run] <clip>... | all
#        record.sh --list

set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(dirname "$here")"
source "$here/record/settings.sh"
source "$here/record/lib.sh"

HOST="X13GEN5"
TOOLS=(hyprctl jq tonish wtype wf-recorder ffmpeg skwd-helm kitten)
# The clip that becomes the README's lead video, an H.264 file to upload, in
# place of a GIF.
LEAD="3-colours"
# GitHub's limit for an uploaded video on a free plan, in megabytes.
VIDEO_LIMIT=10
# The time the user has to take the hands off after a run says that it starts.
NOTICE_S=3

IFS=, read -r -a RECORD_WALLPAPER_KEYS <<<"$RECORD_WALLPAPERS"

usage() {
    echo "usage: ${0##*/} [--dry-run] <clip>... | all" >&2
    echo "       ${0##*/} --list" >&2
    exit 2
}

clips() {
    local f
    for f in "$here"/record/clips/*.sh; do
        basename "$f" .sh
    done
}

megabytes() {
    echo $((($(stat -c %s "$1") + 1048575) / 1048576))
}

active_profile() {
    tonish msg profile | sed -n '1s/ (active)$//p'
}

do_not_disturb() {
    [[ "$(tonish msg notifications show)" == "do not disturb"* ]]
}

wallpaper() {
    skwd-helm current | awk -F '\t' -v o="$RECORD_OUTPUT" '$1 == o { print $2; exit }'
}

# ── Before anything changes ───────────────────────────────────────────────────

# Everything a run can lack is looked for before the desktop is touched, so
# that a run either records or leaves no trace.
check_ready() {
    local tool clip
    for tool in "${TOOLS[@]}"; do
        command -v "$tool" >/dev/null || fail "$tool is not installed"
    done
    hyprctl version >/dev/null 2>&1 || fail "Hyprland is not running in this session"
    # Asked of the config, which alone reads the host's name.
    [ "$(hyprctl repl "require(\"conf.host\").is(\"$HOST\")")" = true ] ||
        fail "the clips are made for $HOST, and this is another host"
    hyprctl monitors -j | jq -e --arg o "$RECORD_OUTPUT" 'any(.[]; .name == $o)' >/dev/null ||
        fail "there is no monitor $RECORD_OUTPUT (RECORD_OUTPUT)"
    # A Hyprland that last read its config before conf/keybinds.lua returned
    # `press` still holds the module as it was.
    [ "$(hyprctl repl 'type(require("conf.keybinds")) == "table" and type(require("conf.keybinds").press)')" \
        = function ] ||
        fail "Hyprland runs a config without press: reload it (SUPER + SHIFT + R)"
    # A window there would be in every clip, and is not the run's to close.
    hyprctl clients -j | jq -e --arg w "${RECORD_WORKSPACE#name:}" 'all(.[]; .workspace.name != $w)' >/dev/null ||
        fail "windows are left on the workspace '${RECORD_WORKSPACE#name:}': close them first"
    # A pinned window shows on every workspace, the recording's too.
    hyprctl clients -j | jq -e 'all(.[]; .pinned | not)' >/dev/null ||
        fail "a pinned window would be in every clip: unpin it first (SUPER + P)"
    tonish msg profile >/dev/null 2>&1 || fail "tonish is not running, or has no profiles"
    [ "$(active_profile)" != "$RECORD_PROFILE" ] ||
        fail "tonish is in the profile $RECORD_PROFILE, which a run makes anew: switch to your own first"
    [ "${#RECORD_WALLPAPER_KEYS[@]}" -eq 2 ] ||
        fail "RECORD_WALLPAPERS needs two keys with a comma between them"
    for clip in "$@"; do
        grep -q RECORD_VIDEO "$here/record/clips/$clip.sh" || continue
        [ -n "$RECORD_VIDEO" ] || fail "$clip needs a video: set RECORD_VIDEO to a file or a link"
        [[ "$RECORD_VIDEO" == http://* || "$RECORD_VIDEO" == https://* || -f "$RECORD_VIDEO" ]] ||
            fail "RECORD_VIDEO is neither a link nor a file: $RECORD_VIDEO"
        [ "$(tonish msg video)" = "nothing playing" ] ||
            fail "$clip would replace the video in tonish's card: stop it first (tonish msg video stop)"
    done
}

# ── Set-up and restore ────────────────────────────────────────────────────────

kept=""
state=""
raw=""
recorder=""
watcher=""

keep() {
    profile_before="$(active_profile)"
    if do_not_disturb; then dnd_before=on; else dnd_before=off; fi
    wallpaper_before="$(wallpaper)"
    workspace_before="$(monitor_field .activeWorkspace.id)"
    workspace_name_before="$(monitor_field .activeWorkspace.name)"
    special_before="$(monitor_field .specialWorkspace.name)"
    settings_before="$(tonish msg settings)"
    windows_before="$(window_addresses)"
    pressed=() panels=()
    owed_ms=0
    state="$(mktemp -d)"
    special_file="$state/special"
    fault_file="$state/fault"
    : >"$special_file"
    : >"$fault_file"
    kept=1
}

# Runs a command of tonish's command line, typed as a clip types it: making,
# renaming and deleting a profile have no message. It says what went wrong
# and returns, since the restore uses it too and must go on.
command_line() {
    tonish msg vim >/dev/null 2>&1
    if ! launcher_shows ":"; then
        complain "tonish's command line did not open"
        return 1
    fi
    wtype -d "$TYPE_DELAY_MS" -- "$1"
    if ! launcher_shows ":$1"; then
        complain "tonish's command line holds '$(tonish msg launcher)', not ':$1'"
        tonish msg launcher close >/dev/null 2>&1
        return 1
    fi
    wtype -k Return
    if ! launcher_shows closed; then
        complain "tonish's command line has no command '$1'"
        tonish msg launcher close >/dev/null 2>&1
        return 1
    fi
}

profile_listed() {
    tonish msg profile | sed 's/ (active)$//' | grep -qxF "$1"
}

set_up() {
    [ "$settings_before" = open ] && tonish msg settings close >/dev/null
    [ "$dnd_before" = off ] && tonish msg notifications dnd-on >/dev/null
    hypr dispatch "hl.dsp.focus({ workspace = \"$RECORD_WORKSPACE\" })"
    eventually "$EFFECT_TIMEOUT_S" recording_in_view ||
        fail "the workspace '${RECORD_WORKSPACE#name:}' did not come into view on $RECORD_OUTPUT"
    guard
    # The clips change the scheme, the theme and settings, so each runs in a
    # profile of its own, copied anew from the active one: a clip then starts
    # from the everyday look, whatever the clip before it left.
    if profile_listed "$RECORD_PROFILE"; then
        command_line "profile delete $RECORD_PROFILE" || exit 1
        guard
    fi
    command_line "profile new" || exit 1
    guard
    command_line "profile rename $RECORD_PROFILE" || exit 1
    [ "$(active_profile)" = "$RECORD_PROFILE" ] ||
        fail "tonish is in the profile $(active_profile), not in $RECORD_PROFILE"
    guard
}

# Ends the watcher and the recorder, either of which may have ended already.
stop_recording() {
    if [ -n "$watcher" ]; then
        kill "$watcher" 2>/dev/null || true
        wait "$watcher" 2>/dev/null || true
    fi
    if [ -n "$recorder" ]; then
        kill -INT "$recorder" 2>/dev/null || true
        wait "$recorder" 2>/dev/null || true
    fi
    watcher="" recorder=""
}

# Hyprland closes a window by asking its program, which may answer late or,
# as Zed did once when it was pinned, not at all: so it is asked again.
close_window() {
    for _ in $(seq "$CLOSE_TRIES"); do
        hyprctl dispatch "hl.dsp.window.close({ window = \"address:$1\" })" >/dev/null 2>&1
        eventually 1 window_gone "$1" && return 0
    done
    return 1
}

workspace_before_in_view() {
    [ "$(monitor_field .activeWorkspace.id)" = "$workspace_before" ]
}

wallpaper_is_back() {
    [ "$(wallpaper)" = "$wallpaper_before" ]
}

special_is_back() {
    [ "$(monitor_field .specialWorkspace.name)" = "$special_before" ]
}

# Run from the EXIT trap, so that a clip that fails midway, or a run that is
# interrupted, still leaves the desktop as it was. Nothing in it may stop it:
# each step is tried whatever became of the one before, and each is checked by
# its effect, since neither hyprctl nor a program asked to close says whether
# it did. It fails if anything is left, with a line for each.
restore() {
    [ -n "$kept" ] || return 0
    stop_recording
    kept=""
    set +e
    local key address times panel special target closed=0 line left=()
    tonish msg launcher close >/dev/null 2>&1
    for key in "${TOGGLE_KEYS[@]}" "${WORKSPACE_TOGGLE_KEYS[@]}"; do
        times="$(printf '%s\n' "${pressed[@]}" | grep -cxF "$key")"
        [ $((times % 2)) -eq 1 ] || continue
        if printf '%s\n' "${WORKSPACE_TOGGLE_KEYS[@]}" | grep -qxF "$key" && ! recording_in_view; then
            continue
        fi
        hyprctl eval "require(\"conf.keybinds\").press(\"$key\")" >/dev/null 2>&1
    done
    # By what is in view rather than by the keys pressed: a special workspace
    # is toggled over whichever workspace is in view.
    special="$(monitor_field .specialWorkspace.name)"
    if [ -n "$special" ] && [ "$special" != "$special_before" ]; then
        hyprctl dispatch "hl.dsp.workspace.toggle_special(\"${special#special:}\")" >/dev/null 2>&1
        eventually "$EFFECT_TIMEOUT_S" special_is_back ||
            left+=("the special workspace '$special' is still in view")
    fi
    for panel in "${panels[@]}"; do
        [ "$panel" = video ] && tonish msg video stop >/dev/null 2>&1
        tonish msg "$panel" close >/dev/null 2>&1
    done
    # By difference: every window that was not there before the run, on
    # whatever workspace and also when pinned. That takes in a window a clip
    # opened through the launcher, which no verb saw open.
    for address in $(comm -13 <(echo "$windows_before") <(window_addresses)); do
        line="$(window_field "$address" '"\(.class) (\(.address)) on the workspace \(.workspace.name)" +
            (if .pinned then ", pinned" else "" end)')"
        if close_window "$address"; then
            closed=$((closed + 1))
        else
            left+=("the window $line stays open: close it by hand")
        fi
    done
    if [ -n "$wallpaper_before" ] && ! wallpaper_is_back; then
        skwd-helm apply "$wallpaper_before" -o "$RECORD_OUTPUT" >/dev/null 2>&1
        eventually "$EFFECT_TIMEOUT_S" wallpaper_is_back ||
            left+=("the wallpaper is not $wallpaper_before: skwd-helm apply '$wallpaper_before' -o $RECORD_OUTPUT")
    fi
    if [ "$(active_profile)" != "$profile_before" ]; then
        tonish msg profile "$profile_before" >/dev/null 2>&1
        [ "$(active_profile)" = "$profile_before" ] ||
            left+=("tonish stays in the profile $(active_profile): tonish msg profile $profile_before")
    fi
    # The profile is the run's own, also one a run before this left behind,
    # so that tonish's list is as it was before the first of them.
    if profile_listed "$RECORD_PROFILE" && [ "$(active_profile)" != "$RECORD_PROFILE" ]; then
        command_line "profile delete $RECORD_PROFILE"
    fi
    if profile_listed "$RECORD_PROFILE"; then
        left+=("tonish still has the profile $RECORD_PROFILE: :profile delete $RECORD_PROFILE")
    fi
    tonish msg notifications "dnd-$dnd_before" >/dev/null 2>&1
    if do_not_disturb; then
        [ "$dnd_before" = on ] || left+=("Do not disturb is still on: tonish msg notifications dnd-off")
    else
        [ "$dnd_before" = off ] || left+=("Do not disturb is off, and was on: tonish msg notifications dnd-on")
    fi
    # A named workspace has a negative id, which focus does not take.
    if [ "$workspace_before" -gt 0 ] 2>/dev/null; then
        target="$workspace_before"
    else
        target="\"name:$workspace_name_before\""
    fi
    hyprctl dispatch "hl.dsp.focus({ workspace = $target })" >/dev/null 2>&1
    eventually "$EFFECT_TIMEOUT_S" workspace_before_in_view ||
        left+=("the workspace '$(monitor_field .activeWorkspace.name)' is in view, not '$workspace_name_before'")
    if [ "$settings_before" = open ]; then
        tonish msg settings open >/dev/null 2>&1
        [ "$(tonish msg settings)" = open ] || left+=("tonish's settings are closed, and were open")
    fi
    rm -rf "$state"
    set -e
    if [ "${#left[@]}" -eq 0 ]; then
        echo "restored: $closed windows closed, the profile $profile_before, the wallpaper," \
            "Do not disturb $dnd_before, the workspace $workspace_name_before"
        return 0
    fi
    for line in "${left[@]}"; do
        complain "not put back: $line"
    done
    return 1
}

# The EXIT trap: a recording that was not converted is one of a clip that
# failed, and may show what made it fail.
leave() {
    local code=$?
    restore || code=1
    [ -z "$raw" ] || rm -f "$raw"
    exit "$code"
}

# ── One clip ──────────────────────────────────────────────────────────────────

# The GIF's 128 colours without dithering are the smallest form measured that
# still reads at the README's 260 pixels: 0.43 MB a second with a video playing.
convert() {
    local clip="$1" out
    if [ "$clip" = "$LEAD" ]; then
        out="$RECORD_DIR/${clip#*-}.mp4"
        ffmpeg -y -loglevel error -i "$raw" -an -c:v libx264 -crf 26 -pix_fmt yuv420p -movflags +faststart "$out"
        [ "$(megabytes "$out")" -le "$VIDEO_LIMIT" ] ||
            complain "$out has $(megabytes "$out") MB, over GitHub's $VIDEO_LIMIT MB"
        echo "upload this: $out"
    else
        out="$REPO/assets/impressions/action-${clip#*-}.gif"
        ffmpeg -y -loglevel error -i "$raw" \
            -vf "$RECORD_GIF,split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=none" "$out"
        [ "$(megabytes "$out")" -le "$RECORD_GIF_LIMIT" ] ||
            complain "$out has $(megabytes "$out") MB, over $RECORD_GIF_LIMIT MB: lower RECORD_GIF"
        echo "wrote $out"
    fi
    rm -f "$raw"
    raw=""
}

# A clip's length, which is what its pauses add up to: the verbs between them
# take their time out of the pauses.
clip_seconds() {
    awk '$1 == "pause" { s += $2 } END { printf "%.0f", s }' "$here/record/clips/$1.sh"
}

record() {
    local clip="$1" restored=1
    narrate clip "$clip"
    if dry; then
        source "$here/record/clips/$clip.sh"
        return
    fi
    echo "record: leave the keyboard and the pointer alone for the clip's $(clip_seconds "$clip") s and the" \
        "few seconds before and after it, until the line 'restored: ...'"
    sleep "$NOTICE_S"
    keep
    set_up
    mkdir -p "$RECORD_DIR"
    raw="$RECORD_DIR/$clip.raw.mp4"
    # wf-recorder asks before it writes over a file.
    rm -f "$raw"
    wf-recorder -o "$RECORD_OUTPUT" -f "$raw" >/dev/null 2>&1 &
    recorder=$!
    watch_view &
    watcher=$!
    # wf-recorder gives no sign of its first frame; without the wait the
    # clip's first shot is cut.
    sleep 0.5
    source "$here/record/clips/$clip.sh"
    stop_recording
    guard
    restore || restored=""
    convert "$clip"
    [ -n "$restored" ] || exit 1
}

# ── The command line ──────────────────────────────────────────────────────────

DRY_RUN=""
chosen=()
for arg in "$@"; do
    case "$arg" in
    --list)
        clips
        exit 0
        ;;
    --dry-run) DRY_RUN=1 ;;
    all) mapfile -t chosen < <(clips) ;;
    -*) usage ;;
    *)
        [ -f "$here/record/clips/$arg.sh" ] || fail "there is no clip $arg: --list names them"
        chosen+=("$arg")
        ;;
    esac
done
[ "${#chosen[@]}" -gt 0 ] || usage

# A dry run needs none of the tools, so that the tests run it anywhere.
dry || check_ready "${chosen[@]}"

trap leave EXIT
trap 'exit 130' INT TERM
# The watcher's signal only ends a pause early: the guard that follows reads
# what the watcher saw, so that every stop goes the same way.
trap : USR1

for clip in "${chosen[@]}"; do
    record "$clip"
done
