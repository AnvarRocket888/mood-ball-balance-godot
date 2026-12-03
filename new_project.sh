#!/bin/bash
# Создаёт новый Godot-проект из этого шаблона: папка, настройка, git,
# приватный GitHub-репозиторий, репозиторий секретов, Actions-секреты.
#
# Использование:
#   ./new_project.sh "My Game" [--dry-run]
#   BUNDLE_ID=com.studio.game ./new_project.sh "My Game"
#
# Переменные окружения:
#   WORK_DIR      куда создавать проект (по умолчанию ~/Desktop/Work/iOS Project)
#   GITHUB_USER   аккаунт GitHub (по умолчанию AnvarRocket888)
#   BUNDLE_ID     bundle id (по умолчанию com.temp.<slug имени>)
#   GITHUB_TOKEN  токен; иначе ~/.config/godot-template/token; иначе gh auth token
#   TEMPLATE_DIR  откуда копировать (по умолчанию папка скрипта)
#
# Токен никогда не пишется в проект и не печатается: в выводе он заменён на ***.

set -euo pipefail

NAME="${1:-}"
DRY_RUN=0
shift || true
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    *) echo "Неизвестный аргумент: $arg"; exit 1 ;;
  esac
done

if [[ -z "$NAME" ]]; then
  echo "Usage: $0 <project_name> [--dry-run]"
  echo ""
  echo "Создаёт Godot-проект из шаблона, git, приватный GitHub-репозиторий,"
  echo "репозиторий секретов, Actions-секреты; открывает Godot."
  exit 1
fi

