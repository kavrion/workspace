# scripts

Utilidades del workspace. Todos los scripts calculan la raíz del workspace a
partir de su propia ruta, así que se pueden ejecutar desde cualquier directorio.

| Archivo | Para qué sirve |
|---|---|
| [`env.sh`](env.sh) | Añade `~/.cargo/bin` al `PATH` y exporta `KAVRION_WORKSPACE`, `KAVRION_META_DIR` y `KAVRION_MKXISO_DIR`. Se carga con `source scripts/env.sh`. |
| [`repo-cargo.sh`](repo-cargo.sh) | Ejecuta cargo para los checkouts de herramientas (`xpm`, `xpkg`, `xpm-aur`) sin que el `vendor/` del workspace sustituya crates.io. |
| [`sync-repos.sh`](sync-repos.sh) | Clona o actualiza todos los repos de `repos.list`: alinea `origin`, descarga todas las ramas (sin tocar etiquetas locales), deja la rama indicada y avanza con `--ff-only`. No cambia de rama si hay cambios locales. Los repos privados bajo `.local/` se omiten con aviso si falla el acceso. |
| [`ci-release-matrix.sh`](ci-release-matrix.sh) | Matriz de release local: fmt, clippy host/UEFI, tests del workspace, tests de `kernel-packaging`, `xpm`, `xpkg`, `xpm-aur` y `mkxiso`, `xtask image --release`, `xtask dist --release` opcional con `DIST=1`, smokes TCG, smokes KVM F6/Mesa/Wayland si existen `/dev/kvm` y `cache/f6/arch-rootfs.img`, y Secure Boot/TPM opcionales con `SECUREBOOT=1`/`TPM=1`/`FULL=1`. Escribe logs en `cache/logs/release-matrix-<timestamp>`, imprime resumen PASS/FAIL/SKIP y no usa `git` ni `sudo`. |
| [`repos.list`](repos.list) | Lista de repos (`ruta destino`, `URL`, `rama`). Incluye `kavrion/kernel-meta` privado en `.local/kernel-meta`, los 13 componentes y `libs`/`vendor`, las herramientas `xpm`/`xpkg`/`xpm-aur` y `mkxiso`; todos en `dev`. |

## Uso

Desde la raíz del workspace:

```bash
source scripts/env.sh
./scripts/sync-repos.sh
```

El clonado es completo: `git clone` y `git fetch --all --no-tags` descargan
todas las ramas del remoto. El checkout local es solo el de la rama configurada;
el resto queda disponible como `origin/<rama>` (por ejemplo,
`git -C repos/kernel branch -a`). `kernel-meta` es privado y requiere
credenciales de GitHub con acceso a `kavrion`; si no las hay, `sync-repos.sh`
lo omite con aviso y continúa con el resto.

Herramientas externas con su propio workspace Cargo:

```bash
scripts/repo-cargo.sh xpm test -p xpm-core -p xpm --offline
scripts/repo-cargo.sh xpkg test --offline
scripts/repo-cargo.sh xpm-aur test --offline
```

La matriz de release local se ejecuta con:

```bash
scripts/ci-release-matrix.sh
FULL=1 DIST=1 scripts/ci-release-matrix.sh
```

No hay CI remota: las pruebas, builds y verificaciones se ejecutan en local. Los
workflows de `.github/workflows/` (`ci.yml` y `ci-kvm.yml`) se conservan solo
para disparo manual (`workflow_dispatch`) y no son dependencia del proyecto. El
detalle de pasos, fixtures y variables de la validación local está en
[`../repos/kernel-tests/ci/README.md`](../repos/kernel-tests/ci/README.md).

Volver al [README del workspace](../README.md).
