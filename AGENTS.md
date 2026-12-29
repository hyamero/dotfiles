# dotfiles

GNU Stow–managed dotfiles, shared between a **Mac**, a **WSL (Ubuntu)** box, a
**CachyOS (Arch)** desktop and a **native Windows** PC.
Each top-level dir (`zsh/`, `git/`, `claude/`, `codex/`, `agents/`, `rex/`, `ghostty/`,
`mise/`) is a stow *package* mirroring `$HOME`; stow symlinks its contents into place.
On Windows, `install.ps1` links the tracked files of `git`, `claude`, `codex`
and `agents` instead.
See README.md for install; the gotchas below cover the cross-platform details.

## Critical gotchas

- **Never commit an absolute `$HOME` path.** Three machines, three homes
  (`/Users/hyamero`, `/home/hyamero`, and `C:\Users\hyamero`, which Git Bash
  spells `/c/Users/hyamero`). Use `$HOME` in `settings.json` hook commands, `~`
  in `.gitconfig`, `$HOME` in shell files. A hardcoded `/Users/hyamero/...`
  silently breaks only on the other boxes. Two checks share the pattern in
  `scripts/home-paths.sh`: the Claude hook `block-home-paths.sh` (Edit/Write
  only) and a lefthook pre-commit hook that covers everything else. The
  pre-commit hook exists only after `lefthook install` (install.sh and
  install.ps1 run it).
- **Homebrew's prefix differs per platform** (`/opt/homebrew` vs.
  `/home/linuxbrew/.linuxbrew`). `.zprofile`, `.zshrc` and `install.sh` each
  probe for both; don't collapse them back to one path. `.zshrc` needs its own
  probe because non-login shells never source `.zprofile`.
- **CachyOS uses pacman and mise, not Homebrew and nvm.** `install.sh` branches
  on `command -v pacman`: packages come from `packages.arch`, and Node, pnpm, Bun
  and tools missing from the repos come from the `mise` package, which is stowed
  only there. `mise use -g` writes through that symlink into this repo. A tool
  added to `Brewfile` needs adding to one of the two as well.
- **Casks belong in `Brewfile.macos`, not `Brewfile`.** Linux brew has no cask
  support and one `cask` line aborts the *entire* `brew bundle` run. Note that
  `brew bundle dump` writes a single flat file — run it on the Mac and move the
  cask lines back out afterwards. `Brewfile.macos` also holds Mac-only
  *formulae* (`tailscale`), which a dump likewise flattens into `Brewfile`;
  move those back too, or WSL installs a Tailscale daemon it never uses.
  Linux also refuses untrusted third-party taps until `brew trust <tap>` is run.
- **`settings.json` hooks must tolerate a missing target.** A hook that runs
  a machine-local script or a tool missing on the other box (`rex`,
  `moshi-hook`) is wrapped in `command -v … || true` or `[ -f … ] && … || true`;
  drop the guard and every session on the other machine fires a failing hook.
  `statusline.sh` is tracked (claude package) but keeps its guard, so a
  half-stowed setup still starts cleanly.
- **`settings.json` is in a public repo, and `autoMode` can only live there.**
  Claude Code reads `autoMode` solely from `~/.claude/settings.json` (not
  project settings), which is this repo's tracked file. Keep its entries
  generic — no secret names, `.env` paths, or private-repo internals — and
  always include `"$defaults"`. `/auto-mode-setup` writes a detailed,
  repo-specific block there without `"$defaults"`; trim it before committing.
- **Per-machine git settings go in `~/.gitconfig.local`**, included from the
  tracked `.gitconfig`. That includes the `[user]` identity and signing key, kept
  out of the public repo so a fork can't commit as me. Credential helpers in particular embed an absolute `gh`
  path, so they must never land in the tracked file.
- **Repo is NOT under `$HOME`** (`~/documents/projects/personal/dotfiles` on the
  Mac and on Windows, `~/projects/personal/dotfiles` on WSL,
  `~/Documents/projects/personal/dotfiles` on CachyOS).
  Every `stow` command MUST pass `-t "$HOME"`, e.g. `stow -t "$HOME" --restow claude`.
  Without it, stow targets the repo's parent dir.
- **`~/.claude/skills` is untracked glue — never track it.** It's a real dir of
  *relative* symlinks (`../../.agents/skills/<name>`) that only resolve from
  `$HOME`. The real skill content lives in `~/.agents/skills`, tracked via the
  `agents` package. install.sh recreates the glue links on first run.
- **Skills are local unless allowlisted.** `.gitignore` ignores
  `agents/.agents/skills/*` and re-includes a short list of general skills with
  `!` lines. A newly installed skill stays untracked (it still works, via the
  folded `~/.agents/skills` symlink); to share it, add a `!` line. Keep work- or
  stack-specific skills off the list. `.skill-lock.json` is per-machine and
  untracked: it lists the local skills too, so a shared copy is wrong on the
  other box.
