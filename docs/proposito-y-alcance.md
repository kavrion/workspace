# Propósito y alcance

Este repositorio es el workspace de build del kernel de X (Kavrion). Reúne
en un solo checkout la configuración Cargo, la toolchain pinneada, las
dependencias vendorizadas y los scripts necesarios para compilar y probar un
kernel compuesto por repositorios independientes.

## Qué es

- Un punto de entrada único para construir, testear y arrancar el kernel en
  QEMU/OVMF.
- Un workspace Cargo que agrega crates de varios repos mediante rutas
  `path = "../kernel-*"`.
- Un contrato de layout: los componentes se esperan en `repos/<repo>` y las
  librerías en `libs/<librería>`.
- El lugar donde viven la toolchain, `vendor/`, los scripts de sincronización e
  integración y la documentación del workspace.
- El MVP de X (Kavrion) se instala con raíz ext4, systemd 262, `systemd-boot` +
  KBI, branding X + Kavrion y `xpm`/`xpkg`/`xinstall`; LUKS y btrfs quedan
  fuera.

## Qué no es

- No es un monorepo. Cada componente conserva su repositorio, su historial y
  sus ramas.
- No usa submódulos. `repos/` y `libs/` se clonan aparte con
  `scripts/sync-repos.sh` y el `.gitignore` los excluye.
- No contiene el código del kernel ni sus documentos de diseño; eso vive en los
  repos de componentes.
- No es un repositorio de distribución ni un release firmado. La distribución
  de fuentes se genera con `cargo xtask dist`; la firma del release sigue
  pendiente.
- No tiene CI remota automática: las pruebas, builds y verificaciones se hacen
  en local. Los workflows de `.github/workflows/` quedan solo con disparo manual
  (`workflow_dispatch`); la matriz local es `scripts/ci-release-matrix.sh` y los
  fixtures pesados de laboratorio (`cache/`) siguen fuera de git.
- No incluye LUKS ni btrfs en el MVP: la raíz del sistema es ext4.

## Repos de componentes

El workspace compone 13 repositorios de Kavrion. La columna Cargo indica si el
crate participa en el workspace raíz.

| Repo | Responsabilidad | Miembro Cargo |
|---|---|---|
| `repos/kernel` | Composition root: syscalls, procesos, VFS, integración de drivers y stub UEFI. | Sí |
| `repos/kernel-abi` | Contrato ABI Linux: números de syscall, `errno`, structs y flags. | Sí |
| `repos/kernel-boot` | `BootInfo` y contrato de arranque UEFI. | Sí |
| `repos/kernel-core` | TCB: arquitectura, MMU/paging, IRQ, sincronización, CPU, FPU y DMA. | Sí |
| `repos/kernel-drivers` | PCIe, primitivas virtio, NVMe, xHCI y ACPI. | Sí |
| `repos/kernel-fs` | VFS y filesystems: tmpfs, procfs, devtmpfs, ext4, 9p, overlay y particiones. | Sí |
| `repos/kernel-gfx` | Framebuffer, DRM/KMS, input y compositor. | Sí |
| `repos/kernel-libs` | Librerías puras: cpio, ELF, PE, KMA, texto y terminal. | Sí |
| `repos/kernel-net` | Sockets, netlink `ROUTE`/`GENERIC`, ARP/IPv4/ICMP, UDP y TCP. | Sí |
| `repos/kernel-packaging` | Empaquetado `kavrion-kernel`, política, initramfs oficial, KBI, instalador `xinstall` y perfil `iso/` legado; los perfiles ISO oficiales viven en `mkxiso` (`profile/` online, `profile-full/` Hyprland). | No, sin manifiesto |
| `repos/kernel-tests` | Smokes e2e QEMU/OVMF, fixtures y laboratorio. | No, sin manifiesto |
| `repos/kernel-tools` | `xtask`: build, UEFI, imagen, QEMU, screenshot y dist. | Sí |
| `repos/kernel-user` | Runtime de usuario, init y shell. | Sí |

El workspace Cargo añade además `repos/kernel-libs/kma`, `libs/ext4-ro` y
`libs/free-list-alloc`. `repos/kernel-packaging` y `repos/kernel-tests` no
tienen `Cargo.toml`; `repos/xpm`, `repos/xpkg` y `repos/xpm-aur` tienen su
propio workspace y quedan fuera de la raíz.

