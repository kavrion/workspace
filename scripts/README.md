# scripts

Utilidades del workspace. Todos los scripts calculan la raíz del workspace a
partir de su propia ruta, así que se pueden ejecutar desde cualquier directorio.

| Archivo | Para qué sirve |
|---|---|
| [`env.sh`](env.sh) | Añade `~/.cargo/bin` al `PATH` y exporta `KAVRION_WORKSPACE` (raíz del workspace detectada, sobreescribible), `KAVRION_META_DIR` y `KAVRION_MKXISO_DIR`. Se carga con `source scripts/env.sh`. |
| [`repo-cargo.sh`](repo-cargo.sh) | Ejecuta cargo para los checkouts de herramientas (`xpm`, `xpkg`, `xpm-aur`) desde un directorio neutral y sin que el `vendor/` del workspace sustituya crates.io. Fija `RUSTUP_TOOLCHAIN` con el canal de `rust-toolchain.toml` si no está definido. La ISO online lo invoca con `--release --locked --offline`. |
| [`sync-repos.sh`](sync-repos.sh) | Clona o actualiza todos los repos de `repos.list`: alinea `origin`, descarga todas las ramas (sin tocar etiquetas locales), deja la rama indicada (`dev` en el `repos.list` actual) y avanza con `--ff-only`. No cambia de rama si hay cambios locales. Los repos privados se omiten con aviso si falla el acceso. |
| [`build-iso-online.sh`](build-iso-online.sh) | Construye la ISO online oficial de X (Kavrion): compila `xpm`/`xpkg`/`xpm-aur` con `repo-cargo.sh --release --locked --offline`, genera kernel UEFI con `xtask uefi` (perfil Arch-compat, `--features uefi,abi-linux`, que compila `kernel-services` + `abi-linux` + `kernel`) e initramfs oficial, normaliza el PE de `kernel.efi` y llama a `mkxiso` con `mkxiso/profile` (`kavrion_overlay="online"`). Salida por defecto en `out/kavrion-online/`. Variables: `SOURCE_DATE_EPOCH`, `KAVRION_ALA_DATE`, `KAVRION_TARGET_DIR`, `KAVRION_WORK_DIR`, `KAVRION_XPM_CACHE` y `KAVRION_ISO_PROFILE`. |
| [`ci-release-matrix.sh`](ci-release-matrix.sh) | Matriz de release local: fmt, clippy host/UEFI (el stub UEFI se compila con `--features uefi,abi-linux`), tests del workspace, tests de `kernel-packaging`, `xpm`, `xpkg`, `xpm-aur` y `mkxiso`, `xtask image --release`, `xtask dist --release` opcional con `DIST=1`, smokes TCG, smokes KVM F6/Mesa/Wayland si existen `/dev/kvm` y `cache/f6/arch-rootfs.img`, y Secure Boot/TPM opcionales con `SECUREBOOT=1`/`TPM=1`/`FULL=1`. Escribe logs en `cache/logs/release-matrix-<timestamp>`, imprime resumen PASS/FAIL/SKIP y no usa `git` ni `sudo`. |
| [`repos.list`](repos.list) | Lista de repos (`ruta destino`, `URL`, `rama dev`). Incluye `kavrion/meta` privado en `.local/kernel-meta`, los 16 repos de componentes con las rutas sin prefijo `kernel-` (`repos/kernel`, `repos/abi`, `repos/abi-linux`, `repos/abi-native`, `repos/boot`, `repos/core`, `repos/drivers`, `repos/fs`, `repos/gfx`, `repos/libs`, `repos/net`, `repos/packaging`, `repos/services`, `repos/tests`, `repos/tools`, `repos/user`), `libs/` (repo `kavrion/libs-incubator`) y `vendor`, las herramientas `xpm`/`xpkg`/`xpm-aur` y `mkxiso`; URLs `kavrion/<nombre>.git` y rama `dev` en todos. |

## Uso

Desde la raíz del workspace:

```bash
source scripts/env.sh
./scripts/sync-repos.sh
```

`env.sh` exporta `KAVRION_WORKSPACE` con la raíz del workspace (o respeta el
valor ya definido); `repo-cargo.sh`, `build-iso-online.sh` y `mkxiso` usan esa
variable para localizar `repos/packaging`, los binarios y los assets
cuando se ejecutan desde otro directorio.

El clonado es completo: `git clone` y `git fetch --all --no-tags` descargan
todas las ramas del remoto. El checkout local es solo el de la rama configurada;
el resto queda disponible como `origin/<rama>` (por ejemplo,
`git -C repos/kernel branch -a`). `kernel-meta` es privado, se clona en
`.local/kernel-meta` y requiere credenciales de GitHub con acceso a `kavrion`;
si no las hay, `sync-repos.sh` lo omite con aviso y continúa con el resto.

Herramientas externas con su propio workspace Cargo:

```bash
scripts/repo-cargo.sh xpm test -p xpm-core -p xpm --offline
scripts/repo-cargo.sh xpkg test --offline
scripts/repo-cargo.sh xpm-aur test --offline
```

La ISO online oficial se construye con:

```bash
scripts/build-iso-online.sh
KAVRION_ALA_DATE=2024/01/01 scripts/build-iso-online.sh
```

El detalle de perfiles, reproducibilidad y validación está en
[`../mkxiso/README.md`](../mkxiso/README.md) y
[`../docs/build-y-pruebas.md`](../docs/build-y-pruebas.md).

La matriz de release local se ejecuta con:

```bash
scripts/ci-release-matrix.sh
FULL=1 DIST=1 scripts/ci-release-matrix.sh
```

No hay CI remota: las pruebas, builds y verificaciones se ejecutan en local. Los
workflows de `.github/workflows/` (`ci.yml` y `ci-kvm.yml`) se conservan solo
para disparo manual (`workflow_dispatch`) y no son dependencia del proyecto. El
detalle de pasos, fixtures y variables de la validación local está en
[`../repos/tests/ci/README.md`](../repos/tests/ci/README.md).

Validación local vigente (2026-12-30, cierre A–E y extracción Linux
completada): el corte está commiteado, pusheado a `dev` y mergeado a `main`
mediante PR en todos los repos del workspace (árbol limpio y `origin/main`
contiene a `origin/dev`); workspace **3251 tests** (0 failed, 7 ignored);
`repos/packaging/tests/run.sh` OK (`kernel-packaging: ok`);
`KAVRION_ABI=linux bash repos/tests/userland/build.sh` OK; `cargo xtask uefi
--release --offline` y UEFI native-only `--features uefi` OK; ISO final
`out/kavrion-online-final5/kavrion-2026.12.20-x86_64.iso` (SHA-256
`d25cac3d31d7b29eb6ba766e00b23d1861d13e0cab42234bc4e821c9ecd56fd5`,
reproducible con `final6`, SBOM SPDX-2.3 de 203 packages); smokes QEMU
`boot`/`compositor`/`IOMMU-IR`/`IOMMU` y libvirt `live`/`auto`/`installed`
verdes; `mkxiso/tests/test.sh` no se re-ejecutó (última pasada histórica: 785
passed, 1 failed por caso 629 preexistente, 0 skipped). El detalle está en
[`../docs/build-y-pruebas.md`](../docs/build-y-pruebas.md).

Volver al [README del workspace](../README.md).
