@echo off
setlocal EnableExtensions
cd /d "%~dp0"
title Cinnamoroll Cursor - Install

echo.
echo  ============================================
echo   Cinnamoroll Cursors  ^|  Install
echo  ============================================
echo.
echo   Choose the pointer size:
echo.
echo     [1] Standard    32 px  (Windows default size)
echo     [2] Large       64 px  (like the preview picture)
echo     [3] Extra large 96 px
echo.
set "SIZE=2"
set /p "SIZE=  Press 1, 2 or 3 and Enter  [default: 2]: "
if "%SIZE%"=="" set "SIZE=2"

if "%SIZE%"=="1" set "ACC=1"
if "%SIZE%"=="2" set "ACC=5"
if "%SIZE%"=="3" set "ACC=9"
if not defined ACC set "ACC=5"

echo.
echo   Installing (size %ACC% of 15) ...
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0apply-cursor.ps1" -Scale %ACC%
if errorlevel 1 goto failed

echo.
echo   Finished. Move the mouse around to see the new Cinnamoroll pointer.
echo   Run uninstall.bat to go back to the normal Windows pointer.
echo.
pause
exit /b 0

:failed
echo.
echo   Something went wrong. Please check the message above.
echo.
pause
exit /b 1
