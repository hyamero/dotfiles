# Git

Conventional Commits name both branches and commits: `<type>` is `feat`, `fix`,
`chore`, `docs`, `refactor`, etc. A repo's own `AGENTS.md`/`CLAUDE.md` workflow
overrides this section.

- **Branch:** on the base branch (`dev` if it exists, else `main`), create
  `<type>/<name>` off it before the first commit. On any other branch, commit
  there.
- **Commit:** `type(scope): subject` — imperative, scope optional, subject line
  only. After each commit, report its subject and branch.
- **Push:** only after I answer yes to "push to `<branch>`?". That yes also
  covers opening the PR for that branch — don't ask a second time.
- **Integrate:** into `dev`/`main` via PR; the description says what changed
  and why. Opening one without an approved push still needs a yes.

# Code comments

Comment only the non-obvious *why*, concisely.

# Herdr

When `$HERDR_ENV` is `1`, you run inside herdr, my terminal workspace manager
for agents, and herdr owns your terminal work:

- **Read `~/.claude/herdr.md` before your first `herdr` command** of a session.
  It holds the command lookup, layout rules, and verified traps.
- **Long-running processes** (dev servers, watchers, builds, tails) run in herdr
  panes I can see, not background shells.
- **Worktrees** are created with `herdr worktree`, not `git worktree add` or
  `EnterWorktree` with a `name`, so herdr tracks them. Don't move yourself into
  it: start a Claude session in the worktree, forward it the task (steps in
  herdr.md), and stay in the original checkout so our conversation continues.
- **Sibling agents** (extra Claude sessions beyond the one a worktree's task is
  forwarded to) need my OK first: each spends real tokens.
- **Notify me** when a task that ran for minutes finishes:
  `herdr notification show "<title>" --body "<one line>" --sound done`.
  A hook already notifies me when you're blocked on my input (a question, a
  permission prompt, an idle turn), so don't send a second one for that.
