#!/usr/bin/env bash
# Desktop-notify me when a session is blocked on my input, so a handoff doesn't
# sit unseen in a background pane. Wired to:
#   PreToolUse   mcp__browse__execute (only when the code calls handoff()),
#                AskUserQuestion, ExitPlanMode
#   Notification permission_prompt, idle_prompt, elicitation_dialog
# idle_prompt is the catch-all: it fires when a turn ended and I haven't
# replied, which covers "please log in, then tell me" written as plain text.
command -v jq >/dev/null || exit 0

input="$(cat)"
event="$(jq -r '.hook_event_name // empty' <<<"$input")"
tool="$(jq -r '.tool_name // empty' <<<"$input")"
project="$(basename "$(jq -r '.cwd // empty' <<<"$input")")"

case "$event:$tool" in
  PreToolUse:mcp__browse__execute)
    # Every execute call matches the matcher; only a handoff blocks on me.
    code="$(jq -r '[.tool_input | .. | strings] | join("\n")' <<<"$input")"
    grep -q 'handoff(' <<<"$code" || exit 0
    msg="$(grep -oE "handoff\([[:space:]]*[\"'\`][^\"'\`]+" <<<"$code" | head -1 | sed -E "s/^handoff\([[:space:]]*.//")"
    title="Browser handoff"
    body="${msg:-The browser needs you}" ;;
  PreToolUse:AskUserQuestion)
    title="Question waiting"
    body="$(jq -r '.tool_input.questions[0].question // "Claude has a question"' <<<"$input")" ;;
  PreToolUse:ExitPlanMode)
    title="Plan ready"
    body="Review the plan" ;;
  Notification:*)
    title="Claude needs you"
    body="$(jq -r '.message // "Waiting for input"' <<<"$input")" ;;
  *) exit 0 ;;
esac

[ -n "$project" ] && title="$title · $project"
body="${body:0:200}"

case "$(uname -s)" in
  Darwin)
    # Pass text as argv so quotes in the message can't break the AppleScript.
    osascript -e 'on run a' -e 'display notification (item 2 of a) with title (item 1 of a) sound name "Glass"' -e 'end run' "$title" "$body" ;;
  Linux)
    command -v notify-send >/dev/null && notify-send --app-name="Claude Code" -- "$title" "$body" ;;
  MINGW* | MSYS* | CYGWIN*)
    # Native Windows, where Claude Code runs hooks in Git Bash. A WinRT toast
    # posted under Windows PowerShell's app id, which every install registers.
    # Text goes through the environment so quotes can't break the script.
    NOTIFY_TITLE="$title" NOTIFY_BODY="$body" powershell.exe -NoProfile -NonInteractive -Command '
      $null = [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
      $xml = [Windows.UI.Notifications.ToastNotificationManager]::GetTemplateContent([Windows.UI.Notifications.ToastTemplateType]::ToastText02)
      $text = $xml.GetElementsByTagName("text")
      $null = $text.Item(0).AppendChild($xml.CreateTextNode($env:NOTIFY_TITLE))
      $null = $text.Item(1).AppendChild($xml.CreateTextNode($env:NOTIFY_BODY))
      $app = "{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe"
      [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($app).Show([Windows.UI.Notifications.ToastNotification]::new($xml))
    ' >/dev/null 2>&1 ;;
esac
exit 0
