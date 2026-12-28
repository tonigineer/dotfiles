+++
project = "dotfiles"
main = "main"

[prose]
name = "Dotfiles"
spelling = "british"

[commands]
check = "bash .claude/check.sh"
check_all = "bash .claude/check.sh"

[git]
attribution = "none"

+++

## Layers

Configuration rather than code, one folder per program, deployed by symlink. For btop, fastfetch, hypr, kitty, mpv and yazi, `~/.config/<program>` points into `.config/<program>`. gtk-3.0, skwd-wall-v2, spicetify and zed keep a folder of their own there, with single files or subfolders linked into the tree. sddm, vesktop and zen have no link in `~/.config` (as found on X13GEN5). `~/.bashrc`, `~/.aliases` and `~/.vimrc` point at the files at the root. A change to a linked file is live at once.

Hyprland's config is the one with layers of its own: `.config/hypr/hyprland.lua` requires the modules in `.config/hypr/conf/`. `conf/host.lua` and `conf/hostfiles.lua` pick the per-host files in `conf/hosts/` from `/etc/hostname`, and everything else reads the host through them. `.config/hypr/tonish.lua` is written by tonish, the desktop shell, which lives in its own repo; the config reads it and never writes it. A change goes through the program's own folder first, then `hyprland.lua` or `conf/keybinds.lua` where Hyprland starts or binds it.

## Recipes

- **A key binding:** one `bind(key, dispatcher, { desc = … })` in `.config/hypr/conf/keybinds.lua`, in its numbered section ("5. Launchers" for an app, "9. Hardware keys" and so on). A binding that sends a message to tonish goes in the `shell_binds` table of "10. Shell (tonish)" instead. If the README's **Key bindings** list names the key, it changes too. Copy: `SUPER + RETURN` for an app, `SUPER + R` in `shell_binds` for tonish.
- **A host:** `.config/hypr/conf/hosts/<HOSTNAME>.lua` for its monitors, `.config/skwd-wall-v2/config.<HOSTNAME>.json` for its wallpaper picker, and a line in the README's **Multiple machines**. Copy: `X13GEN5`.
- **A clip:** `scripts/record/clips/<n>-<name>.sh`, only the verbs of `scripts/record/lib.sh` and pauses, a cell in the README's **In action** table for its `assets/impressions/action-<name>.gif`, and a row in `docs/recording.md`. Keys are named as `conf/keybinds.lua` binds them, and nothing private is shown. Copy: `1-windows`.
- **A file a program writes at run time** (tonish, yazi's `ya pkg`): a line in `.gitignore` under the comment naming that program.

## Twins

| Fact | Copies | Tied by |
|---|---|---|
| The key bindings the README lists | `README.md`, `.config/hypr/conf/keybinds.lua` | Review only |
| The hosts and their files | `README.md`, `.config/hypr/conf/hosts/`, `.config/skwd-wall-v2/` | Review only |
| The files tonish writes | `.gitignore`, tonish's own repo | Review only |

## Sources

| Topic | Source |
|---|---|
| Hyprland's Lua API | `/usr/share/hypr/stubs` (also in `.luarc.json`), the wiki at wiki.hypr.land, `Hyprland --verify-config` |
| yazi | Its release notes at the installed version (`yazi --version`), and the plugin API in its source |
| skwd-wall | Its schema and placement code at the installed version |
| tonish | Its own repo, `~/Programming/tonish`, if checked out there |
| Any other program | Its `--help`, its man page, and its version from `pacman -Q` |

## Tests

`tests/keybinds.lua` loads `conf/keybinds.lua` and `conf/windowrules.lua` against a stand-in for Hyprland's `hl` and checks what the bindings, the rules and the handlers dispatch. `bash tests/run.sh` runs it in a temporary HOME, without Hyprland. `check` parses every tracked Lua, JSON (Zed's JSONC files left out), TOML and shell file, runs `tests/run.sh`, and runs `Hyprland --verify-config`.

## Look

`hyprctl reload` (or Super+Shift+R) applies a Hyprland change; most other programs read their files on their next start. A screenshot: `grim <file>`, or `hyprshot -m region`. The user tries a change on the machine itself.

## Docs

`README.md`, the overview with the components, the hosts and the main key bindings, checked against `.config/hypr/conf/`. `docs/archlinux-installation.md` and `docs/archlinux-post-install.md`, the install notes, whose commands must be copyable as shown. `docs/recording.md`, how to run `scripts/record.sh`, its settings and how to add a clip, checked against `scripts/record/`. Names as their owners spell them: Hyprland, tonish, skwd-wall, yazi, kitty, Zed, Zen, Luciole.

## Release

None: no versions, tags or release notes. A pull request's merge into `main` is the release, and `/craft:versioning` has nothing to raise. Its notes go into the pull request's description, grouped as New, Changed and Fixed when there are several.

## Git

Subject: `<program>: <what it does now>`, lower case after the colon, no full stop, as in `hypr: tile the games Proton's Wayland driver floats`, `yazi: image, GIF and video previews, and openers for yazi 26.9.1`, `skwd-wall: no Noctalia target on either host`. `docs:` for comments and docs. The body is prose, wrapped at 72, on why and how. Branches: `feature/<topic>`. A pull request's description is prose for one change, or New/Changed/Fixed sections, then what was checked (`check`, and what was tried live), risks and what is left for later. No mention of Claude.

## Machine

The tree is the live configuration: an edit applies to the running desktop on the next reload, so a broken Hyprland config breaks the session. Never run `hyprctl reload`, restart Hyprland or tonish, or kill a program without asking. Leave the files tonish and skwd-wall write (`.gitignore` lists them, and the skwd-wall configs also take its saved state) to them. The user tries a change themselves, on the host they name (`Z790E` or `X13GEN5`).

## Budget

`check` takes under 1 s, the tests included. A plan of a few milestones finishes in minutes; a test for a binding, a rule or a handler is one more `test(...)` in `tests/keybinds.lua`.
