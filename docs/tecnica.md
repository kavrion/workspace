# Documentación técnica

El README raíz ya no contiene el detalle técnico del kernel. Cada componente
mantiene su propio `docs/tecnica.md` y `docs/estructura.md`; esta página es el
índice para llegar a esas fuentes sin duplicarlas.

Los enlaces a `repos/`, `libs/`, `vendor/` y `mkxiso/` resuelven después de
ejecutar `./scripts/sync-repos.sh`. El workspace compone 16 repos de
componentes en `repos/` (incluido `repos/services`); `xpm`, `xpkg`, `xpm-aur`,
`mkxiso` y el contexto privado `kernel-meta` (`kavrion/meta`) se clonan
con el mismo script.

## Documentos de este workspace

| Tema | Documento |
|---|---|
| Propósito, componentes y terminología | [`proposito-y-alcance.md`](proposito-y-alcance.md) |
| Árbol, artefactos y límites | [`estructura.md`](estructura.md) |
| Toolchain, targets y `vendor/` | [`entorno-y-toolchain.md`](entorno-y-toolchain.md) |
| Build, `xtask`, QEMU y smokes | [`build-y-pruebas.md`](build-y-pruebas.md) |
| Estado, ramas y pendientes | [`estado-y-roadmap.md`](estado-y-roadmap.md) |
| Licencia | [`licencia.md`](licencia.md) |

## Por componente

Los nombres de package `kernel-*` conservan el prefijo aunque su repositorio
haya perdido el `kernel-` en `repos/`.

| Componente / package | Repo | Índice técnico | Estructura |
|---|---|---|---|
| `kernel` | `repos/kernel` | [`repos/kernel/docs/tecnica.md`](../repos/kernel/docs/tecnica.md) | [`repos/kernel/docs/estructura.md`](../repos/kernel/docs/estructura.md) |
| `kavrion-abi` | `repos/abi` | [`repos/abi/docs/tecnica.md`](../repos/abi/docs/tecnica.md) | [`repos/abi/docs/estructura.md`](../repos/abi/docs/estructura.md) |
| `abi-linux` | `repos/abi-linux` | [`repos/abi-linux/docs/tecnica.md`](../repos/abi-linux/docs/tecnica.md) | [`repos/abi-linux/docs/estructura.md`](../repos/abi-linux/docs/estructura.md) |
| `abi-native` | `repos/abi-native` | [`repos/abi-native/docs/tecnica.md`](../repos/abi-native/docs/tecnica.md) | [`repos/abi-native/docs/estructura.md`](../repos/abi-native/docs/estructura.md) |
| `kernel-boot` | `repos/boot` | [`repos/boot/docs/tecnica.md`](../repos/boot/docs/tecnica.md) | [`repos/boot/docs/estructura.md`](../repos/boot/docs/estructura.md) |
| `kernel-core` | `repos/core` | [`repos/core/docs/tecnica.md`](../repos/core/docs/tecnica.md) | [`repos/core/docs/estructura.md`](../repos/core/docs/estructura.md) |
| `kernel-drivers` | `repos/drivers` | [`repos/drivers/docs/tecnica.md`](../repos/drivers/docs/tecnica.md) | [`repos/drivers/docs/estructura.md`](../repos/drivers/docs/estructura.md) |
| `kernel-fs` | `repos/fs` | [`repos/fs/docs/tecnica.md`](../repos/fs/docs/tecnica.md) | [`repos/fs/docs/estructura.md`](../repos/fs/docs/estructura.md) |
| `kernel-gfx` | `repos/gfx` | [`repos/gfx/docs/tecnica.md`](../repos/gfx/docs/tecnica.md) | [`repos/gfx/docs/estructura.md`](../repos/gfx/docs/estructura.md) |
| `kernel-libs` | `repos/libs` | [`repos/libs/docs/tecnica.md`](../repos/libs/docs/tecnica.md) | [`repos/libs/docs/estructura.md`](../repos/libs/docs/estructura.md) |
| `kernel-net` | `repos/net` | [`repos/net/docs/tecnica.md`](../repos/net/docs/tecnica.md) | [`repos/net/docs/estructura.md`](../repos/net/docs/estructura.md) |
| `kernel-services` | `repos/services` | [`repos/services/docs/tecnica.md`](../repos/services/docs/tecnica.md) | [`repos/services/docs/estructura.md`](../repos/services/docs/estructura.md) |
| `packaging` | `repos/packaging` | [`repos/packaging/docs/tecnica.md`](../repos/packaging/docs/tecnica.md) | [`repos/packaging/docs/estructura.md`](../repos/packaging/docs/estructura.md) |
| `tests` | `repos/tests` | [`repos/tests/docs/tecnica.md`](../repos/tests/docs/tecnica.md) | [`repos/tests/docs/estructura.md`](../repos/tests/docs/estructura.md) |
| `kernel-tools` | `repos/tools` | [`repos/tools/docs/tecnica.md`](../repos/tools/docs/tecnica.md) | [`repos/tools/docs/estructura.md`](../repos/tools/docs/estructura.md) |
| `kernel-user` | `repos/user` | [`repos/user/docs/tecnica.md`](../repos/user/docs/tecnica.md) | [`repos/user/docs/estructura.md`](../repos/user/docs/estructura.md) |

