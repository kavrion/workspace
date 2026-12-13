# scripts

Utilidades del workspace. Todos los scripts calculan la raíz del workspace a
partir de su propia ruta, así que se pueden ejecutar desde cualquier directorio.

| Archivo | Para qué sirve |
|---|---|
| [`env.sh`](env.sh) | Añade `~/.cargo/bin` al `PATH` para usar la toolchain pinneada. Se carga con `source scripts/env.sh`. |
| [`repo-cargo.sh`](repo-cargo.sh) | Ejecuta cargo para los checkouts de integración `xpm`/`xpkg` sin que el `vendor/` del workspace sustituya crates.io. |
| [`sync-repos.sh`](sync-repos.sh) | Clona los repos que falten en `repos/`, `libs/` y `vendor/`, descarga todas sus ramas y deja la rama indicada en `repos.list`. En repos existentes hace `fetch --all`, avanza con `--ff-only` y no cambia de rama si hay cambios locales. |
| [`repos.list`](repos.list) | Lista de repos (`ruta destino`, `URL`, `rama`). Los 13 repos de Kavrion, `libs` y `vendor` van a `dev`; `xpm`/`xpkg` quedan comentados porque son checkouts externos con su propia rama. |

## Uso

Desde la raíz del workspace:

```bash
source scripts/env.sh
./scripts/sync-repos.sh
```

El clonado es completo: `git clone` y `git fetch --all` descargan todas las
ramas del remoto. El checkout local es solo el de la rama configurada; el
resto queda disponible como `origin/<rama>` (por ejemplo,
`git -C repos/kernel branch -a`).

Para incluir los checkouts de integración, descomenta sus líneas en
`repos.list`; se clonarán en `repos/xpm` y `repos/xpkg` con la rama
`feature/kavrion-kernel`.

Volver al [README del workspace](../README.md).
