# 纸与硅 · Paper &amp; Silicon

一个纯静态的个人博客：**高等数学笔记** + **MIPS32 架构 CPU 开发记录** + 随笔。
手写 HTML / CSS / JS，无框架、无构建、无数据库，托管在 GitHub Pages 上，永久免费。

---

## 一、文件结构

```
.
├── index.html            首页（Hero / 三个方向 / 最新文章 / 关于）
├── post-001.html         第一篇文章
├── post-template.html    文章模板（写新文章时复制它）
├── archive.html          全部文章归档
├── tags.html             标签与分类
├── 404.html              自定义 404（GitHub Pages 会自动使用）
├── feed.xml              RSS 2.0 订阅
├── .nojekyll             告诉 GitHub Pages 不要用 Jekyll 处理
├── README.md             本文件
└── assets/
    ├── css/style.css     全站样式（设计变量在文件顶部）
    ├── js/main.js        主题切换 / 导航 / 目录高亮 / 阅读进度
    └── img/favicon.svg   站点图标
```

## 二、本地预览

在这个目录里执行任意一种：

```bash
# Python（Windows 自带或已安装 Python 时）
python -m http.server 8000

# Node
npx serve .
```

然后打开 <http://localhost:8000>。

> 直接双击 `index.html` 也能看，但用本地服务器更接近线上的相对路径行为。

## 三、发布到 GitHub Pages

### 0. 一条命令（推荐：用个人令牌，不需要 gh）

1. 打开 <https://github.com/settings/tokens/new?scopes=repo,workflow&description=ps-blog-page>，
   点最下面的 **Generate token**，复制 `ghp_` 开头的那串。
2. 在本目录执行（令牌只放环境变量，不写进任何文件）：

```powershell
$env:GH_TOKEN = "ghp_你的令牌"
powershell -ExecutionPolicy Bypass -File .\publish-api.ps1
```

它会自动：验证令牌 → 没有仓库就建一个公开仓库 → 把 `feed.xml` 里的 `YOUR-USERNAME` 换成你的用户名
→ 提交推送 → 开启 Pages → 等站点上线并打印网址。想换仓库名加 `-RepoName myblog`。

> 令牌只需要 `repo` + `workflow` 权限。用完可在 Settings → Developer settings → Personal access tokens 里删掉。
> 脚本是 UTF-8 with BOM + PowerShell 5.1 兼容写法；如果提示“禁止运行脚本”，用带 `-ExecutionPolicy Bypass` 的命令即可。

### 0b. 用 GitHub CLI（可选）

装了 [gh](https://cli.github.com/) 的话，先 `gh auth login --web` 完成一次浏览器授权，再执行
`powershell -ExecutionPolicy Bypass -File .\publish.ps1`。

注意：gh 用 `--with-token` 读令牌时要求 `read:org` 权限，只有 `repo` 会报
`missing required scope 'read:org'`，所以令牌方式请用上面的 `publish-api.ps1`。

### 0c. 之后的日常更新

改完文章后：

```powershell
git add -A
git commit -m "新文章：xxx"
git push
```

Push 一次，Pages 会在半分钟内自动重新构建。

### 1. 手动：新建仓库

在 <https://github.com/new> 建一个 **Public** 仓库，名字建议 `paper-and-silicon`
（名字可以改，但改完要同步修改 `404.html` 里的 `/paper-and-silicon/` 前缀）。

### 2. 推代码（两种方式选一）

**A. 命令行**（在 PowerShell 里，于本目录执行）

```powershell
git init -b main
git add -A
git commit -m "init: 纸与硅"
git remote add origin https://github.com/<你的用户名>/paper-and-silicon.git
git push -u origin main
```

**B. GitHub 网页**

仓库页面 → **Add file → Upload files** → 把本目录所有文件（含 `assets` 文件夹）拖进去 → Commit。
注意：网页上传不支持空文件夹，`assets/` 下的子目录会随文件一起保留。

### 3. 开启 Pages

仓库 **Settings → Pages**：

- **Source**：`Deploy from a branch`
- **Branch**：`main`，目录 `/ (root)`
- 点 **Save**

等 1–2 分钟，访问：

```
https://<你的用户名>.github.io/paper-and-silicon/
```

如果仓库名直接叫 `<你的用户名>.github.io`，那么站点就在 `https://<你的用户名>.github.io/`，
并且 `404.html` 里的 `/paper-and-silicon/` 前缀需要全部删掉。

### 4. 换成真实域名（可选）

Settings → Pages → Custom domain 填入域名，再去域名商加一条 CNAME 指向
`<你的用户名>.github.io`。GitHub 会自动签发 HTTPS 证书。

## 四、写一篇新文章

1. 复制 `post-template.html` → 改名为 `post-002.html`（编号顺延）。
2. 打开它，按文件顶部注释替换 `[标题] [分类] [日期] [阅读时长] [引言段]` 等占位符。
3. 目录（`<aside class="toc">`）里的条目，要和正文 `<h2 id="...">` 一一对应。
4. 到这三个地方各加一条入口：
   - `archive.html` → `<ul class="list">` 里加 `<li>`
   - `tags.html` → 对应标签下加一条（没有就新开一个 `div`）
   - `feed.xml` → 复制一个 `<item>`，改标题、链接、日期
5. 首页 `index.html` 的「最新一篇」卡片，把链接和标题换成新的。
6. 推送：

```powershell
git add -A
git commit -m "post: 新文章标题"
git push
```

1 分钟后线上自动更新。

## 五、常用自定义

| 想改什么 | 去哪里 |
| --- | --- |
| 主色（现在是墨蓝 `#1f4fd8`） | `assets/css/style.css` 顶部 `--accent` |
| 暗色模式配色 | `style.css` 的 `[data-theme="dark"]` 块 |
| 字号 / 行高 | `.article` 与 `.hero__title` 里的 `clamp()` |
| 站点名「纸与硅」 | 每页的 `.brand__name`、`<title>`、`feed.xml` |
| 首页文案 | `index.html` 的 `<section class="hero">` |
| RSS 地址 | `feed.xml` 里所有 `YOUR-USERNAME` 替换成真实用户名 |

> `feed.xml` 里的 `https://YOUR-USERNAME.github.io/paper-and-silicon/` 是占位符，
> 发布后记得全局替换。订阅器需要绝对地址。

## 六、设计说明

- **字体**：标题用宋体（`Songti SC / Noto Serif SC`），正文用系统无衬线，代码用等宽。
- **色彩**：纸白 `#fbfaf7` + 墨黑 `#1b1b1d` + 墨蓝 `#1f4fd8`，暗色是反过来的同一套关系。
- **无外部依赖**：不加载任何 CDN 字体、图标库、统计脚本。国内访问不会被墙外资源拖慢。
- **公式**：用 HTML 的 `<sub>` + 衬线斜体排版，不引入 MathJax/KaTeX。复杂公式可以直接贴图片。

---

用 HTML 与一点耐心写成。
