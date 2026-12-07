param(
  [string]$RepoName = "paper-and-silicon",
  [string]$Token = $env:GH_TOKEN
)
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

if (-not $Token) { throw "需要令牌：在环境变量 GH_TOKEN 里放 Personal Access Token（至少 repo 权限）。" }

# ---------- 0. 代理 ----------
if (-not $env:HTTPS_PROXY) {
  try {
    $ie = Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" -ErrorAction Stop
    if ($ie.ProxyEnable -eq 1 -and $ie.ProxyServer -match '^(?:https?://)?([^:]+:\d+)$') {
      $env:HTTP_PROXY = "http://$($Matches[1])"
      $env:HTTPS_PROXY = "http://$($Matches[1])"
      Write-Host "  使用系统代理 $($Matches[1])" -ForegroundColor DarkGray
    }
  } catch { }
}
$env:GIT_TERMINAL_PROMPT = "0"

function Say($m, $c = "Cyan") { Write-Host "`n$m" -ForegroundColor $c }

# curl 版 API 调用：PowerShell 5.1 的 Invoke-RestMethod 走代理时容易被断流
function Api($method, $path, $body = $null) {
  $url  = "https://api.github.com$path"
  $out  = [IO.Path]::GetTempFileName()
  $in   = $null
  $cargs = @(
    "-sS", "-m", "90", "-X", $method,
    "-H", "Authorization: Bearer $Token",
    "-H", "User-Agent: ps-publish",
    "-H", "Accept: application/vnd.github+json",
    "-o", $out, "-w", "%{http_code}", $url
  )
  if ($body) {
    $in = [IO.Path]::GetTempFileName()
    [IO.File]::WriteAllText($in, ($body | ConvertTo-Json -Depth 6), (New-Object Text.UTF8Encoding($false)))
    $cargs = @("-H", "Content-Type: application/json", "--data-binary", "@$in") + $cargs
  }
  $code = (& curl.exe @cargs) | Select-Object -Last 1
  $txt  = ""
  if (Test-Path $out) { $txt = [IO.File]::ReadAllText($out) }
  Remove-Item $out -Force -ErrorAction SilentlyContinue
  if ($in) { Remove-Item $in -Force -ErrorAction SilentlyContinue }
  $status = 0
  [void][int]::TryParse($code, [ref]$status)
  if ($status -ge 400) { throw "HTTP $status $method $path :: $txt" }
  if ($status -eq 0) { throw "网络失败 $method $path :: $txt" }
  if ($txt) { $txt | ConvertFrom-Json }
}

Say "[1/5] 验证令牌…"
$me = Api "GET" "/user"
$login = $me.login
Say "  身份：$login ($($me.id))" "Green"

Say "[2/5] 检查仓库 $login/$RepoName …"
$Exists = $true
try { $repo = Api "GET" "/repos/$login/$RepoName" } catch { $Exists = $false }
if (-not $Exists) {
  $repo = Api "POST" "/user/repos" @{
    name        = $RepoName
    description = "Beyouleft_Blog：高等数学笔记与 MIPS32 架构 CPU 开发记录"
    private     = $false
    has_wiki    = $false
  }
  Say "  已创建公开仓库" "Green"
} else {
  Say "  仓库已存在，直接推送"
}

Say "[3/5] 修正站点里的用户名 / 路径…"
$Feed = "feed.xml"
if (Test-Path $Feed) {
  $c = [IO.File]::ReadAllText((Resolve-Path $Feed))
  if ($c -match "YOUR-USERNAME") {
    $c = $c.Replace("YOUR-USERNAME", $login)
    [IO.File]::WriteAllText((Resolve-Path $Feed), $c, (New-Object Text.UTF8Encoding($false)))
    Say "  feed.xml 已写入 $login"
  }
}

Say "[4/5] 提交并推送…"
if (-not (Test-Path ".git")) { git init -b main | Out-Null }
git config user.name  $login
git config user.email "$login@users.noreply.github.com"
git add -A
if (git status --porcelain) { git commit -m "上线：Beyouleft_Blog" | Out-Null }
$Auth = "AUTHORIZATION: basic " + [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("x-access-token:$Token"))
try { git remote remove origin 2>$null } catch { }
# 用 用户@github.com 的形式，绕开全局 url.insteadOf（本机有 gh-proxy 镜像改写）
git remote add origin "https://$login@github.com/$login/$RepoName.git"
$pushed = $false
$ErrorActionPreference = 'Continue'   # git 把进度写 stderr，PS5.1 会当成错误
for ($i = 1; $i -le 3; $i++) {
  git -c http.extraHeader="$Auth" push -u origin main
  if ($LASTEXITCODE -eq 0) { $pushed = $true; break }
  Write-Host "  推送失败，第 $i 次重试…" -ForegroundColor Yellow
  Start-Sleep -Seconds 5
}
if (-not $pushed) { throw "git push 三次均失败" }
$ErrorActionPreference = "Stop"
Say "  推送完成" "Green"

Say "[5/5] 开启 GitHub Pages…"
$pagesOk = $false
try {
  Api "PUT" "/repos/$login/$RepoName/pages" @{ source = @{ branch = "main"; path = "/" } } | Out-Null
  $pagesOk = $true
  Say "  Pages 设置已更新"
} catch {
  try {
    Api "POST" "/repos/$login/$RepoName/pages" @{ source = @{ branch = "main"; path = "/" } } | Out-Null
    $pagesOk = $true
    Say "  Pages 已开启" "Green"
  } catch {
    Write-Host "  Pages 开启失败：$($_.Exception.Message)" -ForegroundColor Yellow
  }
}

$SiteUrl = "https://$login.github.io/$RepoName/"
Say "等待首次构建（最多 5 分钟）…"
for ($i = 1; $i -le 30; $i++) {
  try {
    $r = & curl.exe -sS -o NUL -w "%{http_code}" -m 20 $SiteUrl
    if ($r -eq "200") { Say "已上线：$SiteUrl" "Green"; break }
  } catch { }
  Start-Sleep -Seconds 10
}
Say "仓库：https://github.com/$login/$RepoName" "DarkGray"
Say "站点：$SiteUrl" "DarkGray"