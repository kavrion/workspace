# Propósito y alcance

Este repositorio es el workspace de build del kernel de X (Kavrion). Reúne
en un solo checkout la configuración Cargo, la toolchain pinneada, las
dependencias vendorizadas y los scripts necesarios para compilar y probar un
kernel compuesto por repositorios independientes.

## Qué es

- Un punto de entrada único para construir, testear y arrancar el kernel en
  QEMU/OVMF.
- Un workspace Cargo que agrega crates de varios repos mediante dependencias de
  path hermanas (`../abi`, `../abi-linux`, `../abi-native`, `../boot`,
  `../core`, `../fs`, `../net`, etc.); los packages `kernel-*` conservan su
  nombre aunque sus repos hayan perdido el prefijo `kernel-`.
- Un contrato de layout: los 16 repos de componentes se esperan en
  `repos/<repo>` y las librerías en `libs/<librería>`; `kernel` es native-only
  por defecto (init nativo KNA-1 en `native.rs`) y el perfil Arch-compat se
  construye con `--features abi-linux` (UEFI: `--features uefi,abi-linux`).
- El lugar donde viven la toolchain, `vendor/`, los scripts de sincronización e
  integración y la documentación del workspace.
- El MVP de X (Kavrion) se instala con raíz ext4, systemd 263, `systemd-boot` +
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

El workspace compone 16 repositorios de Kavrion. La columna Cargo indica si el
crate participa en el workspace raíz.