[[ "$NAME" == */* ]] && { echo "Имя не должно содержать '/': $NAME"; exit 1; }

WORK_DIR="${WORK_DIR:-$HOME/Desktop/Work/iOS Project}"
GITHUB_USER="${GITHUB_USER:-AnvarRocket888}"
TEMPLATE_DIR="${TEMPLATE_DIR:-$(cd "$(dirname "$0")" && pwd)}"
PROJECT_PATH="$WORK_DIR/$NAME"
TOKEN_FILE="$HOME/.config/godot-template/token"

GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m'

step() { echo -e "${YELLOW}$*${NC}"; }
ok() { echo -e "${GREEN}   ✓ $*${NC}"; }
warn() { echo -e "${YELLOW}   ⚠  $*${NC}"; }
fail() { echo -e "${RED}❌ $*${NC}" >&2; exit 1; }

# ── Токен ───────────────────────────────────────────────────────────────────

TOKEN="${GITHUB_TOKEN:-}"
if [[ -z "$TOKEN" && -f "$TOKEN_FILE" ]]; then
  TOKEN="$(cat "$TOKEN_FILE")"
fi
if [[ -z "$TOKEN" ]] && command -v gh >/dev/null 2>&1; then
  TOKEN="$(gh auth token 2>/dev/null || true)"
fi
if [[ -z "$TOKEN" ]]; then
  fail "нет токена GitHub. Положите его в $TOKEN_FILE (chmod 600) или задайте GITHUB_TOKEN."
fi

# ── Имя и bundle id ─────────────────────────────────────────────────────────

SLUG="$(printf '%s' "$NAME" \
  | tr '[:upper:]' '[:lower:]' \
  | sed 's/[^a-z0-9]/-/g' \
  | sed 's/-\{2,\}/-/g' \
  | sed 's/^-//' \
  | sed 's/-$//')"
[[ -n "$SLUG" ]] || fail "из имени '$NAME' не получается bundle id; задайте BUNDLE_ID вручную"

BUNDLE_ID="${BUNDLE_ID:-com.temp.$SLUG}"
REPO_NAME="$SLUG"
SECRETS_NAME="$SLUG-secrets"
MATCH_PASSWORD="${SLUG//-/}"

# ── Папка проекта ───────────────────────────────────────────────────────────

if [[ -d "$PROJECT_PATH" && -n "$(ls -A "$PROJECT_PATH" 2>/dev/null)" ]]; then
  fail "папка уже существует и не пуста: $PROJECT_PATH"
fi
mkdir -p "$WORK_DIR"

echo ""
echo "┌─────────────────────────────────────────────┐"
echo "│      🚀  Creating Godot Project             │"
echo "│         $NAME"
echo "└─────────────────────────────────────────────┘"
echo ""

# ── 1. Копия шаблона ────────────────────────────────────────────────────────

step "[1/8] Копирование шаблона ..."
rsync -a \
  --exclude='.git/' \
  --exclude='.godot/' \
  --exclude='build/' \
  --exclude='docs/' \
  --exclude='other data/' \
  --exclude='.superpowers/' \
  --exclude='.DS_Store' \
  "$TEMPLATE_DIR/" "$PROJECT_PATH/"
ok "скопировано в $PROJECT_PATH"

# ── 2. Конфиг проекта ───────────────────────────────────────────────────────

write_config() {
  local key="$1" value="$2" file="$PROJECT_PATH/project_config.yaml"
  local escaped
  escaped="$(printf '%s' "$value" | sed 's/[\\&|]/\\&/g')"
  sed -i '' "s|^$key: .*|$key: \"$escaped\"|" "$file"
}

step "[2/8] Настройка имени и bundle id ..."
write_config app_name "$NAME"
write_config bundle_id "$BUNDLE_ID"
(cd "$PROJECT_PATH" && make setup)
ok "name = $NAME, bundle id = $BUNDLE_ID"

# ── 3. Git ──────────────────────────────────────────────────────────────────

step "[3/8] git init + первый коммит ..."
git -C "$PROJECT_PATH" init -q
git -C "$PROJECT_PATH" add -A
git -C "$PROJECT_PATH" commit -q -m "chore: initial project setup"
ok "коммит создан"

# ── GitHub ──────────────────────────────────────────────────────────────────

# Печатает команду вместо выполнения в --dry-run.
show_cmd() {
  echo "   → $*"
}

create_repo() {
  local repo="$1"
  if [[ "$DRY_RUN" == "1" ]]; then
    show_cmd "создать приватный репозиторий $GITHUB_USER/$repo"
    return 0
  fi
  local code
  code="$(curl -s -o /dev/null -w "%{http_code}" \
    -H "Authorization: token $TOKEN" \
    -d "{\"name\":\"$repo\",\"private\":true}" \
    "https://api.github.com/user/repos")"
  case "$code" in
    201) ok "репозиторий создан: https://github.com/$GITHUB_USER/$repo" ;;
    422) warn "репозиторий уже существует: $GITHUB_USER/$repo" ;;
    *) fail "GitHub вернул $code при создании $repo" ;;
  esac
}

push_repo() {
  local dir="$1" repo="$2"
  if [[ "$DRY_RUN" == "1" ]]; then
    show_cmd "git push $GITHUB_USER/$repo (https://x-access-token:***@github.com/...)"
    return 0
  fi
  git -C "$dir" remote remove origin 2>/dev/null || true
  git -C "$dir" remote add origin "https://x-access-token:$TOKEN@github.com/$GITHUB_USER/$repo.git"
  git -C "$dir" branch -M main
  git -C "$dir" push -u origin main 2>&1 | sed "s|$TOKEN|***|g" || warn "push не удался, продолжаем"
}

create_github_secret() {
  local repo="$1" secret_name="$2" secret_value="$3"
  if [[ "$DRY_RUN" == "1" ]]; then
    show_cmd "секрет $secret_name в $GITHUB_USER/$repo"
    return 0
  fi
  local pubkey_response key_id key encrypted_value
  pubkey_response="$(curl -sf -H "Authorization: token $TOKEN" \
    "https://api.github.com/repos/$GITHUB_USER/$repo/actions/secrets/public-key")" || return 1
  key_id="$(echo "$pubkey_response" | python3 -c "import sys,json; print(json.load(sys.stdin)['key_id'])")" || return 1
  key="$(echo "$pubkey_response" | python3 -c "import sys,json; print(json.load(sys.stdin)['key'])")" || return 1
  python3 -c "import nacl" 2>/dev/null \
    || pip3 install -q --user --break-system-packages pynacl 2>/dev/null \
    || { warn "pynacl не установлен, секрет $secret_name пропущен"; return 1; }
  encrypted_value="$(GITHUB_KEY="$key" SECRET_VALUE="$secret_value" python3 -c "
import base64, os
from nacl import public
key = base64.b64decode(os.environ['GITHUB_KEY'])
encrypted = public.SealedBox(public.PublicKey(key)).encrypt(os.environ['SECRET_VALUE'].encode())
print(base64.b64encode(encrypted).decode())
")" || return 1
  local http_code
  http_code="$(curl -s -o /dev/null -w "%{http_code}" -X PUT -H "Authorization: token $TOKEN" \
    -H "Content-Type: application/json" \
    -d "{\"encrypted_value\":\"$encrypted_value\",\"key_id\":\"$key_id\"}" \
    "https://api.github.com/repos/$GITHUB_USER/$repo/actions/secrets/$secret_name")"
  if [[ "$http_code" != 2* ]]; then
    warn "секрет $secret_name: GitHub вернул $http_code"
    return 1
  fi
}

step "[4/8] Репозиторий проекта ..."
create_repo "$REPO_NAME"

step "[5/8] Push проекта ..."
push_repo "$PROJECT_PATH" "$REPO_NAME"

step "[6/8] Репозиторий секретов ..."
SECRETS_DIR="$(mktemp -d)"
trap 'rm -rf "$SECRETS_DIR"' EXIT
echo "# $SECRETS_NAME" > "$SECRETS_DIR/README.md"
echo "Сертификаты и конфигурация проекта **$NAME**." >> "$SECRETS_DIR/README.md"
git -C "$SECRETS_DIR" init -q
git -C "$SECRETS_DIR" add -A
git -C "$SECRETS_DIR" commit -q -m "chore: initial secrets repo"
create_repo "$SECRETS_NAME"
push_repo "$SECRETS_DIR" "$SECRETS_NAME"

step "[7/8] Actions-секреты ..."
create_github_secret "$REPO_NAME" GH_PAT "$TOKEN" && ok "GH_PAT" \
  || warn "секрет GH_PAT не создан"
create_github_secret "$REPO_NAME" MATCH_REPOSITORY "$GITHUB_USER/$SECRETS_NAME" && ok "MATCH_REPOSITORY" \
  || warn "секрет MATCH_REPOSITORY не создан"
create_github_secret "$REPO_NAME" MATCH_PASSWORD "$MATCH_PASSWORD" && ok "MATCH_PASSWORD" \
  || warn "секрет MATCH_PASSWORD не создан"
create_github_secret "$REPO_NAME" IOS_BUNDLE_ID "$BUNDLE_ID" && ok "IOS_BUNDLE_ID" \
  || warn "секрет IOS_BUNDLE_ID не создан"
[[ -n "${APPLE_TEAM_ID:-}" ]] \
  && { create_github_secret "$REPO_NAME" APPLE_TEAM_ID "$APPLE_TEAM_ID" && ok "APPLE_TEAM_ID" \
       || warn "секрет APPLE_TEAM_ID не создан"; }
[[ -n "${APPLE_CONNECT_EMAIL:-}" ]] \
  && { create_github_secret "$REPO_NAME" APPLE_CONNECT_EMAIL "$APPLE_CONNECT_EMAIL" && ok "APPLE_CONNECT_EMAIL" \
       || warn "секрет APPLE_CONNECT_EMAIL не создан"; }

# ── 8. Открыть редактор ─────────────────────────────────────────────────────

step "[8/8] Открытие проекта ..."
if [[ "$DRY_RUN" == "1" ]]; then
  show_cmd "открыть $PROJECT_PATH в Godot"
elif [[ -d "/Applications/Godot.app" ]]; then
  open -a Godot "$PROJECT_PATH" && ok "Godot открыт"
elif [[ -n "${GODOT:-}" && -x "${GODOT:-}" ]]; then
  "$GODOT" "$PROJECT_PATH" >/dev/null 2>&1 & ok "Godot открыт"
elif command -v godot >/dev/null 2>&1; then
  godot "$PROJECT_PATH" >/dev/null 2>&1 & ok "Godot открыт"
elif command -v code >/dev/null 2>&1; then
  code "$PROJECT_PATH" && ok "VSCode открыт"
else
  warn "ни Godot, ни 'code' не найдены; откройте проект вручную"
fi

# ── Чеклист ручных шагов ────────────────────────────────────────────────────

echo ""
echo "┌───────────────────────────────────────────────────────────┐"
echo "│  Проект $NAME готов                                  "
echo "└───────────────────────────────────────────────────────────┘"
echo ""
echo "Дальше вручную:"
echo "  1. project_config.yaml: app_store_id, appsflyer_dev_key, endpoint_url"
echo "     и остальные поля, затем make setup"
echo "  2. ios/config/GoogleService-Info.plist — из проекта Firebase"
echo "  3. Секреты App Store Connect: APPSTORE_ISSUER_ID, APPSTORE_KEY_ID, APPSTORE_P8"
echo "  4. Секреты Apple: APPLE_TEAM_ID и APPLE_CONNECT_EMAIL, если не переданы"
echo "  5. Версия для App Store: поле app_version при запуске build_and_upload"
echo "  6. appstore_config.yml и descriptions/ — ASO-тексты"
echo "  7. Воркфлоу по порядку: ios_setup → generate_certs → build_and_upload"
echo ""
echo "IOS_BUNDLE_ID в секретах — источник правды для CI; при смене bundle id"
echo "обновите и project_config.yaml, и секрет."
echo ""
