#!/usr/bin/env bash
#
# The verbs the clips in clips/ are written in, sourced by scripts/record.sh.
# Each prints itself, and in a dry run does nothing else. What a verb changes
# on the desktop it notes here, for record.sh to put back.

# The pause between two typed keys, slow enough to be read in a recording.
TYPE_DELAY_MS=60
# Longer than yt-dlp takes to resolve a slow stream before mpv opens its window.
WINDOW_TIMEOUT_S=30
LAUNCHER_TIMEOUT_S=2
# How long a dispatch may take to show its effect: a window on its workspace,
# the focus on a window, a workspace in view.
EFFECT_TIMEOUT_S=3
# A window is asked to close this often, a second apart, before the run says
# that it stays.
CLOSE_TRIES=5
# The watcher looks at the view this often while a clip is recorded.
WATCH_INTERVAL_S=0.25
# What is left of a pause that the waits before it have used up, so that a
# shot is still seen before the next one.
MIN_PAUSE_MS=300

RECORD_WORKSPACE="name:recording"
RECORD_PROFILE="Recording"

# Keys that turn something on for the whole desktop and, pressed again, off.
# One that a clip has pressed an odd number of times when it ends is pressed
# once more.
TOGGLE_KEYS=("SUPER + F3" "SUPER + F6" "CTRL + ALT + M")
# The same for keys that change only the workspace in view. They are pressed
# again only while that is still the recording's, which otherwise goes with
# its windows.
WORKSPACE_TOGGLE_KEYS=("SUPER + S")

pressed=()
panels=()
windows_before=""
# Files rather than variables, since the watcher is a process of its own:
# the special workspace a clip's key brought into view, and what the watcher
# saw when it stopped the clip.
special_file=""
fault_file=""
# The milliseconds the clip is behind its pauses, which the next pauses give
# back, so that a clip is as long as its pauses add up to however long its
# windows took to open.
owed_ms=0

complain() {
    echo "record: $*" >&2
}

fail() {
    complain "$@"
    exit 1
}

dry() {
    [ -n "${DRY_RUN:-}" ]
}

narrate() {
    printf '%s\n' "$*"
}

# Sets now_ms, without a process of its own. EPOCHREALTIME has a comma in
# some locales.
clock() {
    now_ms="${EPOCHREALTIME/[.,]/}"
    now_ms=$((now_ms / 1000))
}

# eventually SECONDS CMD...: tries a command ten times a second until it
# succeeds.
eventually() {
    local seconds="$1"
    shift
    for _ in $(seq $((seconds * 10))); do
        "$@" && return 0
        sleep 0.1
    done
    return 1
}

# hyprctl eval fails with the reason for a Lua error, such as press's "no
# binding on <key>". hyprctl dispatch does not: it prints ok and exits 0 also
# for a dispatch that did nothing, such as closing a window that is not there.
# So whoever dispatches checks the effect.
hypr() {
    local reply request="$1"
    shift
    reply="$(hyprctl "$request" "$*" 2>&1)" || fail "hyprctl $request: $reply"
}

window_addresses() {
    hyprctl clients -j | jq -r '.[].address' | sort
}

# window_field ADDRESS FILTER: one field of a window, empty once it is gone.
window_field() {
    hyprctl clients -j | jq -r --arg a "$1" ".[] | select(.address == \$a) | $2"
}

window_on_recording() {
    [ "$(window_field "$1" .workspace.name)" = "${RECORD_WORKSPACE#name:}" ]
}

window_focused() {
    [ "$(hyprctl activewindow -j | jq -r '.address // ""')" = "$1" ]
}

window_gone() {
    [ -z "$(window_field "$1" .address)" ]
}

# monitor_field FILTER: one field of the recorded monitor.
monitor_field() {
    hyprctl monitors -j | jq -r --arg o "$RECORD_OUTPUT" ".[] | select(.name == \$o) | $1"
}

recording_in_view() {
    [ "$(monitor_field .activeWorkspace.name)" = "${RECORD_WORKSPACE#name:}" ]
}

launcher_is() {
    local shown
    shown="$(tonish msg launcher)"
    case "$1" in
    closed) [ "$shown" = closed ] ;;
    *) [ "$shown" != closed ] && [[ "$shown" == *"$1" ]] ;;
    esac
}

# Waits until the launcher shows a text that ends with $1, or is closed for
# "closed". `tonish msg launcher` prints what is typed in it, after a ":" on
# its command line.
launcher_shows() {
    eventually "$LAUNCHER_TIMEOUT_S" launcher_is "$1"
}

