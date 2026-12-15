# AGENTS.md - 個人遊戲日誌網站開發規範

本文件為「個人遊戲日誌（Hiyori in Eorzea）」網站之核心開發與維護規範。所有接手的 Agent 與協作者均須嚴格遵守本文件中所定義的架構、格式與防護限制。

---

## 1. 專案目的 (Project Purpose)
建立一個專屬於個人的遊戲冒險紀錄日誌網站，部署於 GitHub Pages。
網站核心包含以下功能面向：
- **遊戲截圖展示**：以瀑布流（Masonry）原始比例展示高清遊戲截圖，點擊可透過燈箱（Lightbox）放大細賞。
- **日誌貼文閱讀**：以整齊的「標題方塊／卡片」形式羅列心得貼文，點擊後展開閱讀完整文章，無需防劇透隱藏。
- **二創作品畫廊**：專屬收錄委託與繪製之作品，每張作品均明確標示「繪師名稱」及可選的作者連結。
- **作者個人檔案**：提供獨立的個人資訊卡，附帶角色立繪/照片、角色名稱、自介正文與 SNS 社群連結，隨時可自由編輯。
- **內容搜尋功能**：提供站內標題與標籤（Tags）快速搜尋過濾。
- **底部相關網站連結**：始終顯示於頁尾上方，以簡約燙金銘牌風格按分類（「官方網站」、「非官方工具網站」或自訂分類）展示外部網站連結，支援單一銘牌簡短說明與另開新分頁。
- **背景音樂清單播放器**：置於頂部右上角日／夜切換鈕旁，串接 YouTube 音訊播放可編輯歌單（`src/content/music/`），支援首次點擊頁面啟動、隨時暫停、顯示目前曲目歌名及下拉切換清單。
- **蠟封印章多表情回應**：全站畫廊作品（截圖與二創）及日誌貼文（卡片底部與彈窗底部）均支援 5 種蠟封印章回應（♥ 喜歡、✨ 帥氣、👏 讚嘆、😭 感動、🌸 療癒），免登入即可跨訪客累計，每人每種表情限按 1 次（可收回），點擊由灰變金並僅針對點擊印章觸發跳動動畫。
- **全面版權防護**：全站強制實施反 AI 訓練、反文字複製與反圖片右鍵下載機制。

---

## 2. 運作方式 (Architecture & Operations)
- **核心架構**：採用 **Astro** 靜態網站生成器（SSG），追求極速載入與零非必要 JavaScript。
- **內容管理**：使用 Astro 內建的 **Content Collections（內容集合）** 搭配 TypeScript Zod Schema 進行欄位型別驗證。
- **部署管線**：透過 **GitHub Actions** 自動化建置工作流程（Workflow），當推動代碼至 `main` 分支時自動打包並發布至 GitHub Pages。
- **檢索機制**：純前端靜態索引（如 Pagefind 或輕量本地 JSON 搜尋模組），無須後端資料庫。

---

## 3. 技術限制與防護規範 (Technical Constraints & Protections)

### 3.1 部署環境限制
- 產出物必須為純靜態 HTML/CSS/Client-side JS，完全相容於 GitHub Pages。
- 不可依賴任何伺服器端執行環境（如 Node.js 執行階段伺服器、SSR 伺服端渲染或外部動態資料庫）。

### 3.2 圖片格式與處理
- 圖片以 **PNG 格式** 為主，保持原創畫面細節與色彩。
- 所有瀑布流排版必須依照**圖片原始比例尺寸**自適應渲染，嚴禁強制裁切成等高或等寬正方形。

### 3.3 防 AI 爬蟲訓練 (Anti-AI Scraping)
- **robots.txt 封鎖**：於 `public/robots.txt` 嚴格拒絕各大 AI 訓練爬蟲：
  - `User-agent: GPTBot`、`ChatGPT-User`、`CCBot`、`Google-Extended`、`ClaudeBot`、`AnthropicAI`、`Bytespider`、`Diffbot`、`PerplexityBot` 等均設為 `Disallow: /`。
- **HTML Meta 防護宣告**：在全域 `<head>` 標籤中強制置入：
  - `<meta name="robots" content="noai, noimageai">`
  - `<meta name="tdm-reservation" content="1">`（歐盟文字與資料探勘保留宣告）

