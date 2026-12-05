#!/usr/bin/env bash
# PreToolUse (Bash): force a permission prompt for history-rewriting or
# ref-deleting pushes, and auto-approve plain pushes to origin so a yes in chat
# isn't followed by a dialog. "Plain" means the checked-out branch to its
# same-named branch on origin and nothing else. Works on parsed argv because
# permission-rule globs read * literally, and git accepts bundled short flags
# (-uf) and abbreviated long options (--mir) that no pattern would cover.
# Anything else gets no decision and takes the auto-mode classifier.
command -v jq >/dev/null || exit 0

input="$(cat)"
cmd="$(jq -r '.tool_input.command // empty' <<<"$input")"
cwd="$(jq -r '.cwd // empty' <<<"$input")"

decide() {
  jq -n --arg d "$1" --arg r "$2" '{hookSpecificOutput: {hookEventName: "PreToolUse",
    permissionDecision: $d, permissionDecisionReason: $r}}'
  exit 0
}

# Ask pass: runs on compound commands too (git add && git push -f). Splits on
# shell separators, finds "git ... push" in each segment and inspects what
# follows. Erring toward a prompt is fine here; a missed force push is not.
while IFS= read -r seg; do
  read -ra t <<<"$seg"
  git=0 push=0
  for tok in "${t[@]}"; do
    tok="${tok//[\"\']/}"
    if [ "$git" = 0 ]; then [ "$tok" = git ] && git=1
    elif [ "$push" = 0 ]; then [ "$tok" = push ] && push=1
    else
      case "$tok" in
        -u | --set-upstream | -v | --verbose | -q | --quiet | -n | --dry-run | --tags | --follow-tags) ;;
        -*) decide ask "git push with option $tok" ;;
        +* | *:*) decide ask "git push refspec $tok can force or delete" ;;
      esac
    fi
  done
done < <(tr ';&|()`' '\n\n\n\n\n\n' <<<"$cmd")

# One simple command only: no chaining, substitution, redirection or newlines.
case "$cmd" in *[\;\&\|\`\$\<\>\(\)\\\"\'\{\}]* | *$'\n'*) exit 0 ;; esac

read -ra argv <<<"$cmd"
[ "${argv[0]}" = git ] && [ "${argv[1]}" = push ] || exit 0

remote="" refspec="" positional=0
for arg in "${argv[@]:2}"; do
  case "$arg" in
    -u | --set-upstream) ;;
    -*) exit 0 ;;  # any other option, incl. bundles and abbreviations
    *)
      positional=$((positional + 1))
      case "$positional" in 1) remote="$arg" ;; 2) refspec="$arg" ;; *) exit 0 ;; esac ;;
  esac
done

g() { git -C "${cwd:-.}" "$@" 2>/dev/null; }

# Detached HEAD has no branch to check the destination against.
branch="$(g symbolic-ref --quiet --short HEAD)" || exit 0
# A branch may be named "+x", and pushing that name as a refspec is a force push.
[[ "$branch" =~ ^[A-Za-z0-9._/-]+$ ]] || exit 0

# No remote named: resolve the one git would pick, which need not be origin.
if [ -z "$remote" ]; then
  remote="$(g config "branch.$branch.pushRemote" || g config remote.pushDefault \
    || g config "branch.$branch.remote" || echo origin)"
fi
[ "$remote" = origin ] || exit 0

case "$refspec" in
  HEAD | "$branch") ;;
  "")
    # No refspec: config picks the destination, and only simple/current are
    # guaranteed to mean "this branch, same name".
    case "$(g config push.default || echo simple)" in simple | current) ;; *) exit 0 ;; esac
    [ -z "$(g config --get-all remote.origin.push)" ] || exit 0 ;;
  # src:dst can land a feature branch on main; any other bare name is a tag
  # or a different branch.
  *) exit 0 ;;
esac

decide allow "plain push to origin (allow-safe-push.sh)"
