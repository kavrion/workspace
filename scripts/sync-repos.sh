#!/usr/bin/env bash
# Clona o actualiza los repos del workspace y deja la rama indicada en
# repos.list. Descarga todas las ramas (sin clobber de etiquetas locales); solo
# hace checkout de la rama de cada linea. No toca repos con cambios locales sin
# commit. Los repos bajo .local/ son privados y se omiten con aviso si falla el
# acceso.
set -euo pipefail

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd -- "$here/.." && pwd)"
list="$here/repos.list"

[[ -f "$list" ]] || {
    echo "sync-repos: falta $list" >&2
    exit 2
}

is_private_repo() {
    [[ "$1" == .local/* ]]
}

while read -r path url branch; do
    [[ -z "${path:-}" || "$path" == \#* ]] && continue

    dest="$root/$path"
    echo "== $path ($branch)"

    if [[ ! -e "$dest" ]]; then
        mkdir -p -- "$(dirname -- "$dest")"
        if ! git clone "$url" "$dest"; then
            if is_private_repo "$path"; then
                echo "sync-repos: no se pudo clonar $path (repo privado; inicia sesion con gh/git o define credenciales); se omite" >&2
                continue
            fi
            exit 1
        fi
    elif [[ ! -d "$dest/.git" ]]; then
        echo "sync-repos: $dest existe y no es un repositorio; se omite" >&2
        continue
    fi

    # Mantiene origin alineado con repos.list. Si un checkout antiguo apunta a
    # equislinux, conserva ese remoto como 'equislinux' antes de cambiarlo.
    current_origin="$(git -C "$dest" remote get-url origin 2>/dev/null || true)"
    if [[ -z "$current_origin" ]]; then
        git -C "$dest" remote add origin "$url"
    elif [[ "$current_origin" != "$url" ]]; then
        if [[ "$current_origin" == *equislinux* ]] \
            && ! git -C "$dest" remote | grep -qx 'equislinux'; then
            git -C "$dest" remote rename origin equislinux
            git -C "$dest" remote add origin "$url"
        else
            git -C "$dest" remote set-url origin "$url"
        fi
    fi

    # Descarga todas las ramas del remoto sin reescribir etiquetas locales.
    if ! git -C "$dest" fetch --all --prune --no-tags; then
        if is_private_repo "$path"; then
            echo "sync-repos: no se pudo actualizar $path (repo privado; se omite)" >&2
            continue
        fi
        exit 1
    fi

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