### 3.4 防盜圖與防複製 (Anti-Copy & Download Protection)
- **文字複製阻斷**：全站正文、標題、自介等所有文字區塊套用 CSS `user-select: none; -webkit-user-select: none;`，禁止訪客選取與複製。
- **滑鼠右鍵與拖曳禁用**：
  - 全域監聽並阻斷 `contextmenu`（右鍵選單）與 `dragstart`（滑鼠拖曳圖片）。
  - 阻斷常規鍵盤快捷鍵（如 `Ctrl+C`、`Cmd+C`、`Ctrl+U`、`Ctrl+S`）。
- **圖片保護遮罩層**：
  - 瀑布流卡片、燈箱放大圖、個人檔案立繪上方均強制疊加一層透明保護遮罩層（Transparent Overlay），阻止任何常規右鍵「另存圖片」操作。

---

## 4. 檔案結構與命名規範 (File Structure & Naming)

```
/
├── .github/
│   └── workflows/
│       └── deploy.yml             # GitHub Pages 自動部署腳本
├── public/
│   ├── robots.txt                 # 防 AI 爬蟲設定檔
│   ├── favicon.png
│   └── assets/                    # 共用靜態材質（如羊皮紙底紋、裝飾邊框等）
├── src/
│   ├── content/                   # 內容資料庫 (Content Collections)
│   │   ├── config.ts              # 內容欄位結構定義 (Zod Schema)
│   │   ├── author/                # 個人檔案資料夾
│   │   │   ├── profile.md         # 作者個人自介與設定
│   │   │   └── hiyori-avatar.png  # 作者立繪／頭像
│   │   ├── screenshots/           # 遊戲截圖內容庫 (.md + .png)
│   │   ├── posts/                 # 日誌貼文內容庫 (.md)
│   │   ├── fanarts/               # 二創作品內容庫 (.md + .png)
│   │   ├── links/                 # 底部相關網站連結庫 (.md / .txt)
│   │   └── music/                 # 背景音樂 YouTube 歌單 (.md / .txt)
│   ├── components/                # UI 組件庫
│   │   ├── AuthorProfile.astro    # 個人檔案卡片（含立繪與防護層）
│   │   ├── MasonryGallery.astro   # 瀑布流畫廊（依原圖比例渲染）
│   │   ├── Lightbox.astro         # 圖片點擊放大燈箱（附透明防護層）
│   │   ├── PostTileGrid.astro     # 貼文標題方塊網格
│   │   ├── SearchModal.astro      # 站內標題與標籤搜尋框
│   │   └── SecurityGuard.astro    # 全站防複製、防右鍵、防拖曳保護層
│   ├── layouts/
│   │   └── BaseLayout.astro       # 基礎版型（含防 AI meta、全域樣式注入）
│   ├── styles/
│   │   ├── theme.css              # 【視覺主題變數】（配色、材質底圖、邊框）
│   │   └── global.css             # 全域重置樣式與基礎字型設定
│   └── pages/
│       ├── index.astro            # 首頁（個人檔案卡 + 最新動態）
│       ├── gallery.astro          # 畫廊專頁（截圖與二創切換/標籤篩選）
│       ├── posts/
│       │   ├── index.astro        # 貼文總覽列表
│       │   └── [...slug].astro    # 貼文詳細內文頁
│       └── 404.astro              # 404 頁面
├── astro.config.mjs
├── package.json
├── tsconfig.json
└── AGENTS.md
```

### 檔案命名規則
- **文章與資料檔**：一律使用英文小寫與連字號（kebab-case），並建議以日期作為前綴，例如：`26-11-14-ishgard-sunrise.md`。
- **圖片命名**：與對應內容檔同名或具有明確意義，例如：`26-11-14-ishgard-sunrise.png`。

---

## 5. 新增圖片、貼文與個人檔案的固定格式 (Content Formats)

