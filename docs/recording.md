# Recording the clips

`scripts/record.sh` records the clips the README shows. It sets the desktop
up, plays a clip's shots while the screen is recorded, converts the recording,
and puts the desktop back as it was. Run again after a change to tonish or to
the configuration, it gives the same clips with the new look.

The clips are made for `X13GEN5`, and the recorder stops on any other host.

## What it needs

- Hyprland with this configuration, and tonish running in the session
- `wf-recorder`, which records the screen, and `ffmpeg`, which converts
- `wtype`, which types into tonish's launcher and its command line
- `skwd-helm`, skwd-wall's client, which sets the wallpapers
- `kitten`, which comes with kitty, and `jq`
- the programs the clips show: kitty, fastfetch, btop, Zed, mpv, yazi and
  cmatrix
- a tonish profile named `Island`, for the extras clip

```sh
sudo pacman -S --needed wf-recorder ffmpeg wtype jq
```

## Running it

```sh
bash scripts/record.sh --list             # the clips' names
bash scripts/record.sh 1-windows          # one clip
bash scripts/record.sh all                # every clip, in order
bash scripts/record.sh --dry-run all      # print the shots, and do nothing
```

The media clip needs a video, which has no default:

```sh
RECORD_VIDEO=~/Videos/example.mp4 bash scripts/record.sh 5-media
```

Each clip starts with a line that says how long it takes, and three seconds to
take the hands off. Leave the keyboard and the pointer alone until the line
`restored: …`. A run that fails, or that <kbd>CTRL</kbd> + <kbd>C</kbd> ends,
still puts the desktop back.

A clip is recorded on a workspace of its own, and a run watches, before and
after every shot and four times a second in between, that this workspace
stays in view and that no window but its own has the focus. The moment
another workspace or window comes into view, the run stops with a line that
names it, deletes the recording, writes no clip, puts the desktop back and
exits with an error. Run it again.

The desktop is put back by comparing it with what was there before: every
window that is new is closed, on whatever workspace, and each step is checked.
What could not be put back is named, a line each, with the command that does
it, and the run exits with an error.

| Clip | Shows | Written to |
|---|---|---|
| `1-windows` | Tiling, the layouts, a floating and a pinned window, the scratchpad | `assets/impressions/action-windows.gif` |
| `2-launcher` | The launcher and tonish's command line | `assets/impressions/action-launcher.gif` |
| `3-colours` | The colours following the wallpaper | `~/Videos/dotfiles/colours.mp4`, the lead video |
| `4-panels` | tonish's panels and its settings | `assets/impressions/action-panels.gif` |
| `5-media` | tonish's video card, a pinned mpv, yazi's previews | `assets/impressions/action-media.gif` |
| `6-extras` | A tonish profile, the glass look, the DVD bounce over cmatrix | `assets/impressions/action-extras.gif` |

## What a run changes, and puts back

For each clip, the recorder:

1. looks for everything it needs, and stops with what is missing before it
   changes anything. A pinned window, or a window left on the workspace
   `recording`, stops it too, since either would be in the clip;
2. turns Do not disturb on, closes tonish's settings, and goes to an empty
   workspace named `recording`;
3. makes a tonish profile named `Recording`, a new copy of the active one, so
   that what a clip sets stays out of your own profile. A profile of that name
   left by an earlier run is deleted first;
4. records the monitor while the clip plays;
5. closes the panels the clip opened and every window that was not there
   before, sets the wallpaper, the profile, Do not disturb, the workspace and
   the settings' window back to what they were, and deletes the profile
   `Recording`;
6. converts the recording.

What it shows of your own: the windows on the scratchpad, in the windows clip,
and the notifications the bell's panel holds, in the panels clip. Clear them
first with `tonish msg notifications clear` if they should not be seen, and
watch each clip before it is committed.

## Settings

Each is an environment variable, with its default in
[`scripts/record/settings.sh`](../scripts/record/settings.sh).

| Setting | What it is | Default |
|---|---|---|
| `RECORD_OUTPUT` | The monitor that is recorded, by its name in `hyprctl monitors` | `eDP-1` |
| `RECORD_DIR` | The folder for the recordings and the lead video | `~/Videos/dotfiles` |
| `RECORD_WALLPAPERS` | The two wallpapers of the colours clip, by their keys in `skwd-helm list`, with a comma between them | two from the library |
| `RECORD_FOLDER` | The folder yazi shows in the media clip, which steps through its last three files | `assets/impressions` |
| `RECORD_VIDEO` | The video of the media clip: a file by its full path, or a link yt-dlp knows | none |
| `RECORD_GIF` | ffmpeg's filters for a GIF: its frames a second and its width in pixels | `fps=10,scale=480:-1` |
| `RECORD_GIF_LIMIT` | The largest a GIF may be, in megabytes | `6` |

A GIF over the limit is still written, and the run says so. Fewer frames a
second or a smaller width in `RECORD_GIF` make it smaller.

## Adding a clip

A clip is a file in `scripts/record/clips/`, named `<number>-<name>.sh`, which
holds only the verbs below, one shot a line. Its GIF is
`assets/impressions/action-<name>.gif`; add it to the README's **In action**
table.

| Verb | What it does |
|---|---|
| `key "SUPER + P"` | Runs that key's binding, written as [`conf/keybinds.lua`](../.config/hypr/conf/keybinds.lua) binds it |
| `run CMD` | Starts a program on the recording's workspace, and waits for its window |
| `terminal NAME CMD` | Runs a command in a kitty window named NAME |
| `into NAME TEXT` | Types into the terminal of that name, such as yazi's keys |
| `type TEXT`, `enter`, `escape` | Types into what has the keyboard, at 60 ms a key |
| `msg WORDS` | Sends tonish a message, as `tonish msg` does |
| `wall KEY` | Sets a wallpaper, by its key in `skwd-helm list` |
| `pause SECONDS` | Waits, less the time the shots before it took |

A key is run through Hyprland rather than typed, since Hyprland's bindings
don't answer to `wtype`'s keys. `--dry-run` prints a clip's shots without
running them, which is the quickest check of a new one.

A clip is as long as its pauses add up to, plus what it types at 60 ms a key:
the time a window takes to open comes out of the pauses after it, of which at
least 0.3 s is always left.

## The lead video

The colours clip becomes an H.264 file, and the run ends with `upload this:`
and its path. GitHub plays a video only from its own upload link: drag the file
into the README's editor on github.com, and put the link it gives in place of
the one under the introduction. A file over 10 MB, GitHub's limit on a free
plan, is named by the run.
