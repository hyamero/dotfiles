# Native Windows install: the PowerShell twin of install.sh. Stow has no Windows
# build, so every tracked file of a package is linked into %USERPROFILE% one by
# one. Claude Code runs hooks and the status line in Git Bash here, so the
# claude package works unchanged. zsh, rex and ghostty don't apply on Windows.
#
#   powershell -ExecutionPolicy Bypass -File install.ps1
#
# Windows PowerShell 5.1 reads a BOM-less script as ANSI: keep this file ASCII.
#Requires -Version 5.1

$ErrorActionPreference = "Stop"
$Repo = $PSScriptRoot
$Packages = "git", "claude", "codex", "agents"

function Test-Command($Name) { [bool](Get-Command $Name -ErrorAction SilentlyContinue) }

# winget puts new tools on the machine PATH, which this session doesn't see yet.
function Update-SessionPath {
    $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
}

# Windows PowerShell 5.1's New-Item -ItemType SymbolicLink demands elevation even
# in Developer Mode; mklink passes the unprivileged-create flag.
function New-Symlink($Path, $Target) {
    $out = cmd /c mklink "$Path" "$Target" 2>&1
    if ($LASTEXITCODE -ne 0) { throw "mklink failed for ${Path}: $out" }
}

function Test-SameFile($Path, $Source) {
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    $item -and $item.LinkType -eq "SymbolicLink" -and (@($item.Target)[0] -eq $Source)
}

# Never overwrite an earlier backup; the counter goes before the suffix so the
# name still matches *.pre-stow (.gitignore, .stow-local-ignore).
function Backup-Conflict($Path) {
    $backup = "$Path.pre-stow"
    $n = 1
    while (Get-Item -LiteralPath $backup -Force -ErrorAction SilentlyContinue) { $backup = "$Path.$n.pre-stow"; $n++ }
    Move-Item -LiteralPath $Path -Destination $backup
    Write-Host "backed up: $Path -> $backup"
}

# 1. Tools. Git for Windows supplies the Git Bash that hooks and the status line
#    run in; jq parses their input, and without it they all quietly do nothing.
$tools = [ordered]@{ git = "Git.Git"; jq = "jqlang.jq"; lefthook = "evilmartians.lefthook" }
Update-SessionPath
foreach ($tool in $tools.Keys) {
    if (Test-Command $tool) { continue }
    if (-not (Test-Command winget)) { Write-Warning "$tool is missing and winget isn't available; install it and re-run"; continue }
    winget install --id $tools[$tool] --exact --silent --accept-source-agreements --accept-package-agreements
    if ($LASTEXITCODE -ne 0) { Write-Warning "winget could not install $($tools[$tool]); install it and re-run" }
}
Update-SessionPath

# 2. Symlinks need Developer Mode or an elevated shell. Hard links and copies
#    would silently drift from the repo when an editor replaces the file.
$probe = Join-Path ([IO.Path]::GetTempPath()) "dotfiles-symlink-$([Guid]::NewGuid().ToString('N'))"
try {
    New-Symlink $probe $PSCommandPath
} catch {
    throw "Windows refused to create a symlink. Turn on Developer Mode (Settings > System > For developers) or run this from an elevated PowerShell, then re-run."
} finally {
    Remove-Item -LiteralPath $probe -Force -ErrorAction SilentlyContinue
}

