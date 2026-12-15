const fs = require('fs');
const path = require('path');

function cleanVal(v) {
  if (!v) return "";
  let s = v.trim();
  // 清理行尾註解
  const hashIdx = s.indexOf('#');
  if (hashIdx !== -1) {
    // 檢查是否在引號外
    const quoteMatches = s.slice(0, hashIdx).match(/['"]/g);
    if (!quoteMatches || quoteMatches.length % 2 === 0) {
      s = s.slice(0, hashIdx).trim();
    }
  }
  if ((s.startsWith('"') && s.endsWith('"')) || (s.startsWith("'") && s.endsWith("'"))) {
    s = s.slice(1, -1);
  }
  return s;
}

function parseMarkdown(filePath) {
  if (!fs.existsSync(filePath)) return null;
  const content = fs.readFileSync(filePath, 'utf-8');
  const match = content.match(/^\s*---\r?\n([\s\S]*?)\r?\n\s*---\r?\n?([\s\S]*)$/);
  
  if (!match) {
    return { data: {}, body: content.trim() };
  }

  const rawMeta = match[1];
  const body = match[2].trim();
  const data = {};
  const lines = rawMeta.split(/\r?\n/);
  
  let currentListKey = null;
  let currentObj = null;

  lines.forEach(line => {
    const trimmed = line.trim();
    if (!trimmed) return;

    if (trimmed.startsWith('- ') && currentListKey) {
      const itemContent = trimmed.slice(2).trim();
      if (itemContent.includes(':')) {
        const cIdx = itemContent.indexOf(':');
        const k = itemContent.slice(0, cIdx).trim();
        const v = cleanVal(itemContent.slice(cIdx + 1));
        currentObj = { [k]: v };
        data[currentListKey].push(currentObj);
      } else {
        data[currentListKey].push(cleanVal(itemContent));
      }
      return;
    } else if ((line.startsWith('  ') || line.startsWith('    ')) && currentObj && trimmed.includes(':')) {
      const cIdx = trimmed.indexOf(':');
      const k = trimmed.slice(0, cIdx).trim();
      const v = cleanVal(trimmed.slice(cIdx + 1));
      currentObj[k] = v;
      return;
    }

    const colonIdx = line.indexOf(':');
    if (colonIdx > 0) {
      const key = line.slice(0, colonIdx).trim();
      const rawV = line.slice(colonIdx + 1).trim();

      if (!rawV) {
        currentListKey = key;
        data[key] = [];
        currentObj = null;
      } else {
        currentListKey = null;
        currentObj = null;
        if (rawV.startsWith('[') && rawV.includes(']')) {
          const endIdx = rawV.indexOf(']');
          const arrStr = rawV.slice(1, endIdx);
          data[key] = arrStr.split(',').map(s => cleanVal(s)).filter(Boolean);
        } else {
          data[key] = cleanVal(rawV);
        }
      }
    }
  });

  return { data, body };
}

function scanMediaItems(dirPath, type) {
  if (!fs.existsSync(dirPath)) return [];
  const files = fs.readdirSync(dirPath);
  const imgFiles = files.filter(f => /\.(png|jpg|jpeg|webp)$/i.test(f));
  
  return imgFiles.map(imgName => {
    const ext = path.extname(imgName);
    const id = path.basename(imgName, ext);
    let defaultDate = "26/01/01";
    let defaultTitle = id;
    
    const m = id.match(/^(\d{2}-\d{2}-\d{2})-(.+)$/);
    if (m) {
      defaultDate = m[1].replace(/-/g, '/');
      defaultTitle = m[2].replace(/-/g, ' ');
    }

    const item = {
      id,
      title: defaultTitle,
      date: defaultDate,
      image: `./src/content/${type}/${imgName}`,
      tags: [],
      content: ""
    };

    if (type === 'fanarts') {
      item.artist = "";
      item.artistUrl = "";
    }

    // 尋找 .md 或 .txt
    let docPath = path.join(dirPath, `${id}.md`);
    if (!fs.existsSync(docPath)) {
      docPath = path.join(dirPath, `${id}.txt`);
    }

    if (fs.existsSync(docPath)) {
      const parsed = parseMarkdown(docPath);
      if (parsed) {
        if (parsed.data.title) item.title = parsed.data.title;
        if (parsed.data.date) item.date = parsed.data.date;
        if (Array.isArray(parsed.data.tags)) item.tags = parsed.data.tags;
        if (type === 'fanarts') {
          if (parsed.data.artist) item.artist = parsed.data.artist;
          if (parsed.data.artistUrl) item.artistUrl = parsed.data.artistUrl;
        }
        if (parsed.body) item.content = parsed.body;
      }
    }

    return item;
  });
}

function scanAll() {
  const root = path.resolve(__dirname, '..');
  const contentDir = path.join(root, 'src', 'content');

  // 1. 作者檔案
  let author = {
    characterName: "Hiyori",
    titleDescription: "自由冒險者",
    server: "Bahamut",
    avatar: "./src/content/author/hiyori-avatar.png",
    sns: [],
    bio: ""
  };
  let profileDoc = path.join(contentDir, 'author', 'profile.md');
  if (!fs.existsSync(profileDoc)) {
    profileDoc = path.join(contentDir, 'author', 'profile.txt');
  }

  if (fs.existsSync(profileDoc)) {
    const parsed = parseMarkdown(profileDoc);
    if (parsed) {
      author.characterName = parsed.data.characterName || author.characterName;
      author.titleDescription = parsed.data.titleDescription || author.titleDescription;
      author.server = parsed.data.server || author.server;
      if (Array.isArray(parsed.data.sns)) author.sns = parsed.data.sns;
      author.bio = parsed.body || author.bio;
    }
  }

  // 2. 截圖
  const screenshots = scanMediaItems(path.join(contentDir, 'screenshots'), 'screenshots');

  // 3. 二創
  const fanarts = scanMediaItems(path.join(contentDir, 'fanarts'), 'fanarts');

  // 4. 貼文 (支援 .md 與 .txt)
  const posts = [];
  const postDir = path.join(contentDir, 'posts');
  if (fs.existsSync(postDir)) {
    const files = fs.readdirSync(postDir).filter(f => /\.(md|txt)$/i.test(f));
    files.forEach(f => {
      const ext = path.extname(f);
      const id = path.basename(f, ext);
      let defaultDate = "26/01/01";
      let defaultTitle = id;
      const m = id.match(/^(\d{2}-\d{2}-\d{2})-(.+)$/);
      if (m) {
        defaultDate = m[1].replace(/-/g, '/');
        defaultTitle = m[2].replace(/-/g, ' ');
      }

      const parsed = parseMarkdown(path.join(postDir, f));
      posts.push({
        id,
        title: (parsed && parsed.data.title) ? parsed.data.title : defaultTitle,
        date: (parsed && parsed.data.date) ? parsed.data.date : defaultDate,
        tags: (parsed && Array.isArray(parsed.data.tags)) ? parsed.data.tags : [],
        summary: (parsed && parsed.data.summary) ? parsed.data.summary : "",
        content: parsed ? parsed.body : ""
      });
    });
  }

  // 5. 相關網站連結 (支援 .md 與 .txt)
  const links = [];
  const linksDir = path.join(contentDir, 'links');
  if (fs.existsSync(linksDir)) {
    const files = fs.readdirSync(linksDir).filter(f => /\.(md|txt)$/i.test(f));
    files.forEach(f => {
      const ext = path.extname(f);
      const id = path.basename(f, ext);
      const parsed = parseMarkdown(path.join(linksDir, f));
      const data = parsed ? parsed.data : {};
      const orderNum = parseInt(data.order, 10);
      const url = data.url ? String(data.url).trim() : "";
      if (!url) return;

      links.push({
        id,
        title: data.title || id,
        url,
        category: data.category || "官方網站",
        icon: data.icon || "✦",
        description: data.description || (parsed ? parsed.body : "") || "",
        order: isNaN(orderNum) ? 999 : orderNum
      });
    });
    links.sort((a, b) => (a.order - b.order) || a.id.localeCompare(b.id));
  }

  // 6. 背景音樂播放清單 (支援 .md 與 .txt)
  function extractYoutubeId(url) {
    if (!url) return "";
    const m = String(url).trim().match(/(?:youtube\.com\/(?:watch\?.*v=|embed\/|shorts\/)|youtu\.be\/)([a-zA-Z0-9_-]{11})/);
    return m ? m[1] : "";
  }

  const music = [];
  const musicDir = path.join(contentDir, 'music');
  if (fs.existsSync(musicDir)) {
    const files = fs.readdirSync(musicDir).filter(f => /\.(md|txt)$/i.test(f));
    files.forEach(f => {
      const ext = path.extname(f);
      const id = path.basename(f, ext);
      const parsed = parseMarkdown(path.join(musicDir, f));
      const data = parsed ? parsed.data : {};
      const orderNum = parseInt(data.order, 10);
      const youtubeUrl = String(data.youtubeUrl || data.url || "").trim();
      const videoId = extractYoutubeId(youtubeUrl);
      if (!videoId) return;

      music.push({
        id,
        title: data.title || id,
        youtubeUrl,
        videoId,
        order: isNaN(orderNum) ? 999 : orderNum
      });
    });
    music.sort((a, b) => (a.order - b.order) || a.id.localeCompare(b.id));
  }

  function getDateScore(dStr) {
    if (!dStr) return 0;
    const parts = String(dStr).replace(/-/g, '/').split('/').map(p => parseInt(p.trim(), 10));
    if (parts.length >= 3 && !isNaN(parts[0]) && !isNaN(parts[1]) && !isNaN(parts[2])) {
      let y = parts[0];
      let m = parts[1];
      let d = parts[2];
      if (y < 100) y += 2000;
      return y * 10000 + m * 100 + d;
    }
    return 0;
  }

  // 按照日期排序：越晚 (越新) 越靠前
  screenshots.sort((a, b) => getDateScore(b.date) - getDateScore(a.date));
  fanarts.sort((a, b) => getDateScore(b.date) - getDateScore(a.date));
  posts.sort((a, b) => getDateScore(b.date) - getDateScore(a.date));

  const contentJson = JSON.stringify({ author, screenshots, fanarts, posts, links, music }, null, 2);
  const outputJs = `/**
 * 自動產生的內容資料庫 (Auto-generated by scan-content)
 * 支援 .md 與 .txt、支援純圖片自動上架、支援大寫 .PNG、支援 YAML 巢狀清單
 */
window.HIYORI_CONTENT = ${contentJson};
`;

  fs.writeFileSync(path.join(contentDir, 'content-data.js'), outputJs, 'utf-8');

  // 同步更新 index.html 內嵌區塊
  const indexPath = path.join(root, 'index.html');
  if (fs.existsSync(indexPath)) {
    let indexHtml = fs.readFileSync(indexPath, 'utf-8');
    const dataBlock = `<!-- SITE_DATA_START -->\n  <script>\n    window.HIYORI_CONTENT = ${contentJson};\n  </script>\n  <!-- SITE_DATA_END -->`;
    if (indexHtml.includes('<!-- SITE_DATA_START -->')) {
      indexHtml = indexHtml.replace(/<!-- SITE_DATA_START -->[\s\S]*?<!-- SITE_DATA_END -->/, dataBlock);
      fs.writeFileSync(indexPath, indexHtml, 'utf-8');
    }
  }

  console.log(`✅ 自動更新成功！作者: ${author.characterName}, 截圖: ${screenshots.length}, 二創: ${fanarts.length}, 貼文: ${posts.length}, 連結: ${links.length}, 音樂: ${music.length}`);
}

scanAll();
