#!/usr/bin/env bash
# Clona o actualiza los repos del workspace y deja la rama indicada en
# repos.list. Descarga todas las ramas; solo hace checkout de la rama de cada
# línea. No toca repos con cambios locales sin commit.
set -euo pipefail

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd -- "$here/.." && pwd)"
list="$here/repos.list"

[[ -f "$list" ]] || {
    echo "sync-repos: falta $list" >&2
    exit 2
}

while read -r path url branch; do
    [[ -z "${path:-}" || "$path" == \#* ]] && continue

    dest="$root/$path"
    echo "== $path ($branch)"

    if [[ ! -e "$dest" ]]; then
        mkdir -p -- "$(dirname -- "$dest")"
        git clone "$url" "$dest"
    elif [[ ! -d "$dest/.git" ]]; then
        echo "sync-repos: $dest existe y no es un repositorio; se omite" >&2
        continue
    fi

    # Descarga todas las ramas y etiquetas del remoto.
    git -C "$dest" fetch --all --prune --tags

    if [[ -n "$(git -C "$dest" status --porcelain)" ]]; then
        echo "sync-repos: $path tiene cambios locales; no se cambia de rama" >&2
        continue
    fi

    if git -C "$dest" show-ref --verify --quiet "refs/heads/$branch"; then
        git -C "$dest" switch "$branch"
    else
        git -C "$dest" switch -c "$branch" --track "origin/$branch"
    fi

    # Avance rápido si el remoto tiene commits nuevos. Un fallo no detiene el
    # resto de repos: puede haber commits locales legítimos.
    git -C "$dest" merge --ff-only "origin/$branch" ||
        echo "sync-repos: $path no se pudo actualizar (¿commits locales?)" >&2

    printf '   %s en %s\n' \
        "$(git -C "$dest" rev-parse --short HEAD)" \
        "$(git -C "$dest" rev-parse --abbrev-ref HEAD)"
done < "$list"
