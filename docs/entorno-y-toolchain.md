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
| Modelo de crates | `no_std` + `alloc` en kernel, servicios y librerías; `std` solo en `kernel-tools` y tests |
| Features de `kernel` | `default = ["abi-native"]` (native-only, sin `abi-linux`); `abi-linux = ["dep:abi-linux"]` para el perfil Arch-compat; `uefi = ["dep:uefi", "dep:free-list-alloc"]` para el stub |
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

`env.sh` añade `~/.cargo/bin` al `PATH` y exporta `KAVRION_WORKSPACE` (la raíz
detectada, sobreescribible si ya está definida). La salida esperada de
`rustc --version` empieza por `rustc 1.100.0`.

La primera compilación descarga la toolchain si rustup no la tiene instalada.
Después, el workspace Cargo no necesita red para resolver crates.
`scripts/repo-cargo.sh` fija `RUSTUP_TOOLCHAIN` con el canal de
`rust-toolchain.toml` cuando no está definido, de modo que los workspaces
propios (`xpm`, `xpkg`, `xpm-aur`) ejecutados desde un directorio neutral usan
la misma toolchain pinneada.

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
  sustitución de crates.io; el wrapper fija la toolchain pinneada desde
  `rust-toolchain.toml`. `mkxiso` es Bash independiente y `kernel-meta` es
  contexto privado.

## Requisitos de host

| Herramienta | Uso | Cuándo hace falta |
|---|---|---|
| `git`, `bash`, coreutils | Clonar y actualizar repos; ejecutar scripts. | Siempre. |
| rustup | Instalar y seleccionar Rust 1.100.0. | Siempre. |
| `qemu-system-x86_64` y OVMF | `cargo xtask run`, `screenshot` y smokes de `repos/tests`. | Para arrancar en VM. |
| `python3` | Smokes interactivos de `repos/tests/qemu/`. | Para la mayoría de smokes. |
| `e2fsprogs` | Crear y verificar imágenes ext4 (`mkfs.ext4`, `debugfs`, `e2fsck`). | Para smokes ext4, NVMe y particiones. |
| `fakeroot` | Laboratorio F6 y empaquetado local. | Para el laboratorio y el paquete. |

Herramientas opcionales para smokes concretos: `zstd` (sin él, `dist` usa gzip),
`objcopy`/`objdump` (constructor KBI), `sfdisk` y `sgdisk` (particiones),
`gcc`/`cc` (fixture pthread), `openssl`, `gpg` y `ldd` (smokes TLS/GPG). La
matriz omite con aviso algunos pasos si falta su fixture. Los requisitos exactos
están en
[`../repos/tests/qemu/README.md`](../repos/tests/qemu/README.md).

La construcción de la ISO online (`scripts/build-iso-online.sh` y `mkxiso`)
necesita además las dependencias de host listadas en
[`../mkxiso/README.md`](../mkxiso/README.md) (`xorriso`, `squashfs-tools`,
`dosfstools`/`mtools`, GRUB/SYSLINUX/systemd-boot, etc.), acceso a mirrors Arch
online y red para `xpm`/`xpm-aur`; para congelar paquetes online se usa
`KAVRION_ALA_DATE=YYYY/MM/DD` (Arch Linux Archive). El detalle operativo está
en [`build-y-pruebas.md`](build-y-pruebas.md) y en la documentación de
`mkxiso`.

OVMF se busca en las rutas habituales de la distribución (en Arch, el paquete
`edk2-ovmf`). Si los archivos están en otra ruta, los smokes de `repos/tests`
aceptan `OVMF_CODE` y `OVMF_VARS`.

## Directorios generados

Las compilaciones y el laboratorio escriben fuera del control de versiones:
`target/` (artefactos y logs), `esp/` (imagen UEFI e initramfs), `dist/` (tarball
de fuentes y sumas), `out/` (ISO online generada, por defecto
`out/kavrion-online-final5/`) y `cache/` (bootstrap Arch, imágenes ext4, imágenes qcow2
de la VM, shim, fixtures de userland, logs del laboratorio F6 y de
`cache/live-test/`, logs de la matriz de release y caché de xpm). La
responsabilidad y la política de versionado de cada ruta están en
[`estructura.md`](estructura.md).

## Features del kernel y perfiles

El crate `kernel` compone `kernel-services` y la personalidad nativa KNA-1
(`abi-native`) por defecto; la feature `abi-linux` es opcional y añade la
personalidad Linux y su dispatcher (`repos/abi-linux/src/dispatch`). El perfil
Arch-compat (UEFI/ISO/empaquetado) se construye con `--features uefi,abi-linux`
(lo hace `cargo xtask uefi`); el build nativo por defecto no compila ni enlaza
`abi-linux`. `repos/user` (`kernel-user`) es userland nativo KNA-1 sobre
`kavrion-abi` (sin `abi-linux` ni `kernel-services`); su antiguo runtime Linux
está en `abi_linux::user_runtime` (feature `user-runtime`).

## Red

`git clone`, `sync-repos.sh` y la instalación inicial de la toolchain necesitan
red. Con los repos clonados y Rust 1.100.0 instalado, el workspace Cargo compila
desde `vendor/`. `xpm`, `xpkg` y `xpm-aur` usan el cache normal de Cargo y
pueden necesitar red para sus propias dependencias. La ISO online necesita
acceso a mirrors Arch (o al Arch Linux Archive con `KAVRION_ALA_DATE`) y red
para los paquetes AUR; las fuentes y el detalle de los repositorios están en
[`../mkxiso/README.md`](../mkxiso/README.md). `kernel-meta` es privado
(`.local/kernel-meta`, rama `dev`) y requiere credenciales de GitHub con
acceso a `kavrion`; si faltan, se omite.
