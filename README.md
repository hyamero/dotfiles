# dotfiles

Shell, git, terminal and AI-agent configs for **macOS**, **Arch/CachyOS** and
**WSL**, managed with [GNU Stow](https://www.gnu.org/software/stow/), plus the git and
AI-agent configs on **native Windows**.

<img width="1470" height="828" alt="Terminal setup screenshot" src="https://github.com/user-attachments/assets/216243d1-fdcc-4cd8-b326-4ca4f1294876" />

Ghostty shader demo:

https://github.com/user-attachments/assets/3ae67c7f-76c7-44b0-ab5b-b2202182e7a5

## What's inside

| Package | Configures |
| --- | --- |
| `zsh` | Oh My Zsh with fzf, z, autosuggestions and syntax highlighting |
| `git` | SSH commit signing |
| `ghostty` | GitHub Dark Colorblind, VictorMono Nerd Font, a galaxy backdrop shader and a smearing caret |
| `rex` | [Rex](https://www.superlogical.com/rex) keybindings (`init.lua`), migrated from herdr and Ghostty |
| `claude` | Claude Code settings and global instructions |
| `codex` | Codex global instructions, with first-install defaults in `codex-config.toml` |
| `mise` | Node, pnpm, Bun and CLI tools on Arch (replaces nvm and Homebrew there) |
| `agents` | A few general agent skills |

## Install

```sh
git clone https://github.com/hyamero/dotfiles.git ~/dotfiles
cd ~/dotfiles && ./install.sh
```

The script installs Homebrew, the `Brewfile` packages (plus `Brewfile.macos`
and the font on a Mac), Oh My Zsh and its plugins, backs up conflicting files
as `*.pre-stow`, and stows every package into `$HOME`. `ghostty` and `rex`
are stowed only on macOS. It also installs a
pre-commit hook that rejects commits adding an absolute home path.

On first install, the script copies `codex-config.toml` to `~/.codex/config.toml` if that path is unused. The template enables Full Access and disables command approval prompts. Existing Codex settings stay local.

On Arch-based distros it uses pacman (`packages.arch`) and mise instead of
Homebrew and nvm, and also stows `mise`.

To add a file later, put it in a package at its `$HOME`-relative path and run
`stow -t "$HOME" --restow <package>`.

### Windows

Turn on Developer Mode (Settings > System > For developers) so files can be
symlinked without an elevated shell, then in PowerShell:

```powershell
git clone https://github.com/hyamero/dotfiles.git ~/dotfiles
powershell -ExecutionPolicy Bypass -File ~/dotfiles/install.ps1
```

`install.ps1` installs Git for Windows, `jq` and `lefthook` with winget if
they're missing, and symlinks every tracked file of `git`, `claude`, `codex`
and `agents` into `%USERPROFILE%`, backing up conflicts as `*.pre-stow`. It
moves the `[user]` of a backed-up `.gitconfig` into `~/.gitconfig.local`, then
links skills, restores Claude plugins and installs the pre-commit hook, like
`install.sh`. Claude Code runs hooks and the status line in Git Bash on
Windows, so the `claude` package needs no Windows-specific copy. `zsh`, `rex`
and `ghostty` are not installed. Re-run the script after adding a file.

## Making it your own

- Set your git identity in `~/.gitconfig.local` (`install.sh` and
  `install.ps1` print the commands). The tracked `.gitconfig` has none and signs commits with SSH.
- Trim `Brewfile` and `claude-plugins.list` to what you use.
- Keep secrets and per-machine settings in `~/.zshrc.local` and
  `~/.gitconfig.local`; both are sourced when present and never tracked.