Subcrate KMA:
[`repos/libs/kma/docs/README.md`](../repos/libs/kma/docs/README.md).

Librerías en incubación:

| Librería | Documento |
|---|---|
| `libs/` | [`libs/README.md`](../libs/README.md) |
| `libs/ext4-ro` | [`libs/ext4-ro/README.md`](../libs/ext4-ro/README.md) |
| `libs/free-list-alloc` | [`libs/free-list-alloc/README.md`](../libs/free-list-alloc/README.md) |

## Referencias operativas

| Tema | Documento |
|---|---|
| Catálogo de smokes, requisitos y variables | [`repos/tests/qemu/README.md`](../repos/tests/qemu/README.md) |
| Comandos de `xtask` | [`repos/tools/docs/comandos.md`](../repos/tools/docs/comandos.md) |
| Empaquetado y release | [`repos/packaging/docs/README.md`](../repos/packaging/docs/README.md) |
| Instalador e ISO | [`repos/packaging/docs/instalador-y-iso.md`](../repos/packaging/docs/instalador-y-iso.md) (perfil legado) y [`repos/packaging/docs/build-e-instalacion.md`](../repos/packaging/docs/build-e-instalacion.md) |
| Validación local y matriz de release | [`repos/tests/ci/README.md`](../repos/tests/ci/README.md) |
| Dependencias vendorizadas | [`vendor/docs/README.md`](../vendor/docs/README.md) |
| `xpm`, `xpkg` y `xpm-aur` | [`repos/xpm/docs/README.md`](../repos/xpm/docs/README.md), [`repos/xpkg/docs/README.md`](../repos/xpkg/docs/README.md) y [`repos/xpm-aur/README.md`](../repos/xpm-aur/README.md) |
| `mkxiso` (generador de ISO) | [`mkxiso/README.md`](../mkxiso/README.md) |

## Cierre A–E y extracción Linux completada (2026-12-30)

- La extracción A6 está cerrada: `repos/core`, `repos/services`, `repos/fs`,
  `repos/net`, `repos/gfx`, `repos/drivers` no tienen ABI Linux propia; la
  traducción/vistas/uAPI viven en `repos/abi-linux`. El guard
  `repos/core/tests/architecture.rs` tiene 29 tests (grafo/imports, 0 `unsafe`
  producción fuera del TCB, CFS, VFS, net, sysfs, ELF, DRM, input y hooks).
- Nuevos módulos/APIs: `core/src/{user_copy,phys,mmio_mapper}.rs` (copias
  usuario fault-tolerant/direct-map, acceso físico seguro, mapper MMIO en el
  TCB); `services/src/input/model.rs`, `services/src/process/mm/{memory,file_access_tests}.rs`
  (input neutral, memoria VMA); `abi-linux/src/dispatch/io/loop_device.rs` y
  `abi-linux/src/dispatch/net/ping_group_range.rs`; `mmio_mapper` de services
  queda como wrapper que registra el hook de frames.