### (A) 遊戲截圖 (`src/content/screenshots/`)
每筆截圖由一個 `.md` 檔案與對應的 `.png` 圖片組成：
```markdown
---
title: "在伊修加德迎來拂曉"
date: "26/11/14"
image: "./26-11-14-ishgard-sunrise.png"
tags: ["FFXIV", "伊修加德", "風景"]
---
（選填：如果對這張照片有任何想補充的文字，可寫在下方，沒有則留空）
```

### (B) 二創作品 (`src/content/fanarts/`)
必須明確附上畫師資訊：
```markdown
---
title: "夏夜祭典的冒險者"
date: "26/08/15"
image: "./26-08-15-summer-art.png"
artist: "畫師暱稱"
artistUrl: "https://twitter.com/example"   # 選填，若有社群連結可附上
tags: ["二創", "委託", "插畫"]
---
```

### (C) 日誌貼文 (`src/content/posts/`)
展示為標題方塊，點擊方塊跳轉閱讀全文：
```markdown
---
title: "通關絕本的心得與隊友感謝回顧"
date: "26/09/01"
tags: ["心得", "高難副本", "冒險回憶"]
summary: "記錄下長達兩個月的開荒歷程與這份難能可貴的成果。"
---
這裡是正文內容。支援完整 Markdown 語法（段落、粗體、清單、引用句等）。
```

### (D) 作者個人檔案 (`src/content/author/profile.md`)
可隨時開啟編輯個人檔案資料與更換立繪：
```markdown
---
characterName: "Hiyori"
titleDescription: "自由冒險者 / 艾歐澤亞的旅人"
server: "Bahamut [Gaia]"
avatar: "./hiyori-avatar.png"
sns:
  - platform: "Twitter / X"
    url: "https://x.com/your_account"
  - platform: "Lodestone"
    url: "https://na.finalfantasyxiv.com/lodestone/character/..."
---
這裡是個人自我介紹正文。
可以隨時在這裡更新近況、分享自己的職業、喜好或是想對訪客說的話。
支援 Markdown 格式排版。
```

### (E) 相關網站連結 (`src/content/links/`)
可隨時新增、修改底部相關網站連結與分類（如「官方網站」、「非官方工具網站」）：
```markdown
---
title: "FFXIV 繁體中文版官網"
url: "https://www.ffxiv.com.tw/web/"
category: "官方網站"
icon: "🌐"
description: "最新活動公告、版本資訊與官網首頁"   # 選填，顯示於銘牌標題下方
order: 1
---
```

### (F) 背景音樂清單 (`src/content/music/`)
可隨時新增、修改右上角 YouTube 背景音樂播放清單：
```markdown
---
title: "Sky Unsundered (Elpis)"
youtubeUrl: "https://www.youtube.com/watch?v=aL1WGXQduho"
order: 1
---
```

---

## 6. 視覺風格 (Visual Style)

- **核心基調**：RPG 冒險手帳／典雅羊皮紙風格（日間預設）＋ 暗夜星空冷調護眼風格（深夜模式）。
- **日／夜雙模式切換原則**：
  - 初次進入網站一律預設顯示「羊皮紙日間模式」。
  - 於網頁最頂部右上角提供日／夜切換按鈕，點擊後可切換為「暗夜星空深夜模式」（`html[data-theme="dark"]`）並透過 `localStorage` 記憶訪客個人偏好，不自動跟隨系統覆寫預設羊皮紙體驗。
- **色彩規劃（統一於 `src/styles/theme.css` 定義 CSS 變數）**：
  - **日間羊皮紙（`:root`）**：`--bg-parchment: #f6efe0;`、`--text-ink: #2b2118;`、`--text-muted: #6e5d4f;`、`--accent-gold: #b3832d;`、`--border-leather: #5c4033;`
  - **深夜星空（`html[data-theme="dark"]`）**：`--bg-parchment: #111623;`、`--bg-parchment-card: #1a2033;`、`--text-ink: #e8edf7;`、`--text-muted: #a6b2c9;`、`--accent-gold: #d9aa4b;`、`--border-leather: #3a4666;`
