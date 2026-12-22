# Principles in Dotfiles

Where craft's twelve principles show in this repo's configuration.

1. **Layers keep to themselves.** `.config/hypr/hyprland.lua` requires `conf/*.lua`; only `conf/host.lua` and `conf/hostfiles.lua` read `/etc/hostname`, and the per-host files in `conf/hosts/` hold only what differs between machines.
2. **Every fact has one home.** The keybindings live in `conf/keybinds.lua`, and the README lists only the main ones, linking to the file. The **Twins** slot of the profile names the copies.
3. **Modules by part, recipes by kind.** One file per concern in `.config/hypr/conf/`, one folder per program in `.config/`. The profile's **Recipes** slot has the key binding and the host.
4. **Correct first, fast second.** Mostly not applicable: there is little code that runs hot. `conf/dvdbounce.lua` and the scripts in `.config/hypr/scripts/` are the exceptions.
5. **Nothing costs anything at rest.** Hyprland's Lua callbacks run on events and binds; nothing polls. A new timer in `conf/` needs a reason.
6. **Degrade, don't die.** An unknown host falls back to `conf/hosts/default.lua` with a warning, rather than failing. A program missing from the machine must not stop Hyprland's config from loading.
7. **Testable without the world.** `tests/keybinds.lua` runs the key bindings and the window rules against a stand-in for Hyprland's `hl`, in a temporary HOME. `check` runs it, parses every file and runs `Hyprland --verify-config`; the rest is tried live by the user.
8. **Facts from their sources.** Hyprland's API from `/usr/share/hypr/stubs`, yazi's and skwd-wall's from their source at the installed version. A setting that works around a program says which, as the yazi and skwd-wall commits do.
9. **The user's own setup.** This repo is the user's setup: what tonish and skwd-wall write stays theirs (`.gitignore`).
10. **Names and words.** Programs are named as their owners spell them; prose is British English.
11. **Comments, docs and history.** The Lua files group themselves with plain numbered comments (`-- 5. Launchers` in `conf/keybinds.lua`), not yet craft's `-- ── Name ──` headers. The README and `docs/` change on the same branch as what they describe.
12. **Dependencies and unsafe code.** The README's **Components** lists each program the configs need. Shell strings passed to `hl.dsp.exec_cmd` are kept to one command each.

## This repo's own

- **The tree is live.** Its files are symlinked into the home directory, as the profile's **Layers** slot lists, so an edit applies at the next reload; `check` runs before anything is committed.
- **Per host, not per branch.** Differences between machines go into the host files, never into branches.