- Seguridad: H7 (`user_copy`/SMAP estricto), H8 (`mmio_mapper` en core), M2
  entropía/`AT_RANDOM`, IOMMU/DMA estricto por dispositivo
  (e1000e/NVMe/xHCI + context tables por bus, fault polling, RMRR/ATSR), ASLR
  usuario y fuzz determinista de parsers (`repos/libs/tests/parser_fuzz.rs`,
  `repos/net/tests/dhcp_fuzz.rs`). KASLR fuerte queda pendiente documentado.
- Correcciones de syscalls/proc-fd: `fd_reopen`/`O_EMPTYPATH`,
  `execveat`, inotify/mount/utimensat por `/proc/self/fd/N`, overlay xattrs
  tolerante a SquashFS, y `proc_fd_recorded_target` para xattrs/stat
  (`systemd-tmpfiles --create` rc=0); tests de regresión en services/abi-linux.
- Validación vigente: 3251 tests host (0 failed, 7 ignored), fmt/clippy
  host/bare-metal/UEFI, builds release, cargo tree, packaging, userland build
  Linux, QEMU boot 8G/compositor/IOMMU-IR/IOMMU, libvirt `live`/`auto`/`installed`
  y doble build ISO reproducible `final5`/`final6`; detalles y evidencia en
  `.local/kernel-meta/HANDOFF.md`, `.local/kernel-meta/stage-state.md` y
  `.local/tmp/final5-live/`.

## Refactor ABI, extracción/neutralización de semántica Linux residual y KNA-1 (2026-12-29)

- `repos/abi` (`kavrion-abi`, 37 tests) es el contrato neutral KNA-1 sin
  dependencias: `KvError`/`KvResult` con 60 variantes semánticas y códigos
  propios `-0x1000_0000-code` (sin `errno` Linux), tipos neutrales (`Timespec`,
  escalares, `CLOCK_*`, `PeerCredentials`), flags, capacidades, montaje,
  identidad de producto (sin `SYSNAME`), handles (`Handle`/`Rights`/
  `ObjectKind`/`HandleInfo`), `IpcHub`/colas/timers/VM/FS handles,
  `FileKind`/`FileMetadata`/`FsDirEntry`, `VmMapRequest`/`TimerSpec`,
  `AbiId`/`AbiDescriptor`/`AbiPersonality`, tabla de syscalls KNA-1
  (`0..=25`, `NEXT=26`) y features `HANDLES|IPC|EVENT_QUEUE|HANDLE_FS|TIMERS|
  VM|CONSOLE|TIME`. `Timeval`/`Itimerval`/`Itimerspec`/`Termios`/`WinSize`/
  `Rlimit`/`SignalfdSiginfo`/`UtsName`/`SockaddrIn`/`SigEvent` ya no viven en
  neutral: están en `repos/abi-linux/src/structs.rs`.
