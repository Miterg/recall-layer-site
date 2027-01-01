#!/bin/sh
set -eu
umask 077
app=focus
name=focus-layer
mode=session
client=${1:-auto}
case "$client" in
 auto|codex|claude|gemini|antigravity|opencode|manual) ;;
 cursor) ;;
 *) echo "Cliente desconhecido. Use auto ou manual." >&2; exit 2;;
esac
case "$(uname -s)-$(uname -m)" in
 Darwin-arm64) file=focus-mac-arm64-completo.tar.gz; sha=a3add3a261b62879e29d67bd576d70fa21aebfaacacd0d7357e973353f0395be; mode=mcp;;
 Linux-x86_64) file=focus-linux-x64-completo.tar.gz; sha=3bd0ca1887cdeebe9e44a1534d7a71392d369aeeabdca1e1c9f7c3e77fdf610d;;
 *) echo "Sistema incompatível. / Unsupported platform." >&2; exit 1;;
esac
root="$HOME/.local/share/$name-native"
mkdir -p "$root"
tmp=$(mktemp -d "$root/.install.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
curl -fsSL --proto '=https' "https://recalllayer.online/download/$app/$file" -o "$tmp/pkg"
if command -v sha256sum >/dev/null; then hash=$(sha256sum <"$tmp/pkg")
else hash=$(shasum -a 256 <"$tmp/pkg"); fi
[ "${hash%% *}" = "$sha" ] || { echo 'Download inválido. / Checksum failed.' >&2; exit 1; }
mkdir "$tmp/unpack"
tar -xzf "$tmp/pkg" -C "$tmp/unpack"
set -- "$tmp/unpack/"*
[ "$#" = 1 ] && [ -f "$1/Instalar.command" ] || exit 1
if [ "$client" = auto ]; then exec_dir=$1; "$exec_dir/Instalar.command"; exit; fi
if [ "$client" != manual ]; then "$1/Instalar.command" "$client"; exit; fi
dir="$root/$sha"
if [ -e "$dir" ]; then
 cmp "$1/$app" "$dir/$app" || exit 1
else
 mv "$1" "$dir"
fi
exe="$dir/$app"
if [ "$app" = focus ]; then
 "$exe" doctor
else
 "$exe" --version
fi
cat > "$tmp/start" <<'LAUNCH'
#!/bin/sh
set -eu
dir=${0%/*}
if [ -x "$dir/focus" ]; then
 exec /usr/bin/env -i "$dir/focus" "$@"
fi
export RECALL_DB="$HOME/.local/share/recall-native/memories.db"
exec "$dir/recall" "$@"
LAUNCH
chmod 700 "$tmp/start"
mv "$tmp/start" "$dir/start"
exe="$dir/start"
printf 'MCP command: %s\nArgument: %s\n' "$exe" "$mode"
