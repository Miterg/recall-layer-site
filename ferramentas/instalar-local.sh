#!/bin/sh
set -eu
umask 077
cd "$(dirname "$0")"
command -v python3 >/dev/null || { echo "Instale Python 3.9 ou superior." >&2; exit 1; }
if [ -f ./focus ]; then
  exec python3 -I scripts/install-clients.py "$@"
fi
# O teste público anterior guardava as memórias nesta pasta. Mantenha o mesmo banco.
./recall --version
bin="$HOME/.local/bin"
mkdir -p "$bin"
if [ ! -e "$bin/recall" ] && [ ! -L "$bin/recall" ]; then
  root="$HOME/.local/share/recall-native"
  mkdir -p "$root"
  dir=$(mktemp -d "$root/motor.XXXXXXXX")
  cp ./recall "$dir/recall"
  chmod 700 "$dir/recall"
  cat > "$dir/cli" <<'LAUNCH'
#!/bin/sh
set -eu
export RECALL_DB="${RECALL_DB:-$HOME/.local/share/recall-native/memories.db}"
LAUNCH
  printf 'exec "$HOME/.local/share/recall-native/%s/recall" "$@"\n' "${dir##*/}" >> "$dir/cli"
  chmod 700 "$dir/cli"
  ln "$dir/cli" "$bin/recall"
else
  echo "Mantive o Recall instalado em $bin/recall."
  "$bin/recall" --version
fi
RECALL_PASTA="$bin" exec python3 -I integrar.pyz "$@"
