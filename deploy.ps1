# Публикация 中文 Карточки на GitHub + GitHub Pages (PowerShell).
# Запуск из корня репозитория:  .\deploy.ps1 [-RepoName chinese-cards]
# Нужен GitHub CLI (`gh`), авторизованный:  gh auth login
param([string]$RepoName = "chinese-cards")

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
$Branch = "main"

if (-not (Get-Command git -ErrorAction SilentlyContinue)) { throw "git не найден" }
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw "GitHub CLI (gh) не найден: https://cli.github.com/" }
gh auth status 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Выполните один раз: gh auth login" }

$Owner = (gh api user --jq .login).Trim()
$Full = "$Owner/$RepoName"
$Name = if ($env:GIT_AUTHOR_NAME) { $env:GIT_AUTHOR_NAME } else { $Owner }
$Email = if ($env:GIT_AUTHOR_EMAIL) { $env:GIT_AUTHOR_EMAIL } else { "$Owner@users.noreply.github.com" }

if (-not (Test-Path ".git")) {
  git init -b $Branch | Out-Null
  git remote add origin "https://github.com/$Full.git"
}
git add -A
git -c "user.name=$Name" -c "user.email=$Email" commit -m "中文 Карточки: обновление"
if ($LASTEXITCODE -ne 0) { Write-Host "(нечего коммитить)" }

gh repo view $Full 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
  gh repo create $Full --public --source=. --remote=origin --push --description "中文 Карточки — карточки для заучивания китайских слов (PWA, интервальные повторения)"
} else {
  git push -u origin $Branch
}

gh api "repos/$Full/pages" 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
  gh api -X POST "repos/$Full/pages" -f "source[branch]=$Branch" -f "source[path]=/" 2>$null | Out-Null
  if ($LASTEXITCODE -ne 0) {
    Write-Host "Включите Pages вручную: Settings → Pages → Deploy from a branch: $Branch / (root)"
  }
}

Write-Host ""
Write-Host "Готово!"
Write-Host "  Репозиторий:  https://github.com/$Full"
Write-Host "  Приложение:   https://$($Owner.ToLower()).github.io/$RepoName/"