- **install.sh `backup_conflicts` needs the `-ef` guard.** Files inside a folded
  directory symlink (e.g. `~/.agents/skills`) are real files reached *through*
  the link; a naive `[ -e ] && [ ! -L ]` backup renames repo files. The
  `! [ "$target" -ef <repo file> ]` check skips already-stowed paths.
- **Installers edit tracked files through the symlinks.** `settings.json` and
  the shell profiles are symlinks into this repo, so an installer that "ensures"
  a hook or appends a `PATH` block (`rex skill setup`, the bun installer's
  duplicate `BUN_INSTALL` block in `.zshrc`) lands as a repo diff. Check
  `git status` in this repo after running one, and drop duplicates or hardcoded
  absolute paths before committing.
- **Rex config is `rex/.config/rex/init.lua`, macOS only.** Every binding is
  cmd-based, so install.sh stows `rex` only on Darwin. `~/.config/rex` must be
  a real directory (install.sh pre-creates it) so Rex's runtime state never
  lands in the repo. After editing, run `rex config check` and then
  `rex config reload` to apply it to the running server.
- **Codex manages its live config locally.** Stow links only `~/.codex/AGENTS.md` from the `codex` package. The installer seeds `~/.codex/config.toml` from the portable `codex-config.toml` on first install. Keep authentication, project trust, plugin state, and desktop-generated settings in the local Codex directory.
- **Stow links every file in a package, tracked or not.** A stray `*.bak` or
  `*.pre-stow` next to a config gets linked into `$HOME`. `claude/` has a
  `.stow-local-ignore` for those; note its patterns match the whole file name
  (`.+\.bak`, not `\.bak$`), and that stow leaves an already-made link behind
  when a file becomes ignored — remove it by hand.
- **Ghostty config lives at `.config/ghostty`, not Application Support.** macOS
  Ghostty reads `~/Library/Application Support/com.mitchellh.ghostty/config`
  too, and a file there wins over the XDG path — so that copy is parked as
  `config.pre-stow`. If shader changes stop taking effect, check nothing has
  recreated a real `config` there (`ghostty +show-config | grep custom-shader`
  prints the paths actually in use). `custom-shader` values are relative to the
  config file, so `shaders/*.glsl` resolves through the stow symlink into the
  repo. Reload in-place with `⌘R`; `ghostty +validate-config` checks syntax but
  does NOT compile the GLSL — a broken shader fails silently at load.
- **Windows has no stow: `install.ps1` links file by file.** Each tracked file
  of `git`, `claude`, `codex` and `agents` gets its own symlink, which needs
  Developer Mode (or an elevated shell); nothing is folded, so `~/.agents/skills`
  stays a real dir and a new repo file needs a re-run. Skill glue in
  `~/.claude/skills` is junctions there, not relative symlinks. `zsh`, `rex`
  and `ghostty` are not linked.
- **Claude Code on Windows runs hooks and the status line in Git Bash.** That is
  why `settings.json` and the `.sh` hooks are shared unchanged: keep them POSIX
  and keep `$HOME` (Git Bash sets it). Platform branches go on `uname -s`
  (`Darwin`, `Linux`, `MINGW*`), as in `notify-blocked.sh`. `.gitattributes`
  pins `*.sh` to LF so a Windows clone with `core.autocrlf=true` can't break
  them. `install.ps1` must stay ASCII: Windows PowerShell 5.1 reads a BOM-less
  script as ANSI.
- **Claude plugins:** `claude-plugins.list` (generated from
  `~/.claude/plugins/installed_plugins.json`) is the tracked restore list;
  install.sh reinstalls from it. Do NOT read `settings.json`'s `enabledPlugins`
  — Claude Code auto-manages and prunes it, so it's unreliable. The
  `claude-plugins-official` marketplace is built-in.

## Workflow (this repo only)

- Commit and push **directly to `main`** — solo project, no branch/PR. Overrides
  the global branch-and-PR rules in `~/.claude/CLAUDE.md`, but not its push
  rule: still ask "push to `main`?" before each push.
- Deleting **remote** branches needs explicit approval (auto-mode blocks it).

## Commands

- Refresh Brewfile: `brew bundle dump --file=Brewfile --force --no-vscode`
  (VS Code extensions excluded — synced via Settings Sync).
- Re-link a package after adding files: `stow -t "$HOME" --restow <package>`.
- Refresh the plugin list after installing or removing Claude plugins:
  ```sh
  { echo "# Claude plugins to reinstall on a fresh machine."
    echo "# Generated from ~/.claude/plugins/installed_plugins.json — see AGENTS.md (Commands)."
    python3 -c 'import json,os; print("\n".join(sorted(json.load(open(os.path.expanduser("~/.claude/plugins/installed_plugins.json")))["plugins"])))'
  } > claude-plugins.list
  ```
- Design specs are in `docs/superpowers/` (gitignored, local only).