- **組件排版規範**：
  - **排序規則**：全站所有畫廊作品（截圖與二創）與日誌貼文，一律依照日期（yy/mm/dd）由新到舊倒序排列，日期越晚越靠前展示。
  - **瀑布流畫廊**：卡片四周帶有微古典邊框與柔和陰影，圖片自適應原圖高寬比排列。
  - **貼文標題方塊**：以質感典雅的方塊（Tile Card）整齊排列，懸停時具備金屬光澤或古典微浮效果。
  - **個人檔案卡**：立繪圖片與文字自介並列於顯眼位置，周圍搭配古典飾邊與金屬點綴。

---

## 7. 修改規則與維護指南 (Maintenance Rules)

1. **變更前釐清與範本確認流程（強制前置作業）**：
   - 當使用者提出任何想修改或新增的功能／版面／設計需求時，**嚴禁直接修改專案本體檔案**。
   - **步驟一（提問釐清）**：必須先向使用者提出細項問題，徹底釐清具體需求、互動細節、視覺呈現與規格邊界。
   - **步驟二（提供範本）**：需求確認後，先依據使用者的要求製作預覽範本（例如獨立的預覽頁面／設計稿／格式範例）供使用者檢視確認。
   - **步驟三（核准執行）**：必須等到使用者明確回覆確認沒問題後，才可正式對專案本體檔案進行更動。
2. **樣式風格獨立性**：
   - 未來若需更換視覺風格，**僅允許編輯 `src/styles/theme.css` 內的變數與底圖路徑**。
   - 嚴禁直接在各個 `.astro` 組件內寫死硬編碼顏色或破壞已規範的語意化 CSS 變數。
3. **內容與程式碼完全分離**：
   - 任何截圖、二創、文章與個人檔案資訊，**一律透過 `src/content/` 增改**，嚴禁在頁面組件內直接 hardcode 假資料。
4. **安全防護不可移除**：
   - 任何新建立的頁面、燈箱或自訂圖片組件，必須受到 `SecurityGuard.astro` 全域防護機制的約束，不得露出無遮罩的裸原始圖片，也不得取消 `user-select: none` 設定。

---

## 8. 完成檢查清單 (Completion Checklist)

- [ ] 執行 `npm run build` 確認專案能順利編譯為純靜態檔案，無報錯。
- [ ] 檢查 `public/robots.txt` 與 HTML `<head>`，確認成功阻擋已知 AI 訓練爬蟲（包含 GPTBot, CCBot 等）。
- [ ] 測試全站防護：文字無法點選反白、全域無法使用右鍵選單、圖片無法拖曳下載。
- [ ] 測試個人檔案立繪、瀑布流圖片與燈箱大圖皆有透明遮罩層防護，無法直接右鍵儲存圖片。
- [ ] 檢查個人檔案（`src/content/author/profile.md`）修改後，立繪圖片、角色名、自介與 SNS 連結皆能正確呈現。
- [ ] 驗證截圖與二創畫廊均能依照原圖比例（Masonry）渲染，不變形、不強制裁切。
- [ ] 驗證點擊圖片能正常開啟燈箱放大檢視。
- [ ] 驗證二創作品下方清楚標示「繪師名稱」及可點擊之連結。
- [ ] 驗證貼文標題方塊排列正常，點擊可順利跳轉進入閱讀完整 Markdown 文章。
- [ ] 測試站內標題與標籤搜尋功能運作正常。
- [ ] 測試蠟封印章回應功能：5 種表情在卡片與彈窗底部皆正常顯示與同步、由灰變金與單顆跳動動畫正常、重整後狀態與雲端計數保存。
- [ ] 驗證底部「相關網站連結」板塊始終顯示於頁尾上方，依分類（「官方網站」、「非官方工具網站」）排列，單一銘牌簡短說明正確呈現且點擊另開新分頁。
- [ ] 測試右上角日／夜切換按鈕：初次載入預設為羊皮紙日間模式，點擊可切換為暗夜星空深色模式並於重整後記憶選擇，且所有卡片、蠟封印章與銘牌文字對比清晰。
- [ ] 測試右上角 YouTube 音樂播放器（於 GitHub Pages `https://` 環境）：首次點擊頁面正常啟動播放並顯示歌名、暫停按鈕有效且不會誤復播、可展開下拉清單切換曲目。
- [ ] 確認 `.github/workflows/deploy.yml` 已就緒，推上 GitHub main 分支能成功部署至 GitHub Pages。