- `repos/services` (`kernel-services`, 773 tests) contiene los servicios
  neutrales (procesos, fd, VFS, consola, red, DRM, input, almacenamiento,
  drivers integrados, `user_mem`, `console_io`, `timer`, `poll_support`,
  `select`, `sysvipc`, `init`) con APIs `KernelError`/`KernelResult`
  (`KvError` de `kavrion-abi`) y sin constantes ni structs Linux/`errno` en los
  dominios extraídos. Modelo neutral: red (`kernel_net::network`,
  `SocketOption*`, `AuxData`/`SocketRights`, `ShutdownHow`,
  `MessageSocket`/`NetlinkOption`), input/DRM (`EventType`/`InputEvent` sin
  layout Linux, `InputDeviceOps`/`InputEventCodec`/`DrmIoctlHook`/
  `DrmEventCodec`), proceso/exec/señales (RLIMIT `Resource`/`ResourceLimit`,
  `WaitSelector`/`WaitOptions`/`Wait4Options`/`ProcessExitStatus`,
  `SignalOrigin`, `MaskOperation`, `TimerNotification`, hooks
  `ImageFormat`/`AuxvProfile`/`ScriptInvocationHook`, `ExecPolicyHook`/
  `FilePrivilegeReader`/`PrivilegePolicy`), VFS/montajes (`MountRequest`/
  `UmountRequest`, `MountFlags` con `NOSYMFOLLOW`), terminal
  (`TerminalConfig`/`ControlChar(s)`/`WindowSize`/`FlushQueue`), poll/select
  (`Readiness`/`Interest`/`EpollOp`), SysV IPC solo tipos/hooks y klog ring
  (`LogRecord`). La pasada actual añade/consolida hooks y extracciones:
  `process::vma::{set_exec_map_policy, clear_exec_map_policy}`; scheduler con
  niveles/pesos neutrales y `set_priority_weight_hook` (la tabla CFS Linux
  está en `abi-linux/src/dispatch/process/priority.rs`); `core/src/arch.rs`
  como fachada neutral de arquitectura; `set_socket_node_mode_hook`; hooks
  `set_root_layout_hook`/`set_virtual_mount_hook`/`set_unmount_hook`/
  `set_mount_authorization_hook`/`set_mknod_authorization_hook`;
  `set_pending_address_writer`/`PendingPeerAddress`; `SealSet`/`SealCodec`;
  `EventfdFlags`; `NamespaceKind`; `fd_block_device`; `Inode::is_terminal()`;
  `FsContextHook`. Hooks neutrales previos: `process::result`
  (`AbiResultEncoder`, `set_result_encoder`, `encode_result`,
  `complete_slot_result`, `complete_slot_value`), `process::policy`
  (`no_new_privs`, `set_policy_reset_hook`/`set_policy_inherit_hook`,
  `force_policy_trap`, `terminate_current_for_policy`), señales
  (`set_signal_frame_hooks`), `waitid`/`wait4`, `rt_sigtimedwait`/signalfd,
  inotify (`NotifyMask`, `set_notify_codec`) y timerfd. La personalidad ABI se
  cachea en `CURRENT_ABI: AtomicU16` (`repos/services/src/process/table.rs`,
  `publish_current_abi`). La feature `test-support = []` expone helpers de
  prueba; `abi-linux` la usa como dev-dependency y hace `pub use
  kernel_services`. Depende solo de `kavrion-abi`, `kernel-boot`, `kernel-core`,
  `kernel-fs`, `kernel-net`, `kernel-drivers`, `kernel-gfx` y `kernel-libs`; no
  depende de `abi-linux`, `abi-native` ni `kernel`.
