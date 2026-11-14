@echo off
chcp 65001 >nul
echo 正在掃描資料夾並更新冒險日誌網站內容...
powershell -ExecutionPolicy Bypass -File "%~dp0scripts\scan-content.ps1"
echo.
echo ========================================================
echo  更新完成！現在回到瀏覽器重新整理 index.html 即可看到最新內容。
echo  提示：如果瀏覽器畫面沒變，請按鍵盤 [Ctrl + F5] 強制刷新快取！
echo ========================================================
echo.
pause
