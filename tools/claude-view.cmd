@echo off
rem Claude's visual check: runs the game for a moment and saves frames as PNG images.
cd /d "%~dp0"
set LOG=%~dp0claude-view.log
set GODOT_GUI=C:\Claude\Godot\Godot_v4.7.2-stable_win64.exe
if exist claude-view rmdir /s /q claude-view
mkdir claude-view
echo === Claude view %date% %time% > "%LOG%"
"%GODOT_GUI%" --path . --write-movie claude-view\frame.png --fixed-fps 10 --quit-after 20 >> "%LOG%" 2>&1
echo RESULT: EXIT %errorlevel% >> "%LOG%"
dir /b claude-view >> "%LOG%"
echo RESULT: DONE >> "%LOG%"