- `repos/abi-linux` (`abi-linux`, 880 tests con `kernel-adapter`: 60 de contrato + 820 de adaptador; 60 standalone con `--no-default-features`) es la
  personalidad Linux opcional no default: contrato Linux (errno, números de
  syscall, structs locales incluidos `Timeval`/`Itimerval`/`Itimerspec`/
  `Termios`/`WinSize`/`Rlimit`/`SignalfdSiginfo`/`UtsName`/`SockaddrIn`/
  `SigEvent`, flags Linux-only, `CAP_*`, señales, sockets, `statfs`, cuotas,
  `SYSNAME="Linux"`), `convert` (`KvError` <-> `Errno`), `LinuxPersonality`,
  motor seccomp BPF, codec Linux del frame de señal
  (`repos/abi-linux/src/signal_frame.rs`), `security_uapi/`, `linux_entry.rs`
  (layout Linux/`LINUX_FMASK=0x257fd5`/hook int80/`AllowUser`), vistas Linux
  `linux_views/` (`proc`, `sysfs` con parser `uevent`, `cgroup2`, `devfs` con
  catálogo Linux, `devpts`, `kmsg`, `uapi`) y dispatcher Linux `dispatch/`
  (adaptador fino sobre `kernel-services`). Aloja la uAPI y traducción Linux
  extraída: `dispatch/net/{sockopt_uapi,cmsg,unix_addr,netlink_uapi,
  netlink/{wire,generic,uevent,route/**}}` (con
  `netlink/route/linux.rs` como traductor de rutas), `dispatch/io/{input,drm}`
  (incluido `drm/master.rs` para master/auth y `io::install_device_policy()`
  para nodos DRM), `dispatch/io/console.rs`, `dispatch/io.rs` (ioctls `BLK*`),
  `dispatch/process/{rlimit,priority,exec/{linux_elf,auxv}}`,
  `dispatch/process/exec_format.rs`, `dispatch/cred.rs`,
  `dispatch/fs/{mount,mount_api,fd_seals,meta}`,
  `dispatch/namespace.rs`, `dispatch/misc.rs`, `dispatch/net.rs`,
  `dispatch/poll.rs`/`select.rs`, `dispatch/sysvipc/{uapi,message,semaphore}.rs`,
  `dispatch/time/{itimer,posix}.rs` y `dispatch/io/input/{hid,firmware}.rs`.
  `dispatch::install_kernel_hooks()` instala result encoder, hooks de política
  seccomp, `security_uapi`, `waitid`/`wait4`, signal-wait, signalfd, inotify,
  poll/select, SysV IPC, signal-frame, política W^X/VMA, CFS, credenciales,
  `umask`, mounts/hooks VFS y `io::install_device_policy()`;
  `linux_views::install()` instala las vistas Linux; `repos/kernel/src/init.rs`
  llama a ambos en el bloque compat. La feature `kernel-adapter` (default del
  crate) añade `kernel-core` y `kernel-services`; `user-runtime` (default)
  activa `repos/abi-linux/src/user_runtime/`; `--no-default-features` deja el
  contrato standalone (50 tests). Incluye manifiesto `abi-linux.toml`
  (schema 1, `default=false`, `contract_tests=60`, `adapter_tests=820`) y
  `PKGBUILD` de `kavrion-abi-linux` que instala
  `/usr/lib/kavrion/abis/abi-linux/manifest.toml`.
- `repos/abi-native` (`abi-native`) es la personalidad KNA-1 por defecto:
  `NativePersonality` con descriptor `AbiDescriptor::NATIVE` (`kna-1`) y
  `error_value = KvError::as_status()`. 3 tests.
- Grafo: `kernel-core`, `kernel-fs`, `kernel-net` y `kernel-services` dependen
  de `kavrion-abi`; `kernel-drivers` depende de `kernel-core` y
  `kernel-gfx::input`; `kernel-gfx`/`kernel-libs` no dependen de ninguna capa
  ABI; `abi-linux` depende solo hacia dentro (`kavrion-abi`, y opcionalmente
  `kernel-core`/`kernel-services`); `kernel` declara `abi-native` en default y
  `abi-linux` como dependencia opcional tras la feature `abi-linux`.
  `repos/core/tests/architecture.rs` (29 tests) fija el grafo, prohíbe
  `kernel-abi`/`abi-linux`/`abi-native` y tokens ABI en las fuentes de servicio,
  escanea `kernel-services` además de los servicios, elimina comentarios/tests
  antes de comprobar tokens, valida imports reales y añade checks positivos/
  negativos de scheduler CFS, fachada arch, ELF64, DRM master/auth, VFS mount/
  socket/state, net wire/IFF, sysfs/devfs/uevent, ext4 dev_t, tmpfs mode, 9P,
  gfx input/DRM, firmware, HID, fixtures gateadas, default `Strict`, FD flags/
  ioctls de bloque, direcciones pendientes, device numbers neutrales y modo
  tmpfs Linux en abi-linux.