| Repo | Package | Responsabilidad | Miembro Cargo |
|---|---|---|---|
| `repos/kernel` | `kernel` | Composition root delgado: secuencia de arranque (`init.rs`), registro/enrutado de personalidades ABI (`abi.rs`), init nativo KNA-1 (`native.rs`), `panic.rs` y stub UEFI; reexporta los módulos de `kernel-services`. | Sí |
| `repos/abi` | `kavrion-abi` | Contrato neutral KNA-1: errores `KvError`, tipos/constantes neutrales (`Timespec`, escalares, `CLOCK_*`, `PeerCredentials`, `FileKind`/`FileMetadata`/`FsDirEntry`), flags, handles (`Handle`/`Rights`/`ObjectKind`/`HandleInfo`), capacidades, montaje, identidad, syscalls, `IpcHub`/colas/timers/VM/FS handles y memoria/IPC neutrales; sin `errno` Linux; 37 tests. `Timeval`, `Itimerval`, `Itimerspec`, `Termios`, `WinSize`, `Rlimit`, `UtsName`, `SockaddrIn`, `SigEvent` y `SignalfdSiginfo` viven en `repos/abi-linux/src/structs.rs`. | Sí |
| `repos/abi-linux` | `abi-linux` | Personalidad Linux x86_64 opcional (no default; 880 tests; `--no-default-features` 60): contrato Linux (`errno`, números de syscall, structs `repr(C)` incluidos `Timeval`/`Itimerval`/`Itimerspec`/`Termios`/`WinSize`/`Rlimit`/`UtsName`/`SockaddrIn`/`SigEvent`/`SignalfdSiginfo`, flags, capabilities `CAP_*`, señales, sockets, `statfs`, cuotas), `convert`, `LinuxPersonality`, motor seccomp (`repos/abi-linux/src/seccomp/`), codec de frame de señal (`repos/abi-linux/src/signal_frame.rs`), `repos/abi-linux/src/security_uapi/`, `repos/abi-linux/src/linux_entry.rs` (`AllowUser`, `LINUX_FMASK=0x257fd5`), vistas Linux `repos/abi-linux/src/linux_views/` (`proc`, `sysfs` con parser `uevent`, `cgroup2`, `devfs` con catálogo Linux, `devpts`, `kmsg`, `uapi`), runtime Linux `repos/abi-linux/src/user_runtime/` (feature `user-runtime`) y dispatcher Linux `repos/abi-linux/src/dispatch/` (uAPI y traducción Linux de red/netlink, `dispatch/io/loop_device.rs`, `dispatch/net/ping_group_range.rs` —incluido `netlink/route/linux.rs`—, DRM/input —incluido `drm/master.rs`—, proceso/prioridad/cred/exec/ELF64, montajes/fd seals, consola, namespace, ioctls `BLK*`, poll/select, SysV IPC, time y klog) tras la feature `kernel-adapter` (default del crate). `dispatch::install_kernel_hooks()` (incluye `io::install_device_policy()` para nodos DRM) y `linux_views::install()` registran hooks y vistas. Incluye manifiesto `abi-linux.toml` (`contract_tests=60`, `adapter_tests=820`) y `PKGBUILD` de `kavrion-abi-linux`. 880 tests (60 contrato + 820 adaptador; 60 con `--no-default-features`). | Sí |
| `repos/abi-native` | `abi-native` | Personalidad nativa KNA-1 por defecto: `NativePersonality` y descriptor `AbiDescriptor::NATIVE` (`kna-1`); 3 tests. | Sí |
| `repos/boot` | `kernel-boot` | `BootInfo` y contrato de arranque UEFI. | Sí |
| `repos/core` | `kernel-core` | TCB: arquitectura (fachada neutral `core/src/arch.rs`), MMU/paging, IRQ, sincronización, CPU, FPU, DMA, copias usuario fault-tolerant (`user_copy`), acceso físico seguro (`phys`), mapper MMIO (`mmio_mapper`), política W^X configurable con `DEFAULT_POLICY = Strict` y entrada syscall configurable; 252 tests de lib + 29 de arquitectura. | Sí |
| `repos/drivers` | `kernel-drivers` | PCIe, primitivas virtio, NVMe, xHCI, ACPI y drivers de hardware; tablas HID→neutral, `FirmwarePaths` neutral (default sin raíces; política Linux en `abi-linux`) y VT-d con dominios estrictos por bus/dispositivo (e1000e/NVMe/xHCI, faults, RMRR/ATSR); 406 tests. | Sí |
| `repos/fs` | `kernel-fs` | VFS y filesystems neutrales: tmpfs (modo raíz neutral `0o755`; perfil Linux `mode=1777` en `abi-linux`), contenedores/hooks de vistas (procfs/sysfs/devfs/devpts/cgroup2) con fallbacks neutrales vacíos, ext4 (campo de dispositivo neutral), 9p (codec wire `9P2000.L` aislado), overlay, ISO9660, SquashFS y particiones; 289 tests. | Sí |
| `repos/gfx` | `kernel-gfx` | Framebuffer, modelos neutrales DRM/KMS e input (sin keymap Linux), compositor y texto; 91 tests (65 unit + 26 integración). | Sí |
| `repos/libs` | `kernel-libs` | Librerías puras: cpio, ELF, PE, KMA, texto y terminal; incluye fuzz determinista de parsers (`tests/parser_fuzz.rs`); 62 tests. | Sí |
| `repos/net` | `kernel-net` | Pila neutral (`network` y `netlink::route` con modelo/estado neutral), sockets, netlink, ARP/IPv4/ICMP, UDP y TCP; sin tablas numéricas rtnetlink/IFF ni `convert.rs` (traducción Linux en `abi-linux/src/dispatch/net/netlink/route/linux.rs`); 169 tests (82 unit + 87 integración). | Sí |
| `repos/packaging` | packaging | Empaquetado `kavrion-kernel`, política, initramfs oficial, KBI, instalador `xinstall` y perfil `iso/` legado; los perfiles ISO oficiales viven en `mkxiso` (`profile/` online, `profile-full/` Hyprland). | No, sin manifiesto |
| `repos/services` | `kernel-services` | Servicios neutrales del kernel: procesos, fd, VFS, consola (con `console/keymap.rs` para el keymap ASCII/terminal), red, DRM, input, almacenamiento, drivers integrados, `user_mem`, `console_io`, `timer`, `poll_support`, `select`, `sysvipc`, `init`, APIs neutrales (`kernel_net::network`, `SocketOption*`, `AuxData`/`SocketRights`, `TerminalConfig`, `Readiness`/`Interest`/`EpollOp`, `Resource`/`ResourceLimit`, `SignalOrigin`, `SealSet`/`SealCodec`, `EventfdFlags`, `NamespaceKind`, hooks `InputDeviceOps`/`InputEventCodec`/`DrmIoctlHook`/`DrmEventCodec`/`ImageFormat`/`AuxvProfile`/`ExecPolicyHook`, `set_priority_weight_hook`, `set_exec_map_policy`, `set_pending_address_writer`, hooks de VFS/mount/socket) y feature `test-support`; sin dependencia de capas ABI (input neutral en `input/model.rs`, memoria VMA en `process/mm/memory.rs`, `user_mem` con commit explícito, IOMMU estricto, ASLR usuario); 773 tests. | Sí |
| `repos/tests` | tests | Smokes e2e QEMU/OVMF, fixtures y laboratorio; fuentes Linux en `repos/tests/userland/linux/` (enlaces simbólicos de scripts en `userland/`) y `build.sh` gateado (`KAVRION_ABI=linux` o `KAVRION_BUILD_LINUX_FIXTURES=1`; por defecto rc=2); `linux/compositor.rs` define su uAPI DRM Linux local y compila en el build explícito. | No, sin manifiesto |
| `repos/tools` | `kernel-tools` | `xtask`: build, UEFI (compat con `--features uefi,abi-linux`), imagen, QEMU, screenshot, dist y `kma-sign`; 6 tests. | Sí |
| `repos/user` | `kernel-user` | Userland nativo KNA-1 mínimo (`kavrion-abi` only): runtime de syscalls neutrales, `init`, shell y esqueleto de compositor; 22 tests. El runtime Linux vive en `abi_linux::user_runtime`. | Sí |

