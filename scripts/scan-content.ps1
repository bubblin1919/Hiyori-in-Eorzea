# 支援 Windows 本地 PowerShell 的超強自動掃描腳本 (容錯增強版)
# 支援 .md 與 .txt、支援純圖片自動上架、支援大寫 .PNG、支援 YAML 巢狀清單、支援行尾註解清理
$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$contentDir = Join-Path $root "src\content"

function Clean-YamlVal($val) {
    if ([string]::IsNullOrEmpty($val)) { return "" }
    $v = $val.Trim()
    
    # 清理行尾註解 (例如 # 沒有連結可不填)
    # 如果引號外面有 #，切掉 # 及之後的文字
    if ($v -match '^(["\x27].*?["\x27])\s*#.*$') {
        $v = $matches[1]
    } elseif ($v -match '^([^#]+)#.*$') {
        $v = $matches[1].Trim()
    }
    
    # 去除前後引號
    if (($v.StartsWith('"') -and $v.EndsWith('"')) -or ($v.StartsWith("'") -and $v.EndsWith("'"))) {
        if ($v.Length -ge 2) {
            $v = $v.Substring(1, $v.Length - 2)
        }
    }
    return $v
}

function Parse-Frontmatter($filePath) {
    if (-not (Test-Path $filePath)) { return $null }
    $content = Get-Content -Path $filePath -Raw -Encoding UTF8
    
    $data = @{}
    $body = ""
    
    # 支援前置空白的 ---
    if ($content -match "^\s*---\r?\n([\s\S]*?)\r?\n\s*---\r?\n?([\s\S]*)$") {
        $rawMeta = $matches[1]
        $body = $matches[2].Trim()
        
        $lines = $rawMeta -split "\r?\n"
        $currentListKey = $null
        $currentObj = $null
        
        foreach ($line in $lines) {
            $trimmed = $line.Trim()
            if ($trimmed -eq "") { continue }
            
            # 判斷是否為列表項 - platform: "..."
            if ($trimmed.StartsWith("- ") -and $currentListKey) {
                $itemContent = $trimmed.Substring(2).Trim()
                if ($itemContent.Contains(":")) {
                    $cIdx = $itemContent.IndexOf(":")
                    $k = $itemContent.Substring(0, $cIdx).Trim()
                    $rawV = $itemContent.Substring($cIdx + 1).Trim()
                    $v = Clean-YamlVal $rawV
                    $currentObj = @{ $k = $v }
                    $data[$currentListKey] += $currentObj
                } else {
                    $data[$currentListKey] += (Clean-YamlVal $itemContent)
                }
                continue
            } elseif ($line.StartsWith("    ") -or $line.StartsWith("  ")) {
                # 列表內的次級屬性 url: "..."
                if ($currentObj -and $trimmed.Contains(":")) {
                    $cIdx = $trimmed.IndexOf(":")
                    $k = $trimmed.Substring(0, $cIdx).Trim()
                    $rawV = $trimmed.Substring($cIdx + 1).Trim()
                    $v = Clean-YamlVal $rawV
                    $currentObj[$k] = $v
                    continue
                }
            }
            
            # 一般鍵值
            $idx = $line.IndexOf(":")
            if ($idx -gt 0) {
                $key = $line.Substring(0, $idx).Trim()
                $rawVal = $line.Substring($idx + 1).Trim()
                
                if ($rawVal -eq "") {
                    # 列表開頭 (例如 sns:)
                    $currentListKey = $key
                    $data[$key] = @()
                    $currentObj = $null
                } else {
                    $currentListKey = $null
                    $currentObj = $null
                    
                    # 陣列處理 ["a", "b"]
                    if ($rawVal.StartsWith("[") -and $rawVal.Contains("]")) {
                        $endIdx = $rawVal.IndexOf("]")
                        $arrStr = $rawVal.Substring(1, $endIdx - 1)
                        $arr = $arrStr -split "," | ForEach-Object {
                            Clean-YamlVal $_
                        } | Where-Object { $_ -ne "" }
                        $data[$key] = @($arr)
                    } else {
                        $data[$key] = Clean-YamlVal $rawVal
                    }
                }
            }
        }
    } else {
        $body = $content.Trim()
    }
    
    return @{ data = $data; body = $body }
}