# 3. Link each tracked file. git ls-files keeps strays (*.bak, *.pre-stow) and
#    untracked local skills out, the job .stow-local-ignore and .gitignore do
#    for stow.
$files = git -C $Repo ls-files -- $Packages
if ($LASTEXITCODE -ne 0) { throw "git ls-files failed in $Repo" }
foreach ($rel in $files) {
    if ((Split-Path $rel -Leaf) -eq ".stow-local-ignore") { continue }
    $pkg, $inside = $rel -split "/", 2
    $source = Join-Path $Repo ($rel -replace "/", "\")
    $target = Join-Path $env:USERPROFILE ($inside -replace "/", "\")
    if (Test-SameFile $target $source) { continue }
    if (Get-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue) { Backup-Conflict $target }
    New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
    New-Symlink $target $source
    Write-Host "linked: $inside"
}

# 4. Codex clients add machine-specific settings to config.toml as they run.
#    Seed a local copy on first install and leave existing configs in place.
$codexConfig = Join-Path $env:USERPROFILE ".codex\config.toml"
if (-not (Test-Path -LiteralPath $codexConfig)) {
    Copy-Item -LiteralPath (Join-Path $Repo "codex-config.toml") -Destination $codexConfig
    Write-Host "created: $codexConfig"
}

# 5. Claude skill glue: ~/.claude/skills holds a junction per skill in
#    ~/.agents/skills (junctions need no elevation). Missing ones are added;
#    glue whose skill is gone is dropped; anything else is left alone.
$agentSkills = Join-Path $env:USERPROFILE ".agents\skills"
$claudeSkills = Join-Path $env:USERPROFILE ".claude\skills"
New-Item -ItemType Directory -Force -Path $claudeSkills | Out-Null
foreach ($link in Get-ChildItem -LiteralPath $claudeSkills -Force) {
    $target = @($link.Target)[0]
    if ($link.LinkType -and $target -and $target.StartsWith($agentSkills, "OrdinalIgnoreCase") -and -not (Test-Path -LiteralPath $target)) {
        $link.Delete()
        Write-Host "pruned skill link: $($link.Name)"
    }
}
foreach ($skill in Get-ChildItem -LiteralPath $agentSkills -Directory -ErrorAction SilentlyContinue) {
    $link = Join-Path $claudeSkills $skill.Name
    if (Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue) { continue }
    New-Item -ItemType Junction -Path $link -Target $skill.FullName | Out-Null
    Write-Host "linked skill: $($skill.Name)"
}

# 6. Claude plugins from the tracked list. Installing writes enabledPlugins
#    through the linked settings.json into the repo; the tracked on/off state
#    wins, so put the file back if it changed.
if (Test-Command claude) {
    $settings = Join-Path $Repo "claude\.claude\settings.json"
    $before = [IO.File]::ReadAllBytes($settings)
    foreach ($line in Get-Content (Join-Path $Repo "claude-plugins.list")) {
        $plugin = $line.Trim()
        if (-not $plugin -or $plugin.StartsWith("#")) { continue }
        claude plugin install $plugin --scope user
        if ($LASTEXITCODE -ne 0) { Write-Warning "failed to install $plugin" }
    }
    $after = [IO.File]::ReadAllBytes($settings)
    if ([Convert]::ToBase64String($before) -ne [Convert]::ToBase64String($after)) {
        [IO.File]::WriteAllBytes($settings, $before)
        Write-Host "restored settings.json: plugin install had changed it"
    }
} else {
    Write-Host "note: claude CLI not found - skipping plugin install. Re-run after installing Claude Code to restore plugins."
}

# 7. Git identity lives in the untracked ~/.gitconfig.local. On first install it
#    is seeded from the [user] of the backed-up .gitconfig, so commits keep
#    their author.
$local = Join-Path $env:USERPROFILE ".gitconfig.local"
$previous = Get-ChildItem -LiteralPath $env:USERPROFILE -Filter ".gitconfig*.pre-stow" -Force |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($previous -and -not (Test-Path -LiteralPath $local)) {
    foreach ($key in "user.name", "user.email", "user.signingkey") {
        $value = git config --file $previous.FullName --get $key
        if ($value) { git config --file $local $key $value; Write-Host "moved $key to ~/.gitconfig.local" }
    }
}
if (-not (git config --global --includes user.email)) {
    Write-Host "note: no git identity set. Add one to ~/.gitconfig.local:"
    Write-Host '  git config --file ~/.gitconfig.local user.name "Your Name"'
    Write-Host '  git config --file ~/.gitconfig.local user.email you@example.com'
}
if (-not (git config --global --includes user.signingkey)) {
    Write-Host "note: commits are SSH-signed but no signing key is set:"
    Write-Host '  git config --file ~/.gitconfig.local user.signingkey ~/.ssh/id_ed25519.pub'
}

# 8. Pre-commit hook (lefthook.yml): refuses commits that add an absolute home
#    path, which would break the other machines.
if (Test-Command lefthook) {
    Push-Location $Repo
    try { lefthook install } finally { Pop-Location }
    if ($LASTEXITCODE -ne 0) { Write-Warning "lefthook install failed" }
}

Write-Host "done. Restart Claude Code to pick up its settings."
