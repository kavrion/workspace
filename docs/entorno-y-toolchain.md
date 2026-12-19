# Entorno y toolchain

El workspace fija la toolchain y las dependencias para que cualquier checkout
use las mismas versiones. Esta página cubre la instalación, el modo offline y
los requisitos de host.

## Toolchain

| Elemento | Valor |
|---|---|
| Canal | Rust 1.100.0, perfil `minimal` |
| Edición | 2024 |
| Componentes | `rust-src`, `llvm-tools-preview`, `rustfmt`, `clippy` |
| Target del kernel | `x86_64-unknown-none` |
| Target del stub | `x86_64-unknown-uefi` |
| Modelo de crates | `no_std` + `alloc` en kernel y librerías; `std` solo en `kernel-tools` y tests |
| Dependencia externa | `uefi` 0.42.0, solo con la feature `uefi` |

La configuración vive en [`../rust-toolchain.toml`](../rust-toolchain.toml).
Rustup aplica el pin al entrar en el directorio del workspace.

## Instalación y PATH

El workspace usa la instalación de rustup del usuario. Si `cargo` o `rustc` no
resuelven a la toolchain pinneada, carga el entorno:

```bash
source scripts/env.sh
rustc --version
cargo --version
```

`env.sh` añade `~/.cargo/bin` al `PATH`. La salida esperada de `rustc --version`
empieza por `rustc 1.100.0`.

La primera compilación descarga la toolchain si rustup no la tiene instalada.
Después, el workspace Cargo no necesita red para resolver crates.

## Vendor y compilación offline

[`.cargo/config.toml`](../.cargo/config.toml) sustituye `crates-io` por la
fuente local `vendor/`:

```toml
[source.crates-io]
replace-with = "vendored-sources"

[source.vendored-sources]
directory = "vendor"
```

`vendor/` es el repo `kavrion/vendor`, clonado por `scripts/sync-repos.sh`; la
raíz del workspace lo ignora y no lo versiona. Contiene `uefi` 0.42.0 y sus
dependencias (unos 7 MB) y es lo que permite compilar el stub sin red e incluir
las fuentes en `cargo xtask dist`.

Consecuencias:

- `cargo check`, `cargo test` y `cargo clippy` del workspace usan `vendor/` una
  vez clonado.
- `Cargo.lock` del workspace y el repo `vendor` deben cambiar juntos si se
  actualiza una dependencia, en un cambio coordinado.
- No se edita `vendor/` a mano; el procedimiento está en
  [`../vendor/docs/actualizacion.md`](../vendor/docs/actualizacion.md).
- `xpm`, `xpkg` y `xpm-aur` tienen su propio workspace y se compilan con
  [`../scripts/repo-cargo.sh`](../scripts/repo-cargo.sh) para no heredar la
  sustitución de crates.io. `mkxiso` es Bash independiente y `kernel-meta` es
  contexto privado.

## Requisitos de host

| Herramienta | Uso | Cuándo hace falta |
|---|---|---|
| `git`, `bash`, coreutils | Clonar y actualizar repos; ejecutar scripts. | Siempre. |
| rustup | Instalar y seleccionar Rust 1.100.0. | Siempre. |
| `qemu-system-x86_64` y OVMF | `cargo xtask run`, `screenshot` y smokes de `kernel-tests`. | Para arrancar en VM. |
| `python3` | Smokes interactivos de `repos/kernel-tests/qemu/`. | Para la mayoría de smokes. |
| `e2fsprogs` | Crear y verificar imágenes ext4 (`mkfs.ext4`, `debugfs`, `e2fsck`). | Para smokes ext4, NVMe y particiones. |
| `fakeroot` | Laboratorio F6 y empaquetado local. | Para el laboratorio y el paquete. |

Herramientas opcionales para smokes concretos: `zstd` (sin él, `dist` usa gzip),
`objcopy`/`objdump` (constructor KBI), `sfdisk` y `sgdisk` (particiones),
`gcc`/`cc` (fixture pthread), `openssl`, `gpg` y `ldd` (smokes TLS/GPG). La
matriz omite con aviso algunos pasos si falta su fixture. Los requisitos exactos
están en
[`../repos/kernel-tests/qemu/README.md`](../repos/kernel-tests/qemu/README.md).

OVMF se busca en las rutas habituales de la distribución (en Arch, el paquete
`edk2-ovmf`). Si los archivos están en otra ruta, los smokes de `kernel-tests`
aceptan `OVMF_CODE` y `OVMF_VARS`.

## Directorios generados

Las compilaciones y el laboratorio escriben fuera del control de versiones:
`target/` (artefactos y logs), `esp/` (imagen UEFI e initramfs), `dist/` (tarball
de fuentes y sumas) y `cache/` (bootstrap Arch, imágenes ext4, imágenes qcow2 de
la VM, shim, fixtures de userland y logs del laboratorio F6 y de
`cache/live-test/`). La responsabilidad y la política de versionado de cada ruta
están en [`estructura.md`](estructura.md).

## Red

`git clone`, `sync-repos.sh` y la instalación inicial de la toolchain necesitan
red. Con los repos clonados y Rust 1.100.0 instalado, el workspace Cargo compila
desde `vendor/`. `xpm`, `xpkg` y `xpm-aur` usan el cache normal de Cargo y
pueden necesitar red para sus propias dependencias. `kernel-meta` es privado y
requiere credenciales de GitHub con acceso a `kavrion`; si faltan, se omite.