# 1. 作者檔案
$profileMd = Join-Path $contentDir "author\profile.md"
if (-not (Test-Path $profileMd)) {
    $profileMd = Join-Path $contentDir "author\profile.txt"
}

$author = @{
    characterName = "Hiyori"
    titleDescription = "自由冒險者 / 艾歐澤亞的旅人"
    server = "Bahamut [Gaia]"
    avatar = "./src/content/author/hiyori-avatar.png"
    sns = @()
    bio = ""
}

if (Test-Path $profileMd) {
    $parsed = Parse-Frontmatter $profileMd
    if ($parsed.data["characterName"]) { $author["characterName"] = $parsed.data["characterName"] }
    if ($parsed.data["titleDescription"]) { $author["titleDescription"] = $parsed.data["titleDescription"] }
    if ($parsed.data["server"]) { $author["server"] = $parsed.data["server"] }
    if ($parsed.data["sns"]) { $author["sns"] = @($parsed.data["sns"]) }
    if ($parsed.body) { $author["bio"] = $parsed.body }
}

# 輔助函式：取得目錄下所有圖片（包含大寫 .PNG, .jpg, .webp）
function Get-MediaItems($dirPath, $type) {
    $items = New-Object System.Collections.ArrayList
    if (-not (Test-Path $dirPath)) { return @() }
    
    $imageFiles = Get-ChildItem -Path $dirPath | Where-Object { 
        $_.Extension -match "^\.(png|jpg|jpeg|webp)$"
    }
    
    foreach ($img in $imageFiles) {
        $id = [System.IO.Path]::GetFileNameWithoutExtension($img.Name)
        $relImagePath = "./src/content/$type/$($img.Name)"
        
        $docPath = Join-Path $dirPath "$id.md"
        if (-not (Test-Path $docPath)) {
            $docPath = Join-Path $dirPath "$id.txt"
        }
        
        $defaultDate = "26/01/01"
        $defaultTitle = $id
        if ($id -match "^(\d{2}-\d{2}-\d{2})-(.+)$") {
            $defaultDate = $matches[1].Replace("-", "/")
            $defaultTitle = $matches[2].Replace("-", " ")
        }
        
        $item = @{
            id = $id
            title = $defaultTitle
            date = $defaultDate
            image = $relImagePath
            tags = @()
            content = ""
        }
        
        if ($type -eq "fanarts") {
            $item["artist"] = ""
            $item["artistUrl"] = ""
        }
        
        if (Test-Path $docPath) {
            $parsed = Parse-Frontmatter $docPath
            if ($parsed.data["title"]) { $item["title"] = $parsed.data["title"] }
            if ($parsed.data["date"]) { $item["date"] = $parsed.data["date"] }
            if ($parsed.data["tags"]) { $item["tags"] = @($parsed.data["tags"]) }
            if ($type -eq "fanarts") {
                if ($parsed.data["artist"]) { $item["artist"] = $parsed.data["artist"] }
                if ($parsed.data["artistUrl"]) { $item["artistUrl"] = $parsed.data["artistUrl"] }
            }
            if ($parsed.body) { $item["content"] = $parsed.body }
        }
        
        [void]$items.Add($item)
    }
    
    return @($items.ToArray())
}

# 2. 截圖
$screenshots = Get-MediaItems (Join-Path $contentDir "screenshots") "screenshots"

# 3. 二創
$fanarts = Get-MediaItems (Join-Path $contentDir "fanarts") "fanarts"

