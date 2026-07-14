#!/bin/zsh

# Persistent, GUI-safe launcher used by ~/Applications/Raindrop.app.
# This file intentionally contains no credentials. Hermes reads provider
# credentials from the selected profile below HERMES_HOME.

set -u

# Resolve the repository from this maintained script's own location. On this
# machine it resolves to the required absolute project directory.
readonly PROJECT_ROOT="${0:A:h:h}"
export HERMES_HOME="$HOME/.hermes-ruyi"
export HERMES_DESKTOP_HERMES_ROOT="$PROJECT_ROOT"
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

# A GUI app can inherit credentials exported by a login shell or its parent
# process. Do not forward them through npm/Electron: Hermes will load the
# selected profile's protected .env file itself. Names are inspected, values
# are never read or logged.
for secret_name in ${(k)parameters}; do
  case "$secret_name" in
    *_API_KEY|*_TOKEN|*_SECRET|*_PASSWORD|*_CREDENTIAL|ANTHROPIC_AUTH_TOKEN)
      unset "$secret_name"
      ;;
  esac
done

readonly LOG_DIR="$HERMES_HOME/logs"
readonly LOG_FILE="$LOG_DIR/launcher.log"
readonly LOCK_DIR="$HERMES_HOME/.raindrop-launch.lock"
readonly PID_FILE="$LOCK_DIR/pid"

mkdir -p "$LOG_DIR"
chmod 700 "$HERMES_HOME" "$LOG_DIR" 2>/dev/null || true

activate_existing() {
  /usr/bin/osascript -e 'tell application "Electron" to activate' >/dev/null 2>&1 || true
}

# Prefer detecting the actual Electron child: this also handles a launcher
# process that was interrupted after Electron had already opened.
if /usr/bin/pgrep -f "$PROJECT_ROOT/node_modules/electron/dist/Electron.app/Contents/MacOS/Electron" >/dev/null 2>&1; then
  activate_existing
  exit 0
fi

if ! mkdir "$LOCK_DIR" 2>/dev/null; then
  old_pid="$(/bin/cat "$PID_FILE" 2>/dev/null || true)"
  if [[ "$old_pid" == <-> ]] && /bin/kill -0 "$old_pid" 2>/dev/null; then
    activate_existing
    exit 0
  fi

  # Preserve stale lock evidence instead of deleting it.
  /bin/mv "$LOCK_DIR" "$LOCK_DIR.stale-$(/bin/date +%Y%m%d-%H%M%S)" 2>/dev/null || exit 1
  mkdir "$LOCK_DIR" || exit 1
fi

echo "$$" > "$PID_FILE"

cleanup() {
  /bin/rm -f "$PID_FILE"
  /bin/rmdir "$LOCK_DIR" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

{
  echo "[$(/bin/date '+%Y-%m-%d %H:%M:%S')] Starting Raindrop"
  echo "[$(/bin/date '+%Y-%m-%d %H:%M:%S')] Project: $PROJECT_ROOT"
  echo "[$(/bin/date '+%Y-%m-%d %H:%M:%S')] Data: $HERMES_HOME"
  cd "$PROJECT_ROOT" || exit 1
  exec /opt/homebrew/bin/npm run dev --workspace apps/desktop
} >> "$LOG_FILE" 2>&1
