# 即時自動監聽腳本：只要資料夾內有任何檔案變更或存檔，0.2 秒內自動同步！
$root = Split-Path -Parent $PSScriptRoot
$contentDir = Join-Path $root "src\content"
$scanScript = Join-Path $PSScriptRoot "scan-content.ps1"

Write-Host "========================================================" -ForegroundColor Cyan
Write-Host " [即時自動同步服務已啟動]" -ForegroundColor Green
Write-Host " 正在監聽目錄: $contentDir" -ForegroundColor Yellow
Write-Host " 只要您在任何檔案按【儲存 (Ctrl+S)】或放入新圖片，" -ForegroundColor White
Write-Host " 系統就會在 0.2 秒內自動更新 index.html！" -ForegroundColor White
Write-Host " (您可以把這個黑底視窗最小化，讓它在背景運作)" -ForegroundColor DarkGray
Write-Host "========================================================" -ForegroundColor Cyan

# 立即先執行一次掃描
& powershell -ExecutionPolicy Bypass -File $scanScript

$watcher = New-Object System.IO.FileSystemWatcher
$watcher.Path = $contentDir
$watcher.IncludeSubdirectories = $true
$watcher.EnableRaisingEvents = $true
$watcher.NotifyFilter = [System.IO.NotifyFilters]::FileName -bor [System.IO.NotifyFilters]::LastWrite

$action = {
    param($source, $event)
    $name = $event.Name
    # 忽略 content-data.js 本身，避免無限迴圈
    if ($name -match "content-data\.js") { return }
    Start-Sleep -Milliseconds 300
    Write-Host "[偵測到變更: $name] 正在自動更新網站..." -ForegroundColor Yellow
    & powershell -ExecutionPolicy Bypass -File $scanScript
}

Register-ObjectEvent $watcher "Changed" -Action $action | Out-Null
Register-ObjectEvent $watcher "Created" -Action $action | Out-Null
Register-ObjectEvent $watcher "Renamed" -Action $action | Out-Null

try {
    while ($true) {
        Start-Sleep -Seconds 1
    }
} finally {
    $watcher.Dispose()
}