# ── The guard ─────────────────────────────────────────────────────────────────

# A clip may only show, and a verb may only act on, the recording's workspace
# and the windows the run opened: a key press acts on whatever is in view, and
# the recording shows it. The view also changes for reasons outside the run,
# such as the user or another program switching the workspace.

# Prints what is wrong with the view and succeeds, or fails where all is well.
view_fault() {
    local workspace special address window_workspace class allowed
    # jq joins with the unit separator, which no name holds, and which read
    # does not fold as it folds tabs around an empty field.
    IFS=$'\x1f' read -r workspace special address window_workspace class < <(
        hyprctl -j --batch 'monitors ; activewindow' 2>/dev/null |
            jq -s -r --arg o "$RECORD_OUTPUT" '
                (.[0][] | select(.name == $o)) as $m
                | [$m.activeWorkspace.name, $m.specialWorkspace.name, .[1].address // "",
                    .[1].workspace.name // "", .[1].class // ""]
                | join([31] | implode)' 2>/dev/null
    ) || true
    if [ -z "$workspace" ]; then
        echo "Hyprland did not say what is in view on $RECORD_OUTPUT"
        return 0
    fi
    if [ "$workspace" != "${RECORD_WORKSPACE#name:}" ]; then
        echo "the workspace '$workspace' came into view on $RECORD_OUTPUT, in place of '${RECORD_WORKSPACE#name:}'"
        return 0
    fi
    allowed="$(cat "$special_file")"
    # "*" stands while a key is being pressed, which may toggle any.
    if [ -n "$special" ] && [ "$allowed" != "*" ] && [ "$special" != "$allowed" ]; then
        echo "the special workspace '$special' came into view on $RECORD_OUTPUT, which no key of the clip opened"
        return 0
    fi
    # A window of the user's own may have the focus only on the special
    # workspace the clip opened, as on the scratchpad.
    if [ -n "$address" ] && grep -qxF "$address" <<<"$windows_before" &&
        { [ -z "$special" ] || [ "$window_workspace" != "$special" ]; }; then
        echo "the window $class ($address) on the workspace '$window_workspace' got the focus, which the run did not open"
        return 0
    fi
    return 1
}

# Stops the run unless the view is the recording's, and has been since the
# watcher began: what the watcher saw may be over by the time a verb looks.
# Every verb calls it before it acts and after.
guard() {
    local seen
    if [ -s "$fault_file" ]; then
        fail "stopped, and nothing is written: $(cat "$fault_file")"
    fi
    if seen="$(view_fault)"; then
        fail "stopped, and nothing is written: $seen"
    fi
}

# Runs beside a clip for the whole recording, since the view can change in
# the middle of a pause. It ends the recording at once, so that as little as
# possible of what came into view is on the disk before the run deletes it.
watch_view() {
    local seen
    while sleep "$WATCH_INTERVAL_S"; do
        if seen="$(view_fault)"; then
            echo "$seen" >"$fault_file"
            kill -INT "$recorder" 2>/dev/null
            kill -USR1 "$$"
            return
        fi
    done
}

# What a verb does first and last. The time between the two is owed to the
# pauses that follow.
begin() {
    clock
    verb_started="$now_ms"
    guard
}

finish() {
    guard
    clock
    owed_ms=$((owed_ms + now_ms - verb_started))
}

# ── The verbs ─────────────────────────────────────────────────────────────────

# key "SUPER + P": runs the binding of that key, written as conf/keybinds.lua
# binds it.
key() {
    narrate key "$1"
    if dry; then return; fi
    begin
    echo "*" >"$special_file"
    hypr eval "require(\"conf.keybinds\").press(\"$1\")"
    pressed+=("$1")
    # Moved into place, so that the watcher never reads the file half written.
    monitor_field .specialWorkspace.name >"$special_file.new"
    mv "$special_file.new" "$special_file"
    finish
}

# run CMD...: starts a program, waits for its window and gives it the focus.
run() {
    narrate run "$@"
    if dry; then return; fi
    begin
    local before address="" cmd
    before="$(window_addresses)"
    cmd="$(printf '%q ' "$@")"
    hypr dispatch "hl.dsp.exec_cmd([==[$cmd]==], { workspace = \"$RECORD_WORKSPACE\" })"
    for _ in $(seq $((WINDOW_TIMEOUT_S * 10))); do
        address="$(comm -13 <(echo "$before") <(window_addresses) | head -n 1)"
        [ -n "$address" ] && break
        sleep 0.1
    done
    [ -n "$address" ] || fail "run: no window within $WINDOW_TIMEOUT_S s of: $*"
    guard
    # A window rule of the config's own can send the window elsewhere, as
    # conf/windowrules.lua sends Zed to workspace 2. It is fetched without
    # following it, so that the view stays where it is.
    if ! eventually 1 window_on_recording "$address"; then
        hypr dispatch "hl.dsp.window.move({ window = \"address:$address\"," \
            "workspace = \"$RECORD_WORKSPACE\", follow = false })"
        eventually "$EFFECT_TIMEOUT_S" window_on_recording "$address" ||
            fail "run: the window of '$*' is on the workspace '$(window_field "$address" .workspace.name)'," \
                "not on '${RECORD_WORKSPACE#name:}'"
    fi
    hypr dispatch "hl.dsp.focus({ window = \"address:$address\" })"
    eventually "$EFFECT_TIMEOUT_S" window_focused "$address" ||
        fail "run: the window of '$*' did not get the focus"
    finish
}

# terminal NAME [KITTY OPTION...] CMD...: runs a command in a kitty window that
# `into NAME` can type into. Each gets a socket of its own, since kitty.conf
# sets none.
terminal() {
    local name="$1"
    shift
    run kitty --title "$name" --listen-on "unix:@recording-$name" "$@"
}

# into NAME TEXT: types into the terminal of that name, such as yazi's keys.
# The text reaches the window also when another has the keyboard.
into() {
    narrate into "$@"
    if dry; then return; fi
    begin
    kitten @ --to "unix:@recording-$1" send-text "$2" || fail "into: no terminal named $1"
    finish
}

# The typing verbs call the guard themselves rather than through begin and
# finish: what is typed is part of the clip, and not a wait the pauses owe.

# type TEXT: types into whatever has the keyboard. Shadows bash's builtin of
# the name, which nothing here uses.
type() {
    narrate type "$1"
    if dry; then return; fi
    guard
    wtype -d "$TYPE_DELAY_MS" -- "$1"
    # The launcher says what it holds, so a text that went elsewhere stops the
    # clip rather than being recorded.
    if [ "$(tonish msg launcher)" != closed ] && ! launcher_shows "$1"; then
        fail "type: the launcher holds '$(tonish msg launcher)', not '$1'"
    fi
    guard
}

enter() {
    narrate enter
    if dry; then return; fi
    guard
    wtype -k Return
    guard
}

escape() {
    narrate escape
    if dry; then return; fi
    guard
    wtype -k Escape
    guard
}

# msg WORDS...: sends tonish a message, as `tonish msg` does.
msg() {
    narrate msg "$@"
    if dry; then return; fi
    begin
    local reply
    reply="$(tonish msg "$@" 2>&1)" || fail "msg $*: $reply"
    case "${*: -1}" in open) panels+=("$1") ;; esac
    # `video play` opens the video's card too.
    case "$1 ${2:-}" in "video play") panels+=(video) ;; esac
    finish
}

# wall KEY: sets the wallpaper, by its key in `skwd-helm list` or its path.
wall() {
    narrate wall "$1"
    if dry; then return; fi
    begin
    skwd-helm apply "$1" -o "$RECORD_OUTPUT" >/dev/null || fail "wall: skwd-wall has no wallpaper $1"
    finish
}

# pause SECONDS: waits, less what the verbs since the last pause took.
pause() {
    narrate pause "$1"
    if dry; then return; fi
    local planned_ms sleep_ms started
    clock
    started="$now_ms"
    guard
    planned_ms="$(awk -v s="$1" 'BEGIN { printf "%d", s * 1000 }')"
    sleep_ms=$((planned_ms - owed_ms))
    [ "$sleep_ms" -ge "$MIN_PAUSE_MS" ] || sleep_ms="$MIN_PAUSE_MS"
    [ "$sleep_ms" -le "$planned_ms" ] || sleep_ms="$planned_ms"
    # In the background, since the watcher's signal ends a wait at once, and
    # a foreground sleep only when it is over.
    sleep "$(printf '%d.%03d' $((sleep_ms / 1000)) $((sleep_ms % 1000)))" &
    wait $! || true
    guard
    clock
    owed_ms=$((owed_ms + now_ms - started - planned_ms))
}
