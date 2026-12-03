@echo off
rem Claude's test session: update from the bundle, run tests, push if green, open the game.
cd /d "%~dp0"
set LOG=%~dp0claude-session.log
set GODOT=C:\Claude\Godot\Godot_v4.7.2-stable_win64_console.exe
set GODOT_GUI=C:\Claude\Godot\Godot_v4.7.2-stable_win64.exe
echo === Claude session %date% %time% > "%LOG%"

if exist spy-dungeon.bundle (
  git fetch .\spy-dungeon.bundle main >> "%LOG%" 2>&1
  rem Files the update adds may already exist untracked (Godot generates them); remove those copies first.
  powershell -NoProfile -Command "git diff --name-only --diff-filter=A HEAD FETCH_HEAD | ForEach-Object { if (Test-Path -LiteralPath $_) { Remove-Item -LiteralPath $_ } }" >> "%LOG%" 2>&1
  git merge --ff-only FETCH_HEAD >> "%LOG%" 2>&1
  if errorlevel 1 ( echo RESULT: MERGE FAILED >> "%LOG%" & goto end )
  del spy-dungeon.bundle
)
git log -1 --format=full >> "%LOG%"

echo --- import >> "%LOG%"
"%GODOT%" --headless --path . --import >> "%LOG%" 2>&1
echo --- tests >> "%LOG%"
"%GODOT%" --headless --path . -s addons/gut/gut_cmdln.gd >> "%LOG%" 2>&1
set TESTS=%errorlevel%
rem GUT skips scripts that fail to load and still exits 0, so treat any script error as a failure.
findstr /c:"SCRIPT ERROR" /c:"Parse Error" /c:"Failed to load script" "%LOG%" > nul
if not errorlevel 1 ( set TESTS=99& echo RESULT: SCRIPT ERRORS FOUND >> "%LOG%" )
echo RESULT: TESTS EXIT %TESTS% >> "%LOG%"
echo --- git status >> "%LOG%"
git status --short >> "%LOG%"

if "%TESTS%"=="0" (
  git push origin main >> "%LOG%" 2>&1
  call echo RESULT: PUSH EXIT %%errorlevel%% >> "%LOG%"
) else (
  echo RESULT: PUSH SKIPPED, TESTS FAILED >> "%LOG%"
)

start "" "%GODOT_GUI%" --path "%~dp0"
:end
echo RESULT: DONE >> "%LOG%"
