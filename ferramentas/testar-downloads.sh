#!/bin/bash
# Simula somente o transporte. Valida os hashes publicados e usa CLIs reais.
set -euo pipefail
cd "$(dirname "$0")/.."
export SITE=$PWD
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
export HOME=$d PATH=$d/bin:$PATH
unset CODEX_HOME CLAUDE_CONFIG_DIR GEMINI_CLI_HOME XDG_CONFIG_HOME RECALL_DB RECALL_PASTA
mkdir -p "$d"/{bin,.gemini/config,.config/opencode}
cat > "$d/bin/curl" <<'CURL'
#!/bin/sh
set -eu
[ "$5" = "-o" ]
cp "$SITE/${4#https://recalllayer.online/}" "$6"
if [ -n "${CORROMPER:-}" ]; then echo x >> "$6"; fi
CURL
chmod +x "$d/bin/curl"
cd "$HOME"
for app in recall focus; do
 (cd "$SITE/download/$app" && sha256sum -c SHA256SUMS)
 if CORROMPER=1 sh "$SITE/download/$app/install.sh"; then exit 1; fi
 sh "$SITE/download/$app/install.sh" manual
done
tar xzf "$SITE/download/recall/recall-0.12.0-linux-x86_64-completo.tar.gz"
./recall-0.12.0-linux-x86_64/Instalar.command antigravity
test "$(.local/bin/recall --version)" = 0.12.0
.local/bin/recall gravar "Teste de continuidade" --em geral
for i in 1 2; do
 for app in recall focus; do sh "$SITE/download/$app/install.sh" auto; done
 sha256sum .gemini/config/{mcp_config,hooks}.json .config/opencode/opencode.json .claude/settings.json .codex/{config.toml,hooks.json} > "$i"
done
diff 1 2
test "$(.local/bin/recall --version)" = 0.12.2
test "$(.local/share/recall-native/motor.*/recall.anterior --version)" = 0.12.0
.local/bin/recall continuidade | grep 'Teste de continuidade'
python3 - <<'PY'
import json,subprocess,shlex
from pathlib import Path
cfg=Path('.gemini/config')
for folder in (cfg, Path('.config/opencode'),Path('.gemini')):
 assert len(list(folder.glob('skills/*/SKILL.md')))==5
servers=json.loads((cfg/'mcp_config.json').read_text())['mcpServers']
assert set(servers)=={'recall','focus-layer'}
subprocess.run([servers['recall']['command'],'gravar','Azul','--em','geral'],check=True)
for n,h in json.loads((cfg/'hooks.json').read_text()).items():
 r=subprocess.check_output(shlex.split(h['SessionStart'][0]['command']),input='{"conversationId":"teste"}',text=True)
 assert json.loads(r)['injectSteps'][0]['systemMessage']['systemMessage']
print('Instalação dupla e ganchos OK')
PY
