# Mirrors only the addon's runtime files into a WoW AddOns folder (Windows PowerShell 5.1).
# Usage: powershell -ExecutionPolicy Bypass -File scripts\stage-addon.ps1 [-AddOnsDir <AddOns-dir-or-addon-dir>]
param([string]$AddOnsDir = 'E:\Games\World of Warcraft\_retail_\Interface\AddOns')

$ErrorActionPreference = 'Stop'
$AddonName = 'GiuiceHunterPets'

try {
    $src = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path.TrimEnd('\')
    $dest = $AddOnsDir.TrimEnd('\', '/')
    if ((Split-Path $dest -Leaf) -ne $AddonName) { $dest = Join-Path $dest $AddonName }

    if ([IO.Path]::GetFullPath($dest).TrimEnd('\') -eq $src) { throw "Destination is the repository itself: $dest" }
    if ((Test-Path $dest) -and -not (Test-Path (Join-Path $dest "$AddonName.toc")) -and (Get-ChildItem -Force $dest | Select-Object -First 1)) {
        throw "Destination exists, is not empty and is not a $AddonName addon folder: $dest"
    }

    # Runtime file set (relative paths): TOC, icon, root files listed in the TOC, locales/, icons/, Libs/.
    $tocPaths = Get-Content (Join-Path $src "$AddonName.toc") | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') }
    $files = @("$AddonName.toc", 'huntericon.blp') + @($tocPaths | Where-Object { $_ -notmatch '\\' })
    foreach ($dir in 'locales', 'icons', 'Libs') {
        $files += Get-ChildItem -Recurse -File (Join-Path $src $dir) | ForEach-Object { $_.FullName.Substring($src.Length + 1) } | Where-Object {
            $_ -notmatch '\.psd$' -and -not ($_ -like 'Libs\*' -and ($_ -match '\\tests\\' -or $_ -match '\.(md|txt|toc)$'))
        }
    }
    $missing = @($tocPaths | Where-Object { $files -cnotcontains $_ -or -not (Test-Path -LiteralPath (Join-Path $src $_)) })
    if ($missing.Count) { throw "TOC paths not found in the runtime set: $($missing -join ', ')" }

    # Copy new or changed files (also re-creates files whose name case differs).
    $copied = 0
    foreach ($rel in $files) {
        $s = Get-Item -LiteralPath (Join-Path $src $rel)
        $t = Join-Path $dest $rel
        $d = Get-Item -LiteralPath $t -ErrorAction SilentlyContinue
        if ($d -and (Split-Path ([IO.Directory]::GetFiles($d.DirectoryName, $d.Name)[0]) -Leaf) -cne (Split-Path $t -Leaf)) {
            Remove-Item -LiteralPath $t -Force; $d = $null
        }
        if (-not $d -or $d.Length -ne $s.Length -or [Math]::Abs(($d.LastWriteTimeUtc - $s.LastWriteTimeUtc).TotalSeconds) -gt 2) {
            New-Item -ItemType Directory -Force (Split-Path $t) | Out-Null
            Copy-Item -LiteralPath $s.FullName -Destination $t -Force
            $copied++
        }
    }

    # Remove stale files and then empty directories from the destination.
    $removed = 0
    Get-ChildItem -Recurse -File -Force $dest | ForEach-Object {
        if ($files -notcontains $_.FullName.Substring($dest.Length + 1)) { Remove-Item -LiteralPath $_.FullName -Force; $removed++ }
    }
    Get-ChildItem -Recurse -Directory -Force $dest | Sort-Object { $_.FullName.Length } -Descending |
        Where-Object { -not (Get-ChildItem -Force -LiteralPath $_.FullName) } | ForEach-Object { Remove-Item -LiteralPath $_.FullName -Force }

    Write-Output "Synced $AddonName to $dest ($($files.Count) runtime files, $copied copied, $removed removed)"
    exit 0
}
catch {
    Write-Error "stage-addon failed: $_" -ErrorAction Continue
    exit 1
}
