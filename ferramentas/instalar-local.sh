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
root="$HOME/.local/share/recall-native"
if [ ! -e "$bin/recall" ] && [ ! -L "$bin/recall" ]; then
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
  # Só troque o motor ligado ao lançador deste pacote. Mantenha banco e caminho.
  for dir in "$root"/motor.*; do
    [ ! -L "$dir" ] && [ ! -L "$bin/recall" ] && [ "$bin/recall" -ef "$dir/cli" ] || continue
    [ -f "$dir/recall" ] && [ ! -L "$dir/recall" ] || exit 1
    cmp -s ./recall "$dir/recall" && break
    atual=$(sha256sum < "$dir/recall")
    case "${atual%% *}" in
      dc3395cfa8d8a4ed268403c15831ad3ce1074054f00bab0e027347dbebb35993)
        [ ! -e "$dir/recall.anterior" ] && [ ! -L "$dir/recall.anterior" ] || {
          echo "Cópia anterior existente. Use recall atualizar." >&2; exit 1; }
        tmp=$(mktemp -d "$dir/.atualizar.XXXXXXXX")
        trap 'rm -rf "$tmp"' EXIT
        cp ./recall "$tmp/novo"
        chmod 700 "$tmp/novo"
        cp "$dir/recall" "$tmp/anterior"
        mv -f "$tmp/anterior" "$dir/recall.anterior"
        mv -f "$tmp/novo" "$dir/recall"
        rmdir "$tmp"
        trap - EXIT ;;
      *) echo "Motor diferente preservado. Use recall atualizar." >&2; exit 1 ;;
    esac
    break
  done
  echo "Recall em $bin/recall."
  "$bin/recall" --version
fi
RECALL_PASTA="$bin" exec python3 -I integrar.pyz "$@"
