# Prepares this folder for Zed's "install dev extension" (Windows version of
# install.sh).
#
# Zed loads Tree-sitter grammars from a git commit. This script makes sure
# the grammar is committed in this repository, then writes the repository
# path and commit into extension.toml. Run it again after changing the
# grammar, then press Rebuild on the Abaqus entry in Zed's Extensions page.
#
#   powershell -ExecutionPolicy Bypass -File .\install.ps1
$ErrorActionPreference = 'Stop'

$root = $PSScriptRoot
Set-Location $root
if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw 'git is required' }

if (-not (Test-Path .git)) { git init -q -b main }

# Zed reads the grammar from the commit, so uncommitted grammar changes
# would be ignored. Commit the grammar folder if it has changed.
git add tree-sitter-abaqus
git rev-parse -q --verify HEAD *> $null
$hasHead = ($LASTEXITCODE -eq 0)
git diff --cached --quiet -- tree-sitter-abaqus
$changed = ($LASTEXITCODE -ne 0)
if (-not $hasHead -or $changed) {
  git commit -q -m 'Update Abaqus grammar' -- tree-sitter-abaqus
  Write-Host 'Committed changes in tree-sitter-abaqus/.'
}
$rev = (git rev-parse HEAD).Trim()

# file:///C:/path/to/folder
$url = 'file:///' + ($root -replace '\\', '/')

# Only touch the [grammars.abaqus] section: the top-level `repository` field
# (the extension's own URL, used by Zed's registry) must stay as it is.
$inGrammar = $false
$lines = Get-Content -LiteralPath extension.toml | ForEach-Object {
  if ($_ -match '^\[') { $inGrammar = ($_ -match '^\[grammars\.abaqus\]') }
  if ($inGrammar -and $_ -match '^repository = ') { "repository = `"$url`"" }
  elseif ($inGrammar -and $_ -match '^rev = ') { "rev = `"$rev`"" }
  else { $_ }
}
# UTF-8 without a byte order mark, with LF line endings, like the original.
[System.IO.File]::WriteAllText("$root\extension.toml", (($lines -join "`n") + "`n"), (New-Object System.Text.UTF8Encoding($false)))

Write-Host "Grammar commit: $rev"
Write-Host ''
Write-Host "In Zed: command palette -> 'zed: install dev extension' -> choose $root"
