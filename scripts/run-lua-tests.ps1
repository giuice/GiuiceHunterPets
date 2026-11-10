# Runs every tests/*_test.lua from the repo root with a Lua 5.1 interpreter (Windows PowerShell 5.1).
# Usage: powershell -ExecutionPolicy Bypass -File scripts\run-lua-tests.ps1
# Exit code: 0 when all files pass, 1 when any fails, 2 when no Lua 5.1 interpreter is found.

$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$candidates = @('luajit', 'lua5.1', 'lua') + @(Join-Path $env:LOCALAPPDATA 'Programs\LuaJIT\bin\luajit.exe')
$lua = $null
foreach ($c in $candidates) {
    $cmd = Get-Command $c -ErrorAction SilentlyContinue
    if ($cmd -and (& $cmd.Source -e 'io.write(_VERSION)') -eq 'Lua 5.1') { $lua = $cmd.Source; break }
}
if (-not $lua) { Write-Host 'No Lua 5.1 interpreter found (tried luajit, lua5.1, lua). Install: winget install DEVCOM.LuaJIT'; exit 2 }
Write-Host "Interpreter: $lua"

Push-Location $root
$failed = 0
try {
    foreach ($test in Get-ChildItem (Join-Path $root 'tests') -Filter '*_test.lua' | Sort-Object Name) {
        $out = & $lua "tests/$($test.Name)" 2>&1
        if ($LASTEXITCODE -eq 0) { Write-Host "PASS  $($test.Name)" }
        else { $failed++; Write-Host "FAIL  $($test.Name)"; $out | ForEach-Object { Write-Host "      $_" } }
    }
} finally { Pop-Location }

if ($failed) { Write-Host "$failed test file(s) failed"; exit 1 }
Write-Host 'All Lua test files passed'
exit 0