- `repos/kernel/src/abi.rs` registra `NativePersonality` siempre y
  `LinuxPersonality` solo con `#[cfg(feature = "abi-linux")]`, en una tabla
  estática (sin locks ni allocations) y enruta por `AbiId` de la tarea
  (`Process.abi_id`, herencia en fork/clone, `current_abi_id`/
  `set_current_abi_id`, `dispatch_for`/`dispatch_current`); `dispatch_current`
  hace match directo (`NATIVE => native_dispatch`, `LINUX => abi_linux::dispatch::dispatch`)
  sin trait object. `repos/kernel/src/init.rs` registra
  `crate::abi::dispatch_current` y `set_result_encoder(crate::abi::encode_result)`;
  en el bloque compat llama `abi_linux::linux_entry::install()`,
  `abi_linux::dispatch::install_kernel_hooks()` y
  `abi_linux::linux_views::install()`; en nativo instala
  `SyscallEntryLayout::NEUTRAL` y `WriteExecutePolicy::Strict`. El dispatcher
  nativo KNA-1 implementa VERSION, EXIT, YIELD, TASK_SELF, CONSOLE_WRITE,
  TIME_MONOTONIC, TIME_REALTIME, HANDLE_CLOSE/DUP/INFO, CHANNEL_CREATE/SEND/
  RECV, EVENT_WAIT, VM_CREATE/MAP/UNMAP/PROTECT, FS_OPEN/READ/WRITE/STAT/
  READDIR y TIMER_CREATE/SET; solo `TASK_SPAWN` queda reservado con
  `NotSupported`. `EVENT_WAIT` espera con `yield_current` y deadline; canales
  sin transferencia de handles (flags HANDLES/CLOSE -> `NotSupported`); VM
  anónimo privado con W^X estricto/FIXED/LAZY, sin SHARED/RESERVE/GUARD ni
  unmap/protect parciales; FS solo ficheros regulares/directorios, buffers
  64 KiB, path 4096; tabla global 32 handles/4 canales/8 timers/16 mappings.
  El build por defecto es native-only: `cargo tree -p kernel` no incluye
  `abi-linux`; sin la feature, `init.rs` ejecuta `crate::native::run(console)`
  (banner `X (Kavrion): KNA-1 native init` y consola de línea `help/version/
  info/echo` sobre `console_io`). El perfil Arch-compat activa la feature
  `abi-linux` (el `xtask uefi` compila con `--features uefi,abi-linux`),
  inicializa procesos y fija PID 1 a `AbiId::LINUX`; el default de tareas en
  `kernel-services` es `AbiId::NATIVE`. `kernel-user` depende solo de
  `kavrion-abi`; `kernel-user` tiene 22 tests y su antiguo runtime Linux vive
  en `abi_linux::user_runtime` (feature `user-runtime`).
- `kernel-core` (252 tests de lib + 29 de arquitectura) configura la entrada
  syscall con `SyscallEntryLayout`/`RegisterSlot`/`NEUTRAL_FMASK`/
  `set_entry_layout`, la fachada neutral `core/src/arch.rs` y la política W^X
  con `WriteExecutePolicy::{Strict,AllowUser}` y hooks
  `set_write_execute_policy`/`write_execute_allowed`/`check_write_execute`;
  `DEFAULT_POLICY = Strict` (solo `abi-linux/src/linux_entry.rs` instala
  `AllowUser`), mientras que el kernel nativo instala `Strict`. `int 0x80` es
  neutral con `set_int80_hook`/`clear_int80_hook` (`Int80Hook`, fallback
  `KernelError::NotSupported.as_status()`); `linux_entry.rs` instala
  `LINUX_FMASK=0x257fd5`, `LINUX_ENTRY_LAYOUT`, hook int80 y `AllowUser`.
