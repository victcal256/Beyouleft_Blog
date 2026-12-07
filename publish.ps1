<#
  一键发布到 GitHub Pages
  ------------------------------------------------------------------
  用法（在本目录执行）：
      pwsh -File .\publish.ps1                    # 仓库名默认 paper-and-silicon
      pwsh -File .\publish.ps1 -RepoName myblog   # 自定义仓库名

  它会做这些事：
    1. 检查 gh CLI 是否登录；没登录就打开浏览器做一次授权（只需一次）
    2. 自动补全 git 用户名 / 邮箱（用 GitHub 账号信息）
    3. 把 404.html 与 feed.xml 里的仓库路径、用户名替换成真实的
    4. git init / commit
    5. 创建公开仓库并推送
    6. 打开 GitHub Pages 并等待上线，最后打印网址

  前提：已安装 GitHub CLI（gh）。没装的话先去 https://cli.github.com/ 装一个，
  或者按 README.md 里的“网页上传”方式手动发布。
#>

param(
  [string]$RepoName = "paper-and-silicon",
  [string]$Description = "Beyouleft_Blog：高等数学笔记与 MIPS32 架构 CPU 开发记录"
)

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

# ---------- 0. 代理 ----------
# gh / git 是独立进程，不读 Windows 的“系统代理”设置，只认环境变量。
# 这里从注册表读出系统代理补到本进程（已有环境变量则不动）。
if (-not $env:HTTPS_PROXY) {
  try {
    $ie = Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" -ErrorAction Stop
    if ($ie.ProxyEnable -eq 1 -and $ie.ProxyServer -match '^(?:https?://)?([^:]+:\d+)$') {
      $env:HTTP_PROXY = "http://$($Matches[1])"
      $env:HTTPS_PROXY = "http://$($Matches[1])"
      Write-Host "  检测到系统代理 $($Matches[1])，已用于 gh / git" -ForegroundColor DarkGray
    }
  } catch { }
}

function Say($msg, $color = "Cyan") { Write-Host "`n$msg" -ForegroundColor $color }

# ---------- 1. 检查 gh ----------
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
  throw "未找到 gh（GitHub CLI）。请先安装：https://cli.github.com/ ，或看 README.md 用网页上传发布。"
}

Say "[1/6] 检查 GitHub 登录状态…"
$logged = $false
try {
  & gh auth status *> $null
  if ($LASTEXITCODE -eq 0) { $logged = $true }
} catch { }

if (-not $logged) {
  Write-Host "还没有登录。接下来会打开浏览器，粘贴一次验证码即可。" -ForegroundColor Yellow
  & gh auth login --hostname github.com --git-protocol https --web
  if ($LASTEXITCODE -ne 0) { throw "GitHub 登录没有完成，已退出。" }
}
& gh auth setup-git *> $null

$login = (& gh api user --jq .login).Trim()
$uid   = (& gh api user --jq .id).Trim()
if (-not $login) { throw "读取 GitHub 用户名失败。" }
Write-Host "已登录：$login" -ForegroundColor Green

# ---------- 2. 本地 git 身份 ----------
Say "[2/6] 配置本地 git 身份…"
$name = (git config user.name)
if (-not $name) { git config user.name $login; $name = $login }
$mail = (git config user.email)
if (-not $mail) { git config user.email "$uid+$login@users.noreply.github.com" }
Write-Host "提交者：$name <$mail>"

# ---------- 3. 修正站内绝对路径 ----------
Say "[3/6] 同步仓库路径到页面与 RSS…"
$utf8 = New-Object System.Text.UTF8Encoding($false)
$basePath = "/$RepoName/"

$p404 = Join-Path $PSScriptRoot "404.html"
$c404 = [System.IO.File]::ReadAllText($p404)
$c404 = $c404 -replace '/[A-Za-z0-9._-]+/assets/', "$basePath`assets/"
[System.IO.File]::WriteAllText($p404, $c404, $utf8)

$pFeed = Join-Path $PSScriptRoot "feed.xml"
$cFeed = [System.IO.File]::ReadAllText($pFeed)
$cFeed = $cFeed -replace 'YOUR-USERNAME', $login
$cFeed = $cFeed -replace '/[A-Za-z0-9._-]+/post-', "$basePath`post-"
[System.IO.File]::WriteAllText($pFeed, $cFeed, $utf8)

$siteUrl = "https://$login.github.io/$RepoName/"
Write-Host "站点地址：$siteUrl"

# ---------- 4. 提交 ----------
Say "[4/6] 创建本地提交…"
if (-not (Test-Path (Join-Path $PSScriptRoot ".git"))) { git init -b main | Out-Null }
git add -A
& git diff --cached --quiet
if ($LASTEXITCODE -eq 0) {
  Write-Host "没有新的改动，跳过提交。"
} else {
  git commit -m "site: Beyouleft_Blog 初始化" | Out-Null
  Write-Host "已提交。"
}

# ---------- 5. 建仓库并推送 ----------
Say "[5/6] 创建仓库并推送…"
$remote = (git remote)
if ($remote -contains "origin") {
  git push -u origin main
} else {
  $exists = $false
  & gh repo view "$login/$RepoName" *> $null
  if ($LASTEXITCODE -eq 0) { $exists = $true }

  if ($exists) {
    git remote add origin "https://github.com/$login/$RepoName.git"
    git push -u origin main
  } else {
    & gh repo create $RepoName --public --description $Description --source . --remote origin --push
    if ($LASTEXITCODE -ne 0) { throw "创建仓库失败，请检查网络或仓库名是否被占用。" }
  }
}

# ---------- 6. 开启 Pages ----------
Say "[6/6] 开启 GitHub Pages…"
& gh api -X POST "repos/$login/$RepoName/pages" -f "source[branch]=main" -f "source[path]=/" *> $null
if ($LASTEXITCODE -ne 0) {
  # 已经开启过：更新分支设置即可（失败也不影响）
  & gh api -X PUT "repos/$login/$RepoName/pages" -f "source[branch]=main" -f "source[path]=/" *> $null
}

Write-Host "`n等待 Pages 构建（最多 3 分钟）…" -ForegroundColor Yellow
$ok = $false
for ($i = 0; $i -lt 18; $i++) {
  Start-Sleep -Seconds 10
  try {
    $r = Invoke-WebRequest $siteUrl -UseBasicParsing -TimeoutSec 15
    if ($r.StatusCode -eq 200) { $ok = $true; break }
  } catch { Write-Host "  尚未就绪…（第 $($i+1) 次）" -ForegroundColor DarkGray }
}

if ($ok) {
  Write-Host "`n上线成功 🎉  $siteUrl" -ForegroundColor Green
} else {
  Write-Host "`n仓库已推送，但页面还没构建完。通常再等 1–2 分钟即可：$siteUrl" -ForegroundColor Yellow
}
Write-Host "以后更新文章：git add -A; git commit -m `"post: 标题`"; git push`n" -ForegroundColor DarkGray
