#!/bin/sh
set -eu
umask 077
app=focus
name=focus-layer
mode=session
client=${1:-codex}
case "$client" in codex|claude|gemini|manual) ;; *) echo 'Use codex, claude, gemini ou manual.' >&2; exit 2;; esac
if [ "$client" != manual ]; then
 command -v "$client" >/dev/null || { echo "Instale $client primeiro. / Install $client first." >&2; exit 1; }
 if "$client" mcp get "$name" >/dev/null 2>&1; then
   echo "$name já configurado. / Already configured. $client mcp get $name" >&2; exit 1
 fi
fi
case "$(uname -s)-$(uname -m)" in
 Darwin-arm64) file=focus-mac-arm64.tar.gz; sha=79e3dcfaf4c31e52a332dd1c8dc5a1fefd8fda4c6c0641c7492cd343b92880b0; mode=mcp;;
 Linux-x86_64) file=focus-linux-x64.tar.gz; sha=0dc11123ef2397a86ec2f70ca77087ed9e0d391969b09359c5ce84a6962ed7e0;;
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
dir="$root/$sha"
if [ -e "$dir" ]; then
 cmp "$tmp/unpack/$app" "$dir/$app" || exit 1
else
 mv "$tmp/unpack" "$dir"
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
case "$client" in
 codex) codex mcp add "$name" -- "$exe" "$mode";;
 claude) claude mcp add --scope user "$name" -- "$exe" "$mode";;
 gemini) gemini mcp add --scope user "$name" "$exe" "$mode";;
 manual) printf 'MCP command: %s\nArgument: %s\n' "$exe" "$mode";;
esac
echo "Reabra o agente. / Restart your agent."