- `kernel-fs` (289 tests) conserva contenedores VFS neutrales y hooks
  (`set_root_hook`, `ProcIdentity`/`set_proc_identity`, `DevPtsConventions`,
  `StaticLink`, `DevCatalog`, snapshots sysfs/input/net/DRM/VT y hooks
  cgroup2) con fallbacks neutrales vacíos (`repos/fs/src/sysfs/fallback.rs`
  sin catálogo Linux; `repos/fs/src/devfs/catalog.rs` con números/fallback
  neutros); el parser/validación `uevent` Linux y el catálogo Linux de devfs
  viven en `abi-linux/src/linux_views/`; las vistas Linux completas y sus 130+
  tests están en `repos/abi-linux/src/linux_views/`. `9P2000.L` y la tabla de
  errores wire están aislados como codec en `repos/fs/src/ninep/wire.rs`; ext4
  usa `ext4_device_field(major, minor)` neutral y `vfs::device_number` con
  empaquetado neutral (conversión Linux `encode_linux_dev` en
  `abi-linux/src/dispatch/fs/meta.rs`); tmpfs usa modo raíz neutral `0o755` y
  el perfil Linux inyecta `mode=1777` en `abi-linux/src/dispatch/fs/mount.rs`.
  `kernel-net` (169 tests = 82 unit + 87 integración) expone
  `kernel_net::network`/`netlink::route` como modelo/estado neutral sin tablas
  numéricas rtnetlink/IFF ni `repos/net/src/network/convert.rs`; la traducción
  Linux está en `repos/abi-linux/src/dispatch/net/netlink/route/linux.rs` y
  `repos/services/src/net/route.rs` convierte semánticamente. `kernel-gfx` (91
  tests = 65 unit + 26 integración) mantiene modelos neutrales de input/DRM;
  el keymap ASCII/terminal tipo evdev está en
  `repos/services/src/console/keymap.rs`; master/auth DRM está en
  `repos/abi-linux/src/dispatch/io/drm/master.rs` y los números de nodo se
  instalan con `io::install_device_policy()`; `kernel-drivers` (406 tests)
  traduce HID→neutral y expone `FirmwarePaths` neutral inyectable (default sin
  `/lib/firmware`; la política Linux la instala `abi-linux`). `kernel-libs`
  tiene 62 tests, `kernel-boot` 3, `kernel-user` 22, `kernel-tools` 6, y
  `kernel-user` es userland nativo KNA-1 mínimo sobre `kavrion-abi`.
- Fixtures de `repos/tests`: los fuentes Linux x86_64 se movieron a
  `repos/tests/userland/linux/` (`*.rs`, `pthread.c`, `gpg-smoke.sh`,
  `tls-smoke.sh`, `xpm-*.sh`) con enlaces simbólicos de scripts en la raíz de
  `userland/`; `build.sh` está gateado (por defecto sale rc=2 con
  instrucciones; solo compila/empaqueta con `KAVRION_ABI=linux` o
  `KAVRION_BUILD_LINUX_FIXTURES=1`); `linux/compositor.rs` define su uAPI DRM
  Linux local y compila en el build Linux explícito. El detalle está en
  [`../repos/tests/docs/README.md`](../repos/tests/docs/README.md) y
  [`../repos/tests/userland/README.md`](../repos/tests/userland/README.md).
- Deuda restante honesta: modelo POSIX de proceso/sesión/tty/fork en services
  (`repos/services/src/process/session.rs:85-170`, `tty.rs:32-118`,
  `fork.rs:57,280`; `limits.rs` neutral; uAPI/flags Linux y frame/wait codecs
  en `abi-linux`); DAC chmod/chown en `repos/services/src/vfs/permissions.rs:197-245`;
  nombres de opciones tmpfs en `repos/services/src/fd/mount.rs:291-333`; rutas
  de nodo DRM `dri/card0`/`dri/renderD128` en
  `repos/services/src/drm/mod.rs:47-49,170-178` y formateo sysfs en
  `services/src/drm/sysfs_hooks.rs`; `ping_group_range` movido a `abi-linux`; nombres/comentarios UTS en
  `repos/services/src/process/uts.rs`; catálogo devfs Linux solo de
  test-support en `repos/services/src/vfs/state/test_support.rs`;
  `repos/fs/src/ninep/wire.rs:5` conserva la tabla de errores 9P2000.L como
  contrato de protocolo; comentarios sobre vistas Linux en `repos/fs/src/lib.rs`
  y `sysfs/{input,net,drm_connectors}.rs`, y `/dev/ttyS0` en
  `fd/ops/meta.rs:398`; `repos/abi-linux/abi-linux.toml:26` `signed=false`;
  `TASK_SPAWN` reservado (`repos/abi/src/syscall.rs:92`,
  `repos/kernel/src/abi.rs:150`); reloj/timers KNA con polling/yield;
  `kavrion-abi` aún conserva `Timespec`, escalares y `CLOCK_*`. Siguen
  pendientes el userland ring 3 nativo completo, la revalidación E2E
  Arch-compat, ARM/aarch64/microkernel, el release firmado de producción y la
  validación en hardware físico.
