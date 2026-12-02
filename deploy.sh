#!/usr/bin/env bash
# Публикация 中文 Карточки на GitHub + GitHub Pages.
# Запуск из корня репозитория:  bash deploy.sh [имя-репозитория]
# Нужен установленный шлюз GitHub CLI (`gh`), авторизованный:  gh auth login
set -euo pipefail
cd "$(dirname "$0")"

REPO_NAME="${1:-chinese-cards}"
BRANCH="main"

command -v git >/dev/null || { echo "git не найден"; exit 1; }
if ! command -v gh >/dev/null; then
  echo "GitHub CLI (gh) не найден. Установите: https://cli.github.com/"
  exit 1
fi
gh auth status >/dev/null 2>&1 || { echo "Выполните один раз: gh auth login"; exit 1; }

OWNER="$(gh api user --jq .login)"
FULL="$OWNER/$REPO_NAME"

if [ ! -d .git ]; then
  git init -b "$BRANCH" >/dev/null
  git remote add origin "https://github.com/$FULL.git"
fi
git add -A
git -c user.name="${GIT_AUTHOR_NAME:-$OWNER}" \
    -c user.email="${GIT_AUTHOR_EMAIL:-$OWNER@users.noreply.github.com}" \
    commit -m "中文 Карточки: обновление" || echo "(нечего коммитить)"

if ! gh repo view "$FULL" >/dev/null 2>&1; then
  gh repo create "$FULL" --public --source=. --remote=origin --push \
    --description "中文 Карточки — карточки для заучивания китайских слов (PWA, интервальные повторения)"
else
  git push -u origin "$BRANCH"
fi

if ! gh api "repos/$FULL/pages" >/dev/null 2>&1; then
  gh api -X POST "repos/$FULL/pages" -f "source[branch]=$BRANCH" -f "source[path]=/" >/dev/null \
    || echo "Не удалось включить Pages — включите вручную: Settings → Pages → Deploy from a branch: $BRANCH / (root)"
fi

echo
echo "Готово!"
echo "  Репозиторий:  https://github.com/$FULL"
echo "  Приложение:   https://${OWNER,,}.github.io/$REPO_NAME/"
