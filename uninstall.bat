@echo off
setlocal EnableExtensions
cd /d "%~dp0"
title Cinnamoroll Cursor - Uninstall

echo.
echo  ============================================
echo   Cinnamoroll Cursors  ^|  Uninstall
echo  ============================================
echo.
echo   This puts the normal Windows pointer back.
echo.
choice /c YN /n /m "  Continue? [Y/N] "
if errorlevel 2 exit /b 0

echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0restore-cursor.ps1"
if errorlevel 1 goto failed

echo.
echo   Finished. Move the mouse around and the normal pointer is back.
echo.
pause
exit /b 0

:failed
echo.
echo   Something went wrong. Please check the message above.
echo.
pause
exit /b 1
