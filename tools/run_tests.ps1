# Runs the GUT test suite headless and writes test_results.xml in the project root.
# Usage (from the project folder):  .\tools\run_tests.ps1
param(
    [string]$Godot = "C:\Claude\Godot\Godot_v4.7.2-stable_win64_console.exe"
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path $Godot)) { Write-Error "Godot not found at $Godot"; exit 2 }

# Import first so class names and resources are registered.
& $Godot --headless --path $root --import 2>&1 | Out-Null

Remove-Item -ErrorAction SilentlyContinue (Join-Path $root "test_results.xml")
& $Godot --headless --path $root -s addons/gut/gut_cmdln.gd 2>&1 | Tee-Object -FilePath (Join-Path $root "test_output.log")
$code = $LASTEXITCODE
Write-Host "GUT exit code: $code"
exit $code