## Repo de librerías

`libs/` es el checkout de `kavrion/libs`, un vivero de librerías puras que se
prueban aisladas antes de promocionarse a `kernel-libs` o a un repo propio.

| Librería | Responsabilidad | Miembro Cargo |
|---|---|---|
| `libs/ext4-ro` | Parser ext4 host-testeable, lectura y escritura acotada. | Sí |
| `libs/free-list-alloc` | Allocator de lista libre sobre arena estática. | Sí |

## Repo de dependencias vendorizadas

`vendor/` es el checkout de `kavrion/vendor`: `uefi 0.42.0` y 13 dependencias,
la única excepción a la regla de no usar crates externos. No es código de
Kavrion y cada crate conserva su licencia.

- Se clona con `scripts/sync-repos.sh`; la raíz del workspace lo ignora.
- `.cargo/config.toml` lo usa como fuente de crates para compilar sin red.
- El `Cargo.lock` del workspace fija las versiones; el repo debe coincidir.
- Solo lo usa el stub UEFI (`kernel`, feature `uefi`).
- El procedimiento de actualización está en
  `vendor/docs/actualizacion.md`.

## Herramientas y contexto

Los repos de herramientas viven en la organizacion `kavrion` y se clonan con
`scripts/sync-repos.sh`; los remotos historicos de `equislinux` no se
modifican desde el workspace.

| Ruta | Origen | Rama | Función |
|---|---|---|---|
| `repos/xpm` | `kavrion/xpm` | `dev` | Gestor de paquetes con la integracion Kavrion. |
| `repos/xpkg` | `kavrion/xpkg` | `dev` | Empaquetado de kernel, modulos y herramientas Kavrion. |
| `repos/xpm-aur` | `kavrion/xpm-aur` | `dev` | Helper AUR para xpm. |
| `mkxiso` | `kavrion/mkxiso` | `dev` | Generador oficial de ISO live de X (Kavrion), con perfiles `profile/` online y `profile-full/` Hyprland. |
| `kernel-meta` (privado) | `kavrion/kernel-meta` | `dev` | Contexto interno privado, ADRs y estándares. |

`xpm`, `xpkg` y `xpm-aur` no son miembros del workspace Cargo del kernel. Se
compilan con `scripts/repo-cargo.sh`, que ejecuta cargo desde un directorio
neutral para que el `vendor/` del workspace no sustituya crates.io.

## Modelo de dependencias

- Los crates de los componentes se enlazan con `path = "../kernel-*"`. El
  checkout esperado es `repos/<repo>`; `xtask` y los scripts asumen la raíz del
  workspace.
- No hay versiones publicadas de los componentes. Un build fuera de este layout
  requiere etiquetas o un registro y un cambio en esas dependencias.
- `vendor/` (repo `kavrion/vendor`) sustituye crates.io para el workspace raíz.
  Cualquier dependencia externa nueva debe estar vendorizada y actualizada
  junto con `Cargo.lock`.
- Los checkouts de integración no participan en `cargo test --workspace`; sus
  pruebas se ejecutan con el wrapper.

## Terminología

| Término | Significado |
|---|---|
| workspace | La raíz de este repositorio y su workspace Cargo. |
| repos de componentes | Los 13 repos de Kavrion clonados en `repos/`. |
| repo de librerías | `kavrion/libs`, clonado en `libs/`. |
| herramientas | `xpm`, `xpkg`, `xpm-aur` en `repos/` y `mkxiso` en `mkxiso/`. |
| kernel-meta | Contexto interno privado (`kavrion/kernel-meta`). |
| ESP | Directorio de trabajo que emula la partición de arranque. |
| KBI | Imagen EFI de Kavrion: `kernel.efi` con sección `.kavrion` que embebe `initramfs.cpio`; sustituye a la UKI de systemd-stub en el arranque con `systemd-boot`. |
| MVP | Alcance mínimo instalable: raíz ext4, systemd 262, `systemd-boot` + KBI y branding X + Kavrion, sin LUKS ni btrfs. |

El alcance de esta documentación es el workspace: sincronización, entorno,
build, smokes, estructura y estado. El diseño interno de cada subsistema se
consulta en la documentación técnica del repo correspondiente, indexada en
[`tecnica.md`](tecnica.md).
