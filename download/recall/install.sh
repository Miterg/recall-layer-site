#!/bin/sh
set -eu
umask 077
app=recall
name=recall
mode=mcp
client=${1:-auto}
case "$client" in
 auto|codex|claude|gemini|antigravity|opencode|manual) ;;
 *) echo "Cliente desconhecido. Use auto ou manual." >&2; exit 2;;
esac
case "$(uname -s)-$(uname -m)" in
 Darwin-arm64) file=Recall-0.12.0-macOS-arm64.zip; sha=bc345ba0c5a8dfe9bfb2bfb4b29facc06ad41056b5c089279dc3e6e9a7396898;;
 Linux-x86_64) file=recall-0.12.0-linux-x86_64-completo.tar.gz; sha=6c9e40ff344da6de39080d62c23a18df63ba9de5b585d72327669a7cf4ed99a9;;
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
installer=Instalar.command
case "$file" in
 *.zip) unzip -q "$tmp/pkg" -d "$tmp/unpack"; installer=install.command;;
 *) tar -xzf "$tmp/pkg" -C "$tmp/unpack";;
esac
set -- "$tmp/unpack/"*
[ "$#" = 1 ] && [ -f "$1/$installer" ] || exit 1
if [ "$client" = auto ]; then exec_dir=$1; "$exec_dir/$installer"; exit; fi
if [ "$client" != manual ]; then "$1/$installer" "$client"; exit; fi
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
