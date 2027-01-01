#!/bin/bash
# Execute no Linux com os dois repositórios irmãos. Só reempacota motores já conferidos.
set -euo pipefail
cd "$(dirname "$0")/.."
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
for app in recall focus; do
  [[ $# == 0 || $1 == "$app" ]] || continue
  d="download/$app"
  (cd "$d" && grep -E '  (recall-0.12.2-linux-x86_64|focus-(linux-x64|mac-arm64))\.tar.gz$' SHA256SUMS | sha256sum -c -)
  for f in "$d"/{recall-0.12.2-linux-x86_64,focus-linux-x64,focus-mac-arm64}.tar.gz; do
    [[ -f "$f" ]] || continue
    nome=$(basename "$f" .tar.gz)
    p="$t/$nome"
    mkdir "$p"
    tar xzf "$f" -C "$p"
    cp ferramentas/instalar-local.sh "$p/Instalar.command"
    chmod 755 "$p/Instalar.command"
    if [[ $app == recall ]]; then
      python3 ../recall-layer/ferramentas/integrar.py --empacotar "$p/integrar.pyz"
    else
      (cd ../focus-layer-public && cp --parents -r scripts/install-clients.py plugins/focus-layer/{hook.sh,skills} integrations/opencode/focus-layer*.js "$p/")
    fi
    out="$nome-completo.tar.gz"
    tar --sort=name --owner=0 --group=0 --mtime=@0 -czf "$d/$out" -C "$t" "$nome"
    sha=$(sha256sum "$d/$out" | cut -d' ' -f1)
    sed -i -E "s/(file=$out; sha=)[0-9a-f]+/\\1$sha/" "$d/install.sh"
    grep -Fq "file=$out; sha=$sha" "$d/install.sh"
  done
  (cd "$d" && sha256sum -- * | grep -v '  SHA256SUMS$' > "$t/somas" && mv "$t/somas" SHA256SUMS)
done
