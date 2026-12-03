@echo off
rem Claude's visual check: runs the game in Movie Maker mode and saves frames as PNG images.
rem Extra arguments (scene, frame count, game options) come from claude-view-args.txt if present.
cd /d "%~dp0"
set LOG=%~dp0claude-view.log
set GODOT_GUI=C:\Claude\Godot\Godot_v4.7.2-stable_win64.exe
set VIEWARGS=--quit-after 20
if exist claude-view-args.txt set /p VIEWARGS=<claude-view-args.txt
if exist claude-view rmdir /s /q claude-view
mkdir claude-view
echo === Claude view %date% %time% > "%LOG%"
echo ARGS: %VIEWARGS% >> "%LOG%"
"%GODOT_GUI%" --path . --write-movie claude-view\frame.png --fixed-fps 10 %VIEWARGS% >> "%LOG%" 2>&1
echo RESULT: EXIT %errorlevel% >> "%LOG%"
dir /b claude-view | find /c ".png" >> "%LOG%"
echo RESULT: DONE >> "%LOG%"