- Contratos por capa: [`repos/abi/docs/README.md`](../repos/abi/docs/README.md),
  [`repos/abi-linux/docs/README.md`](../repos/abi-linux/docs/README.md),
  [`repos/abi-native/docs/README.md`](../repos/abi-native/docs/README.md) y
  [`repos/services/docs/README.md`](../repos/services/docs/README.md).

## Validación

No hay CI remota. El corte 2026-12-30 está commiteado, pusheado a `dev` y
mergeado a `main` mediante PR en todos los repositorios; la validación vigente
es:

- `cargo test --workspace --offline --no-fail-fast -- --test-threads=1` =
  **3251 passed, 0 failed, 7 ignored**. Reparto: `kavrion-abi` 37,
  `abi-native` 3, `abi-linux` 880 (60 contrato + 820 adaptador; 60 con
  `--no-default-features`), `kernel-boot` 3, `kernel-core` 252 lib + 29 de
  arquitectura, `kernel-services` 773, `kernel-fs` 289, `kernel-net` 169 =
  82 unit + 87 integración, `kernel-gfx` 91 = 65 unit + 26 integración,
  `kernel-drivers` 406, `kernel-libs` 62, `kernel-user` 22, `kernel-tools` 6,
  `kernel` 5 default y 5 con `abi-linux`, `libs/ext4-ro` 120,
  `libs/free-list-alloc` 15, `kma` 88 + 1 doctest.
- `cargo fmt --check`, clippy host (`--workspace --all-targets --offline --
  -D warnings`), bare-metal `x86_64-unknown-none` (default y `abi-linux`) y
  UEFI (`uefi` y `uefi,abi-linux`) limpios; builds release native-only,
  `abi-linux` y UEFI OK; `cargo tree -p kernel` default sin `abi-linux` y con
  la feature incluyéndolo; `repos/packaging/tests/run.sh` OK;
  `KAVRION_ABI=linux bash repos/tests/userland/build.sh` OK (por defecto rc=2).
- QEMU/libvirt: `boot-smoke.sh` con `MEMORY=8G`, `compositor-smoke.py`,
  `iommu-ir-smoke.py` (intremap on/off), `iommu-smoke.py`, y
  `libvirt-live-smoke.py` fases `live`/`auto`/`installed` con systemd 263-1
  verdes; ISO final `out/kavrion-online-final5/kavrion-2026.12.20-x86_64.iso`
  (821.641.216 bytes, SHA-256
  `d25cac3d31d7b29eb6ba766e00b23d1861d13e0cab42234bc4e821c9ecd56fd5`),
  reproducible bit a bit en `out/kavrion-online-final6/`, con SBOM SPDX-2.3
  (`/arch/sbom.spdx.json`, 203 packages), checksums y `Startup finished in
  1.750s` (hardening `smep=1 smap=1 ac=0`, RNG 512 bits).
- `mkxiso/tests/test.sh` no se re-ejecutó en este corte; última pasada
  histórica 785 passed / 1 failed (caso 629 preexistente) / 0 skipped. La
  validación histórica del 2026-12-25 (2833 tests, `mkxiso` 786/786,
  `xpm` 564, `xpkg` 335, `xpm-aur` 83 y libvirt real) se conserva como
  referencia; el E2E interactivo full/Hyprland con `final65` es histórico.
  Pendientes honestos: KASLR fuerte, firma de release con claves del
  propietario, LTP/syzkaller/cargo-fuzz/afl no instalados, E2E escritorio
  completo sin `cache/f6/arch-rootfs.img` y hardware físico UEFI/Secure
  Boot/TPM.
## Regla de mantenimiento

Si un cambio altera un mecanismo del kernel, actualiza la página del componente
correspondiente. Si altera el layout, la toolchain o los comandos del workspace,
actualiza las páginas de `docs/` y este índice en el mismo cambio.
