# Repo instructions

`AGENTS.md` loads at startup only for the launch directory; another repo's
loads only when a file in it is opened with Read, not via Bash or Edit. Before
the first edit, commit, or other git action in a repo whose `AGENTS.md` isn't
in context yet, read its root one and the one nearest the files you touch.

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
- **Agent docs stay local:** specs, plans, design notes and other
  agent-written working docs (such as `docs/superpowers/`) are never committed
  or pushed. Ignore their path in the repo's `.gitignore`, or in
  `.git/info/exclude` when the repo isn't mine. `AGENTS.md`, `CLAUDE.md` and
  real project docs are committed as usual.

# Code comments

Code over comments. Before writing one, rename, extract a named function or
constant, or encode the rule in a type or test.

- **Keep** only a *why* the code can't show, in one or two lines: a platform,
  library or vendor quirk, a spec rule (Markdown, SQL), a ticket-backed
  decision, an issue or RFC link for a constraint the code can't express, or
  the contract of an exported API. License headers stay as they are.
- **Never** narrate what the code does, restate a name, log history ("was X",
  "now Y"), or leave commented-out code.
- **A comment explaining a surprise in our own code** means the code needs
  reshaping. Fix the shape, or delete the comment and report the reshape.
- **Lint and type suppressions** (`biome-ignore`, `eslint-disable`,
  `@ts-expect-error`) need a fix, not a note. Keep one only for code we can't
  change, and share it instead of copying it.
- Touching code with a stale or narrating comment means fixing or deleting it.

# Rex

When `$REX_BLOCK` is set, you run inside Rex, my terminal multiplexer, and Rex
owns your terminal work:

- **Load the `rex` skill before your first `rex` command** of a session. It
  prints the guide for the installed CLI version.
- **Long-running processes** (dev servers, watchers, builds, tails) run in Rex
  panes beside yours, not new tabs or background shells: the first splits
  `$REX_BLOCK` to the right with `--ratio 35`, later ones split that pane
  downward, all with `--focus=false`.
- **Worktrees** are created with `git worktree add`, not `EnterWorktree` with a
  `name`. Don't move yourself into it: start a Claude session there in a new
  Rex tab (`--focus=false`), hand it the task, and stay in the original
  checkout so our conversation continues.
- **Sibling agents** (extra Claude sessions beyond the one a worktree's task is
  handed to) need my OK first: each spends real tokens.
- **Notify me** when a task that ran for minutes finishes:
  `osascript -e 'display notification "<one line>" with title "<title>" sound name "Glass"'`
  on macOS, `notify-send "<title>" "<one line>"` on Linux.
  A hook already notifies me when you're blocked on my input (a question, a
  permission prompt, an idle turn), so don't send a second one for that.
