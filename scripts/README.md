# scripts

Utilidades del workspace. Todos los scripts calculan la raíz del workspace a
partir de su propia ruta, así que se pueden ejecutar desde cualquier directorio.

| Archivo | Para qué sirve |
|---|---|
| [`env.sh`](env.sh) | Añade `~/.cargo/bin` al `PATH` para usar la toolchain pinneada. Se carga con `source scripts/env.sh`. |
| [`repo-cargo.sh`](repo-cargo.sh) | Ejecuta cargo para los checkouts de integración `xpm`/`xpkg` sin que el `vendor/` del workspace sustituya crates.io. |
| [`sync-repos.sh`](sync-repos.sh) | Clona los repos que falten en `repos/`, `libs/` y `vendor/`, descarga todas sus ramas y deja la rama indicada en `repos.list`. En repos existentes hace `fetch --all`, avanza con `--ff-only` y no cambia de rama si hay cambios locales. |
| [`ci-release-matrix.sh`](ci-release-matrix.sh) | Matriz de release local: fmt, clippy host/UEFI, tests, `xtask image --release`, `xtask dist --release` opcional con `DIST=1`, smokes TCG, smokes KVM F6/Mesa/Wayland si existen `/dev/kvm` y `cache/f6/arch-rootfs.img`, y Secure Boot/TPM opcionales con `SECUREBOOT=1`/`TPM=1`/`FULL=1`. Escribe logs en `cache/logs/release-matrix-<timestamp>`, imprime resumen PASS/FAIL/SKIP y no usa `git` ni `sudo`. |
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
