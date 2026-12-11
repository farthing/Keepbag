# Copies the addon into the game. Run it after every edit, then /reload in the game.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\install.ps1            # copy
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\install.ps1 -Remove    # take it out again
#
# It mirrors  <project>\Keepbag  to  <game>\Interface\AddOns\Keepbag, and the same for each of
# Keepbag's extra parts (0.11.0: Keepbag_JunkSeller, Keepbag_QuestJunk, addons of their own
# beside it). Files removed from the project are removed from the copy too. A brand-new addon
# folder, or a new file in one, needs a full restart of the game to be seen; after that
# /reload is enough. The saved data lives elsewhere (WTF\...) and is never touched.
#
# A copy, not a folder link: on this Windows build a link made without administrator rights is
# an "untrusted mount point" that some programs refuse to read through (as found for Keepnet).
param(
    [string]$AddOns = 'D:\Games\World of Warcraft\_forever_\Interface\AddOns',
    [switch]$Remove
)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
# (tests\run_tests.py and tools\release.py have the same list of parts)
$folders = @('Keepbag', 'Keepbag_JunkSeller', 'Keepbag_QuestJunk')

if (-not (Test-Path $AddOns)) { throw "AddOns folder not found: $AddOns" }

foreach ($name in $folders) {
    $source = Join-Path $root $name
    $target = Join-Path $AddOns $name
    $toc = "$name.toc"
    if (-not (Test-Path (Join-Path $source $toc))) { throw "Addon source not found: $source" }

    if (Test-Path $target) {
        $item = Get-Item $target -Force
        if ($item.LinkType) { throw "$target is a link. Remove it by hand first." }
        if ((Get-ChildItem $target -Force | Measure-Object).Count -gt 0 -and
            -not (Test-Path (Join-Path $target $toc))) {
            # Mirroring deletes what isn't in the project, so only ever mirror onto our own copy
            throw "$target exists and is not a copy of $name. Move it away first."
        }
    }

    if ($Remove) {
        if (Test-Path $target) {
            Remove-Item $target -Recurse -Force -Confirm:$false
            Write-Output "Removed $target"
        }
        continue
    }

    robocopy $source $target /MIR /NJH /NJS /NDL /NP /NFL | Out-Null
    # robocopy: 0 to 7 are success, 8 and up are errors
    if ($LASTEXITCODE -ge 8) { throw "robocopy failed with code $LASTEXITCODE" }
    $count = (Get-ChildItem $target -Recurse -File | Measure-Object).Count
    Write-Output "Copied $count files to $target"
}
exit 0
