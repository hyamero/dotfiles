# Codex instructions

## Terminal workflow

- I use Rex, a terminal multiplexer, to manage sessions, tabs, panes, and coding agents.
- When I ask you to inspect or coordinate work in Rex, load the Rex skill, verify `REX_BLOCK` is set, and check the installed CLI help for the relevant command.
- When I ask what another agent is working on, use Rex to identify its pane, confirm its worktree and branch, and read its recent output with `rex capture`. Keep the inspection read-only and preserve my focus.
- Before editing in a shared worktree, check its branch and working tree status. If another agent is working on the same files, surface the overlap before editing. Start agents and send prompts only when I ask.
- When running inside Rex, run long-lived commands such as dev servers, watchers, builds, and log tails in one labeled Rex tab per session. Create the tab with `--focus=false`, reuse it, and label its panes by what they run. Check whether another agent is already running the same job first.
- When I ask for a worktree, create it with `git worktree add`. Follow the repository's rules for the base branch.
- When a task that took several minutes finishes, send a single macOS notification with `osascript -e 'display notification "<one-line summary>" with title "<title>" sound name "Glass"'`.

## Git workflow

- Follow the repository's Git workflow. Use imperative Conventional Commit subjects and report the commit subject and branch after each commit.
- Get my approval before pushing to a branch. Approval to push also covers opening its PR. If I have not approved a push, get my approval before opening the PR.
- In Referenta, create a new feature branch only when I explicitly ask for one in the current conversation. Otherwise, use the checked-out branch, subject to the repository's rules.

## Code comments

- Keep comments concise and use them to explain non-obvious reasons behind the code.