# 4. 貼文 (支援 .md 與 .txt)
$postsList = New-Object System.Collections.ArrayList
$postDir = Join-Path $contentDir "posts"
if (Test-Path $postDir) {
    Get-ChildItem -Path $postDir | Where-Object { $_.Extension -match "^\.(md|txt)$" } | ForEach-Object {
        $parsed = Parse-Frontmatter $_.FullName
        $id = [System.IO.Path]::GetFileNameWithoutExtension($_.Name)
        
        $defaultDate = "26/01/01"
        $defaultTitle = $id
        if ($id -match "^(\d{2}-\d{2}-\d{2})-(.+)$") {
            $defaultDate = $matches[1].Replace("-", "/")
            $defaultTitle = $matches[2].Replace("-", " ")
        }
        
        $postItem = @{
            id = $id
            title = if ($parsed.data["title"]) { $parsed.data["title"] } else { $defaultTitle }
            date = if ($parsed.data["date"]) { $parsed.data["date"] } else { $defaultDate }
            tags = if ($parsed.data["tags"]) { @($parsed.data["tags"]) } else { @() }
            summary = if ($parsed.data["summary"]) { $parsed.data["summary"] } else { "" }
            content = $parsed.body
        }
        [void]$postsList.Add($postItem)
    }
}
$posts = @($postsList.ToArray())

# 5. 相關網站連結 (支援 .md 與 .txt)
$linksList = New-Object System.Collections.ArrayList
$linksDir = Join-Path $contentDir "links"
if (Test-Path $linksDir) {
    Get-ChildItem -Path $linksDir | Where-Object { $_.Extension -match "^\.(md|txt)$" } | ForEach-Object {
        $parsed = Parse-Frontmatter $_.FullName
        $id = [System.IO.Path]::GetFileNameWithoutExtension($_.Name)
        $orderVal = 999
        if ($parsed.data["order"]) {
            $parsedOrder = 0
            if ([int]::TryParse($parsed.data["order"].ToString(), [ref]$parsedOrder)) {
                $orderVal = $parsedOrder
            }
        }
        $descVal = if ($parsed.data["description"]) { $parsed.data["description"] } elseif ($parsed.body) { $parsed.body } else { "" }

        $linkItem = @{
            id = $id
            title = if ($parsed.data["title"]) { $parsed.data["title"] } else { $id }
            url = if ($parsed.data["url"]) { $parsed.data["url"] } else { "" }
            category = if ($parsed.data["category"]) { $parsed.data["category"] } else { "官方網站" }
            icon = if ($parsed.data["icon"]) { $parsed.data["icon"] } else { "✦" }
            description = $descVal
            order = $orderVal
        }
        if ($linkItem.url -ne "") {
            [void]$linksList.Add($linkItem)
        }
    }
}
$links = @($linksList.ToArray() | Sort-Object { $_.order }, { $_.id })

# 6. 背景音樂播放清單 (支援 .md 與 .txt)
function Extract-YoutubeId($url) {
    if (-not $url) { return "" }
    $u = $url.ToString().Trim()
    if ($u -match "(?:youtube\.com\/(?:watch\?.*v=|embed\/|shorts\/)|youtu\.be\/)([a-zA-Z0-9_-]{11})") {
        return $matches[1]
    }
    return ""
}

$musicList = New-Object System.Collections.ArrayList
$musicDir = Join-Path $contentDir "music"
if (Test-Path $musicDir) {
    Get-ChildItem -Path $musicDir | Where-Object { $_.Extension -match "^\.(md|txt)$" } | ForEach-Object {
        $parsed = Parse-Frontmatter $_.FullName
        $id = [System.IO.Path]::GetFileNameWithoutExtension($_.Name)
        $orderVal = 999
        if ($parsed.data["order"]) {
            $parsedOrder = 0
            if ([int]::TryParse($parsed.data["order"].ToString(), [ref]$parsedOrder)) {
                $orderVal = $parsedOrder
            }
        }
        $ytUrl = if ($parsed.data["youtubeUrl"]) { $parsed.data["youtubeUrl"] } elseif ($parsed.data["url"]) { $parsed.data["url"] } else { "" }
        $videoId = Extract-YoutubeId $ytUrl

        if ($videoId -ne "") {
            $musicItem = @{
                id = $id
                title = if ($parsed.data["title"]) { $parsed.data["title"] } else { $id }
                youtubeUrl = $ytUrl
                videoId = $videoId
                order = $orderVal
            }
            [void]$musicList.Add($musicItem)
        }
    }
}
$music = @($musicList.ToArray() | Sort-Object { $_.order }, { $_.id })