El workspace Cargo añade además `repos/libs/kma`, `libs/ext4-ro` y
`libs/free-list-alloc`. `repos/packaging` y `repos/tests` no
tienen `Cargo.toml`; `repos/xpm`, `repos/xpkg` y `repos/xpm-aur` tienen su
propio workspace y quedan fuera de la raíz. Los nombres de crate/package
`kernel-*` no cambiaron con el renombrado de repositorios: `repos/core` sigue
siendo `kernel-core`, `repos/fs` `kernel-fs`, `repos/libs` `kernel-libs`, etc.

## Repo de librerías

`libs/` es el checkout de `kavrion/libs-incubator`, un vivero de librerías puras que se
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
| `.local/kernel-meta` (privado) | `kavrion/meta` | `dev` | Contexto interno privado, ADRs y estándares. |

`xpm`, `xpkg` y `xpm-aur` no son miembros del workspace Cargo del kernel. Se
compilan con `scripts/repo-cargo.sh`, que ejecuta cargo desde un directorio
neutral para que el `vendor/` del workspace no sustituya crates.io.

## Modelo de dependencias

- Los crates de los componentes se enlazan con dependencias de path hermanas
  (`../abi`, `../abi-linux`, `../abi-native`, `../boot`, `../core`, ...). El
  checkout esperado es `repos/<repo>`; `xtask` y los scripts asumen la raíz del
  workspace.
- Grafo ABI: `kavrion-abi` (`repos/abi`) no depende de nada; `abi-native`
  depende solo de `kavrion-abi`; `abi-linux` depende de `kavrion-abi` y, con la
  feature `kernel-adapter` (default del crate), opcionalmente de `kernel-core`
  y `kernel-services`; `kernel-core`, `kernel-fs`, `kernel-net` y
  `kernel-services` dependen de `kavrion-abi`; `kernel-drivers` depende de
  `kernel-core` y `kernel-gfx::input`; `kernel-services` compone `kernel-boot`,
  `kernel-core`, `kernel-fs`, `kernel-net`, `kernel-drivers`, `kernel-gfx` y
  `kernel-libs`; `kernel-user` depende solo de `kavrion-abi` (userland nativo
  KNA-1; el runtime Linux está en `abi_linux::user_runtime`); y `kernel`
  compone `kavrion-abi`, `abi-native` siempre, `kernel-services` y `abi-linux`
  solo con la feature opcional `abi-linux` (default native-only; el perfil
  Arch-compat la activa).
  Ningún servicio depende de `kernel-abi`, `abi-linux` ni `abi-native`.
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
| repos de componentes | Los 16 repos de Kavrion clonados en `repos/` (`scripts/repos.list`, rama `dev`). |
| repo de librerías | `kavrion/libs-incubator`, clonado en `libs/`. |
| herramientas | `xpm`, `xpkg`, `xpm-aur` en `repos/` y `mkxiso` en `mkxiso/`. |
| kernel-meta | Contexto interno privado (`kavrion/meta` en `.local/kernel-meta`). |
| ESP | Directorio de trabajo que emula la partición de arranque. |
| KBI | Imagen EFI de Kavrion: `kernel.efi` con sección `.kavrion` que embebe `initramfs.cpio`; sustituye a la UKI de systemd-stub en el arranque con `systemd-boot`. |
| MVP | Alcance mínimo instalable: raíz ext4, systemd 263, `systemd-boot` + KBI y branding X + Kavrion, sin LUKS ni btrfs. |

El alcance de esta documentación es el workspace: sincronización, entorno,
build, smokes, estructura y estado. El diseño interno de cada subsistema se
consulta en la documentación técnica del repo correspondiente, indexada en
[`tecnica.md`](tecnica.md).
