@echo off
chcp 65001 >nul
title 冒險日誌 - 即時自動同步服務
echo 正在啟動即時自動同步服務...
powershell -ExecutionPolicy Bypass -File "%~dp0scripts\watch-content.ps1"
pause