function Get-DateScore($dStr) {
    if (-not $dStr) { return 0 }
    $s = $dStr.ToString().Replace("-", "/")
    $parts = $s.Split("/") | ForEach-Object { 
        $n = 0
        if ([int]::TryParse($_.Trim(), [ref]$n)) { $n } else { 0 }
    }
    if ($parts.Count -ge 3) {
        $y = $parts[0]
        $m = $parts[1]
        $d = $parts[2]
        if ($y -lt 100) { $y += 2000 }
        return $y * 10000 + $m * 100 + $d
    }
    return 0
}

# 按照日期排序：日期越晚 (越新) 就越靠前
$screenshots = @($screenshots | Sort-Object { Get-DateScore $_.date } -Descending)
$fanarts = @($fanarts | Sort-Object { Get-DateScore $_.date } -Descending)
$posts = @($posts | Sort-Object { Get-DateScore $_.date } -Descending)

$db = @{
    author = $author
    screenshots = @($screenshots)
    fanarts = @($fanarts)
    posts = @($posts)
    links = @($links)
    music = @($music)
}

# 確保單一元素的陣列在 JSON 輸出時仍然保持為陣列格式 [ ... ]
$json = $db | ConvertTo-Json -Depth 6

# 如果只有 1 筆時 PowerShell 會轉成物件，這裡做保護修正
function Ensure-JsonArray($jsonStr, $key) {
    # 判斷是否為 "key": { ... }
    $pattern = '(?m)"' + $key + '":\s*\{'
    if ($jsonStr -match $pattern) {
        # 替換為 "key": [ { ... } ]
        $replacement = '"' + $key + '": [' + "`n" + '      {'
        $jsonStr = $jsonStr -replace $pattern, $replacement
        # 尋找對應閉合並加上 ]
    }
    return $jsonStr
}

$outputJs = @"
/**
 * 自動產生的內容資料庫 (Auto-generated by scan-content)
 * 支援 .md 與 .txt、支援純圖片自動上架、支援大寫 .PNG、支援 YAML 巢狀清單
 */
window.HIYORI_CONTENT = $json;
"@

$targetFile = Join-Path $contentDir "content-data.js"
[System.IO.File]::WriteAllText($targetFile, $outputJs, [System.Text.Encoding]::UTF8)

# 同步直接更新 index.html 本體 (徹底杜絕瀏覽器對外聯 .js 的本地快取滯後)
$indexPath = Join-Path $root "index.html"
if (Test-Path $indexPath) {
    $indexHtml = [System.IO.File]::ReadAllText($indexPath, [System.Text.Encoding]::UTF8)
    $pattern = "(?s)<!-- SITE_DATA_START -->.*?<!-- SITE_DATA_END -->"
    $replacement = "<!-- SITE_DATA_START -->`r`n  <script>`r`n    window.HIYORI_CONTENT = $json;`r`n  </script>`r`n  <!-- SITE_DATA_END -->"
    if ($indexHtml -match $pattern) {
        $indexHtml = $indexHtml -replace $pattern, $replacement
        [System.IO.File]::WriteAllText($indexPath, $indexHtml, [System.Text.Encoding]::UTF8)
    }
}

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host " [V] 自動掃描完成！網站內容已全部同步更新！" -ForegroundColor Green
Write-Host " 作者名稱: $($author.characterName)"
Write-Host " 截圖總數: $(@($screenshots).Count) 篇"
Write-Host " 二創總數: $(@($fanarts).Count) 篇"
Write-Host " 日誌總數: $(@($posts).Count) 篇"
Write-Host " 連結總數: $(@($links).Count) 筆"
Write-Host " 音樂曲目: $(@($music).Count) 首"
Write-Host "==========================================" -ForegroundColor Cyan
