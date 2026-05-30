#!/usr/bin/env bash
# =============================================================================
# Деплой лендинга AURÈNE на GitHub Pages.
#
# Платформа : GitHub Pages  (репо mi3fk3-alt/aurene-watches, ветка main, корень)
# Источник  : статические файлы из корня репозитория (legacy branch source)
# Секрет    : GitHub-токен берётся из .env (ключ S_B83E7BB77E7B), в код не попадает.
#
# Использование:
#   ./deploy.sh                 # закоммитить index.html и запушить в main
#   ./deploy.sh "сообщение"     # с кастомным сообщением коммита
# =============================================================================
set -euo pipefail

REPO_SLUG="mi3fk3-alt/aurene-watches"
BRANCH="main"
MSG="${1:-deploy: update AURÈNE landing}"

cd "$(dirname "$0")"

# --- достаём токен из .env, не печатая его ---------------------------------
if [[ ! -f .env ]]; then
  echo "✗ Файл .env не найден — нет токена для деплоя." >&2
  exit 1
fi
TOKEN="$(grep -m1 '^S_B83E7BB77E7B=' .env | cut -d':' -f2- | tr -d ' ')"
if [[ -z "${TOKEN:-}" || "$TOKEN" != ghp_* ]]; then
  echo "✗ В .env (S_B83E7BB77E7B) нет валидного GitHub-токена (ghp_…)." >&2
  exit 1
fi

# --- проверяем доступ к репозиторию ----------------------------------------
code="$(curl -s -o /dev/null -w '%{http_code}' \
  -H "Authorization: token $TOKEN" \
  "https://api.github.com/repos/$REPO_SLUG")"
if [[ "$code" != "200" ]]; then
  echo "✗ Нет доступа к репозиторию $REPO_SLUG (HTTP $code)." >&2
  exit 1
fi

# --- гарантируем .nojekyll (статика без обработки Jekyll) -------------------
touch .nojekyll

# --- коммит и пуш ----------------------------------------------------------
git add -A
if git diff --cached --quiet; then
  echo "ℹ Нет изменений для коммита — пушим текущее состояние."
else
  git commit -m "$MSG"
fi

# токен подставляется только в момент push и не сохраняется в .git/config
PUSH_URL="https://x-access-token:${TOKEN}@github.com/${REPO_SLUG}.git"
git push "$PUSH_URL" "HEAD:$BRANCH" --force

echo "✓ Запушено в $REPO_SLUG ($BRANCH)."

# --- проверка живости сайта ------------------------------------------------
echo "→ Проверяю сайт…"
sleep 4
live="$(curl -s -o /dev/null -w '%{http_code}' "https://mi3fk3-alt.github.io/aurene-watches/")"
echo "✓ https://mi3fk3-alt.github.io/aurene-watches/ → HTTP $live"
