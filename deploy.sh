#!/bin/bash
# 認証後に実行: 公開リポジトリ作成 → push → GitHub Pages 有効化 → URL表示
set -e
GH=~/.local/bin/gh
REPO_NAME="souzoku-drill"
cd ~/souzoku-drill-pages

OWNER=$("$GH" api user -q .login)
echo "GitHub user: $OWNER"

# リポジトリ作成（既存ならスキップ）
if "$GH" repo view "$OWNER/$REPO_NAME" >/dev/null 2>&1; then
  echo "repo exists, pushing latest"
  git remote remove origin 2>/dev/null || true
  git remote add origin "https://github.com/$OWNER/$REPO_NAME.git"
  git push -u origin main --force
else
  "$GH" repo create "$REPO_NAME" --public --source=. --remote=origin --push
fi

# Pages 有効化（main / ルート）
"$GH" api -X POST "repos/$OWNER/$REPO_NAME/pages" \
  -f "source[branch]=main" -f "source[path]=/" >/dev/null 2>&1 \
  && echo "Pages enabled" || echo "Pages already enabled (or enabling)"

URL="https://$OWNER.github.io/$REPO_NAME/"
echo "PAGES_URL=$URL"

# ビルド完了までポーリング（最大3分）
echo "waiting for Pages build..."
for i in $(seq 1 18); do
  code=$(curl -s -o /dev/null -w "%{http_code}" "$URL" || echo 000)
  echo "  attempt $i: HTTP $code"
  [ "$code" = "200" ] && { echo "LIVE: $URL"; exit 0; }
  sleep 10
done
echo "まだビルド中の可能性。数分後に $URL を開いてください。"
