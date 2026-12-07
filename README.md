# Beyouleft_Blog

个人笔记站。纯静态 HTML / CSS，无框架、无构建、无外部字体，托管在 GitHub Pages。

线上地址：<https://victcal256.github.io/paper-and-silicon/>

## 结构

```
paper-and-silicon/
├── index.html          首页：简介 + 文章列表
├── archive.html        全部文章
├── tags.html           标签与分类
├── post-001.html       第一篇文章
├── post-template.html  新文章模板（复制后改内容）
├── 404.html            404 页（用绝对路径）
├── feed.xml            RSS
├── .nojekyll           关掉 Jekyll，加快发布
├── assets/
│   ├── css/style.css   全部样式
│   ├── js/main.js      两个小功能，可以删掉
│   └── img/            logo.png、favicon-32.png、favicon-64.png、apple-touch-icon.png
├── publish-api.ps1     用令牌一键发布（推荐）
└── publish.ps1         用 gh 一键发布（需要 gh 登录）
```

## 本地预览

```powershell
cd D:\Backup\Documents\deepseek-harness\default-workspace\paper-and-silicon
python -m http.server 8080
```

打开 <http://127.0.0.1:8080/>。

## 发布

### 一次性：拿到令牌

1. 打开 <https://github.com/settings/tokens> → Generate new token (classic)
2. 勾选 **repo** 与 **workflow**，生成后复制
3. 存到 `C:\Users\Administrator\Desktop\gh-token.txt`

### 每次发布

```powershell
powershell -ExecutionPolicy Bypass -File .\publish-api.ps1
```

脚本会读代理、验证令牌、提交并推送，然后检查 Pages 是否已更新。
日常小改也可以直接：

```powershell
git add -A; git commit -m "更新"; git push
```

（远端已配好带用户名的地址，推送时用令牌当密码即可。）

## 写一篇新文章

1. 复制 `post-template.html` 为 `post-00N.html`，改标题、日期、正文
2. 在 `index.html` 与 `archive.html` 的 `.post-list` 顶部各加一条 `<li>`
3. 需要的话在 `tags.html` 里加分组，并在文章底部加标签链接
4. 更新 `feed.xml`（标题、链接、摘要、日期）
5. `git add -A; git commit -m "新文章：标题"; git push`

## 设计

- 单栏 640px，正文 16.5px / 行高 1.9
- 颜色只有黑白灰；深色模式跟随系统
- 无动效、无外链字体；分隔线 1px `#e6e6e6`
- 风格参考 <https://riuip.github.io/my-book/archive.html>
