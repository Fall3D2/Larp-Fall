@echo off
title Larp-Fall Launcher
powershell -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0bin\larp-fall-launcher.ps1"
if errorlevel 1 (
    echo.
    echo Erro ao abrir o Larp-Fall Launcher. Veja logs\launcher-erro.log. Pressione uma tecla para sair...
    pause >nul
)
