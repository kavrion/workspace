# kernel workspace — documentación

Portal de documentación del workspace de build del kernel de X (Kavrion).
El [README raíz](../README.md) explica qué es y cómo empezar; estas páginas
desarrollan el detalle operativo y de mantenimiento.

Estado de referencia (2026-12-30): bloque A–E cerrado, commiteado, pusheado a `dev` y mergeado a `main` mediante PR en todos los repositorios del workspace. La validación local vigente es `cargo test --workspace --offline --no-fail-fast -- --test-threads=1` = **3251 passed, 0 failed, 7 ignored**; `cargo fmt --check`, clippy host (`--workspace --all-targets --offline -- -D warnings`), bare-metal (`x86_64-unknown-none`, default y con `abi-linux`) y UEFI (`uefi` y `uefi,abi-linux`) están limpios; los builds release native-only, `abi-linux` y UEFI son OK; `cargo tree -p kernel` no incluye `abi-linux` por defecto y sí con la feature; `repos/packaging/tests/run.sh` OK (`kernel-packaging: ok`); `KAVRION_ABI=linux bash repos/tests/userland/build.sh` OK (por defecto rc=2 con instrucciones). La ISO final es `out/kavrion-online-final5/kavrion-2026.12.20-x86_64.iso` (821.641.216 bytes, SHA-256 `d25cac3d31d7b29eb6ba766e00b23d1861d13e0cab42234bc4e821c9ecd56fd5`, reproducible bit a bit con `out/kavrion-online-final6/`), con SBOM SPDX-2.3 de 203 packages y checksums; libvirt `live`/`auto`/`installed`, QEMU `boot-smoke` (8G), `compositor-smoke` y `iommu-ir-smoke` (on/off) están verdes. La extracción A6 está cerrada y los 29 guards de `repos/core/tests/architecture.rs` la blindan; quedan como pendientes honestos KASLR fuerte, firma con claves del propietario, LTP/syzkaller/cargo-fuzz/afl no instalados y E2E de escritorio completo sin `cache/f6/arch-rootfs.img`.

Arquitectura actual: `repos/kernel` es una composición fina; los servicios
neutrales viven en `repos/services` (`kernel-services`); el contrato neutral
KNA-1 está en `repos/abi` (`kavrion-abi`); la personalidad Linux opcional está
en `repos/abi-linux`; la personalidad nativa está en `repos/abi-native`; y
`repos/user` (`kernel-user`) es userland nativo KNA-1 mínimo. El build por
defecto de `kernel` es native-only (`abi-native` + `kernel-services`); el
perfil Arch-compat se construye con la feature `abi-linux` (UEFI:
`--features uefi,abi-linux`).

Deuda restante honesta: el modelo POSIX de sesión/tty/fork permanece como
servicio neutral en `repos/services/src/process/session.rs`, `tty.rs` y
`fork.rs`; DAC chmod/chown en `repos/services/src/vfs/permissions.rs`; nombres
de opciones tmpfs en `repos/services/src/fd/mount.rs`; rutas de nodo
`dri/card0`/`dri/renderD128` y formateo sysfs en `repos/services/src/drm/`;
`ping_group_range` movido a `repos/abi-linux/src/dispatch/net/ping_group_range.rs`; nombres/
comentarios UTS en `repos/services/src/process/uts.rs`; catálogo devfs solo de
test-support en `repos/services/src/vfs/state/test_support.rs`;
`repos/abi-linux/abi-linux.toml` mantiene `signed = false` (bloqueo externo
por clave del propietario); H7/H8/M2/IOMMU estricto/ASLR usuario/fuzz
determinista están cerrados en el corte 2026-12-30; `TASK_SPAWN` sigue reservado; los timers/yield KNA usan polling; `repos/fs/src/ninep/wire.rs` conserva la tabla de errores
9P2000.L como contrato de protocolo; el usuario ring 3 nativo completo,
ARM/aarch64/microkernel, la revalidación E2E Arch-compat, el release firmado y
la validación en hardware físico siguen pendientes. Detalle por archivo y
línea en el último corte de `HANDOFF.md` y en
[`../repos/tests/docs/guia/05-tests-host-y-mantenimiento.md`](../repos/tests/docs/guia/05-tests-host-y-mantenimiento.md).

## Corte 2026-12-30: cierre A–E, extracción Linux completada y validación real

- **Extracción A6 cerrada:** `core/services/fs/net/drivers/gfx` no contienen
  números de syscall, structs wire, tablas de flags/errno, ioctls ni política
  FHS Linux; la traducción vive en `repos/abi-linux`. El guard de arquitectura
  (`repos/core/tests/architecture.rs`, 29 tests) verifica grafo/imports, 0
  `unsafe` de producción fuera del TCB (`mmio_mapper` movido a `kernel-core`) y
  las fronteras de CFS, VFS, net, sysfs, ELF, DRM, input y hooks.
- **Seguridad:** H7 (`core/src/user_copy.rs`, `user_space.rs`, SMAP/AC
  estricto), H8, M2 (entropía/`AT_RANDOM`), IOMMU/DMA estricto por dispositivo
  (e1000e/NVMe/xHCI, por bus, faults, RMRR/ATSR), ASLR usuario
  (PIE/intérprete/stack; KASLR fuerte pendiente) y fuzz determinista de
  parsers (`repos/libs/tests/parser_fuzz.rs`, `repos/net/tests/dhcp_fuzz.rs`).
- **Bugs de arranque/instalación:** `/proc/self/fd/N` para O_EMPTYPATH,
  `execve`/`execveat`, inotify, `utimensat`, `mount`, xattrs y `stat` (esto
  último desbloqueó `systemd-tmpfiles --create` rc=0); overlay copy-up tolerante
  a filesystems sin xattr.
- **Módulos nuevos:** `core/src/{user_copy,phys,mmio_mapper}.rs`;
  `services/src/input/model.rs`, `services/src/process/mm/{memory,file_access_tests}.rs`;
  `abi-linux/src/dispatch/io/loop_device.rs`,
  `abi-linux/src/dispatch/net/ping_group_range.rs`; tests de fuzz en `libs` y
  `net`; scripts QEMU con `MEMORY` por defecto `8G`.
- **Validación:** 3251 tests host (0 failed, 7 ignored), fmt/clippy
  host/bare-metal/UEFI, builds release native-only/`abi-linux`/UEFI, cargo tree,
  packaging y userland; QEMU boot 8G/compositor/IOMMU-IR/IOMMU y libvirt
  `live`/`auto`/`installed` con la ISO reproducible `final5`/`final6` (SBOM
  SPDX-2.3, 203 packages). Evidencia en `.local/tmp/final5-live/` y
  `.local/tmp/workspace-tests-final-run5.log`.
- **Pendientes:** KASLR fuerte, firma release con claves del propietario,
  LTP/syzkaller/cargo-fuzz/afl no instalados, E2E escritorio completo sin rootfs
  F6 cacheado y unidades systemd no bloqueantes históricas del live.

## Corte anterior 2026-12-29 (histórico): refactor ABI neutral, extracción/neutralización residual y KNA-1

El workspace queda con 16 repositorios de componentes en `repos/`; los
repositorios se renombraron sin el prefijo `kernel-` (`repos/abi`,
`repos/boot`, `repos/core`, `repos/drivers`, `repos/fs`, `repos/gfx`,
`repos/libs`, `repos/net`, `repos/packaging`, `repos/tests`, `repos/tools` y
`repos/user`; los packages `kernel-*` conservan su nombre) y se añadieron
`repos/abi-linux`, `repos/abi-native` y `repos/services`. Sobre el split
neutral previo, la pasada actual extrae/neutraliza la semántica Linux residual
en core/services/net/fs/gfx/drivers/fd y amplía el guard de arquitectura; los
cambios están commiteados y pusheados a `dev` (mergeado a `main` mediante PR).

`repos/services` (`kernel-services`, 773 tests) concentra los servicios
neutrales (procesos, fd, VFS, consola, red, DRM, input, almacenamiento,
drivers integrados, init, `user_mem`, `console_io`, `timer`, `poll_support`,
`select`, `sysvipc`, etc.) sin depender de capas ABI ni de semántica Linux de
red, DRM/input, proceso/exec/señales, vistas, consola/termios, SysV IPC,
poll/select ni klog. Las APIs neutrales incluyen `kernel_net::network`
(`IpFamily`, `LinkFlags`, `RouteFlags`, `NeighborState`, `RouteTable`,
`RouteLink/Addr/Entry/Neighbor/Snapshot/Provider`...), `SocketOption*`/
`AuxData`/`SocketRights`/`ShutdownHow`/`MessageSocket`/`NetlinkOption`,
`kernel_gfx::{input,drm}` (`EventType`, `InputEvent` neutral sin layout Linux,
`DisplayMode`/`DisplayFormat`/`DumbBuffer`/`PlaneRequest`/`PageFlip`/`BlobData`/
`DrmEvent`/`DrmError` neutrales), RLIMIT neutral (`Resource`/`ResourceLimit`),
wait neutral (`WaitSelector`/`WaitOptions`/`Wait4Options`/`ProcessExitStatus`/
`WaitEventKind`), señales neutrales (`SignalOrigin`/`MaskOperation`/
`TimerNotification`/`SignalDelivery`), terminal neutral
(`TerminalConfig`/`ControlChar(s)`/`WindowSize`/`FlushQueue`), poll/select
neutrales (`Readiness`/`Interest`/`EpollOp`), SysV IPC solo tipos/hooks y klog
ring neutral (`LogRecord`). El CFS Linux vive en
`repos/abi-linux/src/dispatch/process/priority.rs` y services conserva solo
niveles/pesos neutrales con hook `set_priority_weight_hook`; `core` expone una
fachada neutral de arquitectura en `repos/core/src/arch.rs`; la política W^X
de VMA usa hooks (`process::vma::{set_exec_map_policy, clear_exec_map_policy}`);
las máscaras de estado de salida, transiciones de credenciales, `umask`
neutral, modo de inodo socket, layout de arranque/vistas virtuales/permissions
hooks, parseo ELF64 Linux (`linux_elf.rs`), `SealSet`/`SealCodec`,
`EventfdFlags`, `NamespaceKind`, ioctls `BLK*` y escritura de direcciones
pendientes (`set_pending_address_writer`) se movieron a `abi-linux`; ya no hay
`plan_main(&Elf64Header)` en producción. El hook `AbiResultEncoder`
(`process::result`) traduce estados neutrales a `-errno` para `AbiId::LINUX`;
la personalidad ABI se cachea en `CURRENT_ABI: AtomicU16`
(`repos/services/src/process/table.rs`, `publish_current_abi`).

`repos/abi` (`kavrion-abi`, 37 tests) conserva el contrato neutral KNA-1 con
`Timespec`, escalares, `CLOCK_*`, flags/mount/caps/identidad/error/handles/IPC/
syscall y metadata VM/FS; `Timeval`, `Itimerval`, `Itimerspec`, `Termios`,
`WinSize`, `Rlimit`, `SignalfdSiginfo`, `UtsName`, `SockaddrIn` y `SigEvent` ya
no están aquí, viven en `repos/abi-linux/src/structs.rs`. `repos/abi-native`
tiene 3 tests; `repos/abi-linux` tiene 880 tests con `kernel-adapter` (60 de
contrato + 820 de adaptador) y 60 standalone con `--no-default-features`, y su
manifiesto declara `contract_tests=60`, `adapter_tests=820`. Aloja la uAPI
Linux extraída: `dispatch/net/{sockopt_uapi,cmsg,unix_addr,netlink_uapi,
netlink/**,net/...}`, `dispatch/io/{input,drm}/**` (incluido
`drm/master.rs`), `dispatch/process/{rlimit,priority,exec/{linux_elf,auxv}}`,
`dispatch/cred.rs`, `dispatch/fs/{mount,fd_seals}`, `dispatch/{io,namespace,
misc,net}.rs`, `dispatch/{poll,select}.rs`, `dispatch/sysvipc/`, `seccomp/`,
`signal_frame.rs`, `security_uapi/`, el runtime Linux `user_runtime/` (feature
`user-runtime`) y las vistas Linux
`linux_views/{proc,sysfs,cgroup2,devfs,devpts,kmsg,uapi}` instaladas por
`linux_views::install()`. El build por defecto de `kernel` es native-only
(`cargo tree -p kernel` no incluye `abi-linux`, 5 tests) y con
`--features abi-linux` también 5 tests; su dispatcher nativo KNA-1 implementa
VERSION/EXIT/YIELD/TASK_SELF/CONSOLE_WRITE/TIME_*/HANDLE_*/CHANNEL_*/
EVENT_WAIT/VM_*/FS_*/TIMER_* y solo `TASK_SPAWN` queda reservado
(`NotSupported`). `repos/user` (`kernel-user`, 22 tests) es userland nativo
KNA-1 mínimo sobre `kavrion-abi`; el runtime Linux se movió a
`abi_linux::user_runtime` (feature `user-runtime`).

`repos/core` (`kernel-core`, 252 tests de lib + 29 de arquitectura) tiene
`WriteExecutePolicy::{Strict,AllowUser}` con `DEFAULT_POLICY = Strict` (solo
`abi-linux/src/linux_entry.rs` instala `AllowUser`), `SyscallEntryLayout`
configurable (`NEUTRAL_FMASK`, `set_entry_layout`) y `int 0x80` neutral con
hook/fallback `NotSupported`; `linux_entry.rs` instala `LINUX_FMASK=0x257fd5`,
`LINUX_ENTRY_LAYOUT`, hook int80 y `AllowUser`. `kernel-fs` (289 tests) queda
con contenedores VFS neutrales, hooks y fallbacks neutrales vacíos (sin
catálogo Linux): `sysfs/fallback.rs` es raíz neutral vacía, el parser/validación
de `uevent` Linux se movió a `abi-linux/src/linux_views/sysfs/uevent.rs`, el
catálogo Linux de `devfs` está en `abi-linux/src/linux_views/devfs` y
`fs/src/devfs/catalog.rs` conserva solo fallback vacío/números neutros; las
constantes `9P2000.L` y la tabla de errores wire quedan aisladas como codec de
protocolo en `repos/fs/src/ninep/wire.rs`; `ext4` usa
`ext4_device_field(major, minor)` neutral y `vfs::device_number` con
empaquetado neutral `(major << 32) | minor` (conversión Linux `encode_linux_dev`
en `abi-linux/src/dispatch/fs/meta.rs`); tmpfs usa modo raíz neutral `0o755` y
el perfil Linux inyecta `mode=1777` en `abi-linux/src/dispatch/fs/mount.rs`.
Las vistas Linux `/proc`, `/sys`, cgroup2, `/dev`, `/dev/pts` y `/dev/kmsg`
viven en `repos/abi-linux/src/linux_views/`. `kernel-net` (169 tests = 82 unit
+ 87 integración) expone el modelo neutral `network`/`netlink::route` sin
tablas numéricas rtnetlink/IFF ni `network/convert.rs`; toda la traducción
Linux está en `repos/abi-linux/src/dispatch/net/netlink/route/linux.rs` y
`repos/services/src/net/route.rs` convierte semánticamente. `kernel-gfx`
(91 tests = 65 unit + 26 integración) y `kernel-drivers` (406 tests) mantienen
modelos neutrales de input/DRM y protocolos hardware; master/auth DRM está en
`repos/abi-linux/src/dispatch/io/drm/master.rs`, los números de nodo
(`226/0/128`) se instalan con `io::install_device_policy()`, el mapeo
ASCII/terminal tipo evdev se movió a `repos/services/src/console/keymap.rs` y
firmware tiene default neutral sin raíces con política Linux en
`repos/abi-linux/src/dispatch/io/input/firmware.rs`. `repos/tests/userland`
mueve los fixtures Linux x86_64 a `userland/linux/` (`*.rs`, `pthread.c`,
`gpg-smoke.sh`, `tls-smoke.sh`, `xpm-*.sh`) con enlaces simbólicos de scripts en
la raíz; `build.sh` está gateado (por defecto rc=2; solo construye con
`KAVRION_ABI=linux` o `KAVRION_BUILD_LINUX_FIXTURES=1`) y
`linux/compositor.rs` define su uAPI DRM Linux local y compila en ese build.
`repos/core/tests/architecture.rs` tiene 29 tests: escanea `kernel-services`
además de los servicios, valida imports reales y añade checks positivos/
negativos de scheduler CFS, fachada arch, ELF64, DRM master/auth, VFS mount/
socket/state, net wire/IFF, sysfs/devfs/uevent, ext4 dev_t, tmpfs mode, 9P,
gfx input/DRM, firmware, HID, fixtures gateadas, default `Strict` y los hooks
de fd/device numbers/direcciones pendientes.

## Validación histórica del corte 2026-12-29

Validación local de la pasada actual (código commiteado y pusheado a `dev`, mergeado a `main` mediante PR):
`cargo test --workspace --offline --no-fail-fast -- --test-threads=1` dio 3251
passed, 0 failed y 7 ignored (reparto: `kavrion-abi` 37, `abi-native` 3,
`abi-linux` 880 = 60 contrato + 820 adaptador, `kernel-boot` 3,
`kernel-core` 252 lib + 29 de arquitectura, `kernel-services` 773, `kernel-fs`
289, `kernel-net` 169 = 82 unit + 87 integración, `kernel-gfx` 91 = 65 unit +
26 integración, `kernel-drivers` 406, `kernel-libs` 62, `kernel-user` 22,
`kernel-tools` 6, `kernel` 5 default y 5 con `abi-linux`, `libs/ext4-ro` 120,
`libs/free-list-alloc` 15, `kma` 88 + 1 doctest; aparte, `abi-linux` da 60
tests con `--no-default-features` y `kernel` da 5 con `--features abi-linux`).
`cargo fmt --check` OK; `cargo clippy --workspace --all-targets --offline -- -D
warnings` OK; clippy bare-metal de `kernel` (`x86_64-unknown-none`) default y
con `--features abi-linux` OK; clippy UEFI
(`--features uefi,abi-linux --bin kernel-uefi`) OK. Builds release native-only
y UEFI (`cargo build -p kernel --target x86_64-unknown-none --release
--offline` y `cargo build -p kernel --target x86_64-unknown-uefi --features
uefi,abi-linux --bin kernel-uefi --release --offline`) OK; `cargo tree -p
kernel` default sin `abi-linux` y con la feature incluyéndolo; `bash
repos/packaging/tests/run.sh` OK (`kernel-packaging: ok`). `bash
repos/tests/userland/build.sh` sin entorno devuelve rc=2 con instrucciones;
con `KAVRION_ABI=linux` el build y el cpio salen OK (genera
`build/compositor.elf` y `build/initramfs.cpio`). En el cierre 2026-12-30 se ejecutaron smokes QEMU/libvirt/E2E y el doble build ISO `final5`/`final6` reproducible (ver HANDOFF).sh`
dio 785 passed, 1 failed (caso 629 preexistente), 0 skipped. No hay VM ni build
corriendo.

## Antecedente histórico (validación 2026-12-25, systemd 263, consola GOP y TUI)

El siguiente resumen corresponde a la validación histórica del 2026-12-25 y se
conserva como antecedente; los conteos y el estado vigentes son los del corte
2026-12-29 descrito arriba.

F0-F6 cerrados en VM (Mesa llvmpipe/Wayland genérico, sandbox, TPM2, KMA-M3 y
Secure Boot/QEMU incluidos); el kernel arranca con el initramfs oficial, KBI y
systemd-boot hasta `Multi-User System` en ~28 s de pared (~25 s de usuarios; la
caché de directorios ext4 redujo el arranque anterior de ~41 s). La marca
visible es X + Kavrion: `os-release` con `NAME/PRETTY_NAME="X"`, `ID=x`,
`ID_LIKE=arch`, hostname `x` y `/etc/issue` `X (Kavrion)`; el sistema instalado
expone `/proc/version` `Kavrion version 0.1.0-kavrion (Kavrion) #1 Kavrion
0.1.0` y mantiene `uname -s` `Linux` por ABI. Red validada (netlink
`ROUTE`/`NETLINK_GENERIC`, `lo`/`eth0` en sysfs/uevent con `IFINDEX`,
NetworkManager habilitado por defecto y DHCP del kernel `10.0.2.15/24`). El
live completo arranca con el kernel Kavrion real (KBI UEFI, initramfs live,
ISO9660 + SquashFS + loop + overlay, systemd-boot UEFI, sin kernel Arch ni
`quiet`) y `Startup finished` quedó en ~2,3-3,6 s en la última validación
libvirt de entonces.

El configurador de `xinstall` adapta las opciones de equislinux (disco
excluyendo el medio live, wipe/dualboot con comprobación de espacio, ESP
auto/manual, idioma/locale, teclado, zona horaria, hostname por defecto `x`,
usuario/contraseña, perfil full/core, escritorio
none/sway/hyprland/niri/kde/gnome, extras, virtualización y NetworkManager),
cancela/aborta de forma segura ante cancel/EOF, registra en
`/tmp/kavrion-install.log`, soporta autoinstalación `cidata` y deja shell
autologueada con `xpm`/`xpm-aur` al salir. El generador y los perfiles ISO
oficiales viven en `mkxiso` (`profile/` online y `profile-full/` Hyprland);
`repos/packaging/iso` es legado. La ISO de referencia de esa validación fue
`out/kavrion-live-final69/kavrion-2026.12.20-x86_64.iso` (871.362.560 bytes,
SHA-256
`bb7c9166efcc76690623df12dda4ddad0a54dc50f8584d3664b7c623cb87e038`,
`SOURCE_DATE_EPOCH=1797724800`), reproducible bit a bit con un segundo build
independiente en `out/kavrion-live-final70/` con el mismo SHA-256; incluye
systemd 263-1 y las correcciones del 2026-12-24/25 (teclado PS/2/VGA, SMP >8
vCPU, O_NONBLOCK de consola para systemd 263, branding systemd sin punto de
versión y consola GOP monocroma a pantalla completa con ANSI/cursor/UTF-8, sin
franjas de color). El live arrancaba con el kernel Kavrion real (ISO9660 +
SquashFS + loop + overlay, UEFI systemd-boot, sin kernel Arch ni `quiet`),
mostraba el branding X + Kavrion y estaba validado en libvirt fases `live`,
`auto` (core) e `installed` mediante
`repos/tests/qemu/libvirt-live-smoke.py`; el ciclo completo `--phase all`
tardó ~13 min 25 s en la VM de 14 GiB/4 vCPU, frente a ~23 min 55 s de la
referencia anterior, tras amortiguar la extracción regular de `xpm` con
`BufWriter` de 1 MiB, subir `parallel_downloads` a 32 en el instalador y
sustituir la lista libre lineal del heap del kernel (`free-list-alloc`) por bins
por tamaño con enlaces dobles O(1).
Validación local histórica (2026-12-25): workspace 2833 tests (1 ignorado),
`mkxiso` 786/786, `kernel-packaging` 252 checks, `xpm` 564, `xpkg` 335,
`xpm-aur` 83, `cargo fmt --check` y clippy host + UEFI sin avisos. La
validación interactiva full/Hyprland histórica con `final65` instaló 623
paquetes oficiales, 6 bases AUR (incluidos `quickshell-git` y `swayosd-git` con
Ninja/`ppoll`) y `xfetch`/`xtop`; el wrapper de 3 h agotó el tiempo en el último
paso de `x setup --user` y la finalización (`x setup --user`, `x kernel sync`,
sellos `.updated`) se completó manualmente sobre el disco. El sistema instalado
arranca con KBI/systemd-boot y SDDM; el login gráfico con contraseña inicia
Hyprland 0.57.2 + Quickshell (validado por teclado VNC y `hyprctl version`; el
autologin de SDDM también inicia la sesión). La limitación del bus de usuario
`dbus-broker` quedó resuelta en el kernel: `SCM_RIGHTS` comparte referencias
`FdObject` sin slots ocultos ni dependencia de `RLIMIT_NOFILE` del emisor, se
respeta el límite del receptor con `MSG_CTRUNC`, `inotify` responde
`FIONREAD`, y `bind`/`listen`/`rename` de sockets Unix actualizan correctamente
el registro (necesario para Qt `QLocalServer`, SDDM y Weston); la configuración
SDDM ya no usa `QT_WAYLAND_SHELL_INTEGRATION=layer-shell`. Solo
`power-profiles-daemon.service` queda como unidad fallida. El detalle y los
pendientes (release firmado y hardware físico) están en
[`estado-y-roadmap.md`](estado-y-roadmap.md). Sin CI remoto: la validación es
local.

## Necesitas / empieza por

| Necesitas | Empieza por | Después |
|---|---|---|
| Entender qué compone el workspace | [`proposito-y-alcance.md`](proposito-y-alcance.md) | [`estructura.md`](estructura.md) |
| Clonar o actualizar los repos | [`../scripts/README.md`](../scripts/README.md) | [`build-y-pruebas.md`](build-y-pruebas.md) |
| Preparar toolchain y compilación offline | [`entorno-y-toolchain.md`](entorno-y-toolchain.md) | [`build-y-pruebas.md`](build-y-pruebas.md) |
| Compilar, testear y arrancar en QEMU | [`build-y-pruebas.md`](build-y-pruebas.md) | [`../repos/tests/qemu/README.md`](../repos/tests/qemu/README.md) |
| Ver estado y pendientes | [`estado-y-roadmap.md`](estado-y-roadmap.md) | [`tecnica.md`](tecnica.md) |
| Integrar `xpm` o `xpkg` | [`build-y-pruebas.md`](build-y-pruebas.md) | [`../repos/xpm/docs/README.md`](../repos/xpm/docs/README.md) |
| Empaquetar, instalar o construir ISO | [`build-y-pruebas.md`](build-y-pruebas.md) y [`../mkxiso/README.md`](../mkxiso/README.md) | [`../repos/packaging/docs/instalador-y-iso.md`](../repos/packaging/docs/instalador-y-iso.md) (perfil `iso/` legado) y [`../repos/packaging/docs/build-e-instalacion.md`](../repos/packaging/docs/build-e-instalacion.md) |
| Actualizar dependencias externas | [`../vendor/docs/actualizacion.md`](../vendor/docs/actualizacion.md) | [`../vendor/docs/README.md`](../vendor/docs/README.md) |
| Distribuir o revisar la licencia | [`licencia.md`](licencia.md) | [`../LICENSE`](../LICENSE) |

## Inventario de documentos

| Documento | Contenido | Cuándo usarlo |
|---|---|---|
| [`../README.md`](../README.md) | Presentación del workspace e inicio rápido. | Primera lectura. |
| [`proposito-y-alcance.md`](proposito-y-alcance.md) | Qué es y qué no es, componentes, librerías, checkouts de integración y terminología. | Antes de asumir que el workspace es un monorepo. |
| [`estructura.md`](estructura.md) | Árbol, responsabilidad de cada ruta, qué se versiona, dónde añadir repos, scripts y docs, y límites. | Antes de crear o mover algo en la raíz. |
| [`entorno-y-toolchain.md`](entorno-y-toolchain.md) | Rust 1.100.0, targets, `vendor/`, requisitos de host y directorios generados. | Al preparar una máquina nueva. |
| [`build-y-pruebas.md`](build-y-pruebas.md) | Sincronización, `cargo` host y UEFI, `xtask`, smokes, laboratorio F6, `xpm`/`xpkg`, ISO online y validación local. | Para compilar y verificar un cambio. |
| [`../mkxiso/README.md`](../mkxiso/README.md) | Generador oficial de ISO (`profile/` online, `profile-full/` Hyprland): opciones, perfil, reproducibilidad, tests y límites. | Para construir o revisar la ISO. |
| [`../vendor/docs/README.md`](../vendor/docs/README.md) | Repo `kavrion/vendor`: propósito, estructura, actualización y licencias. | Al revisar o actualizar dependencias externas. |
| [`estado-y-roadmap.md`](estado-y-roadmap.md) | Estado por fases, ramas, pendientes y matriz de release local. | Para planificar o revisar deuda. |
| [`licencia.md`](licencia.md) | Doble licencia, archivos y contacto comercial. | Antes de distribuir. |
| [`tecnica.md`](tecnica.md) | Índice de la documentación técnica de cada componente. | Para localizar el diseño de un subsistema. |
| [`seguridad-y-rendimiento.md`](seguridad-y-rendimiento.md) | Protocolos de extracción ABI, seguridad, optimización, estado aplicado y deuda pendiente. | Antes de abrir un bloque de extracción, seguridad o rendimiento. |
| [`../scripts/README.md`](../scripts/README.md) | Utilidades de toolchain, sincronización, `repo-cargo`, ISO online y matriz de release para `xpm`/`xpkg`/`xpm-aur`. | Al ejecutar scripts del workspace. |

Los enlaces a `repos/`, `libs/`, `vendor/` y `mkxiso/` resuelven después de
ejecutar `./scripts/sync-repos.sh` (`scripts/repos.list` usa la rama `dev` y
las rutas nuevas de `repos/abi`, `repos/abi-linux` y `repos/abi-native`, entre
otras). `kernel-meta` es un repo privado (`kavrion/meta`) en
`.local/kernel-meta` y puede omitirse con aviso si no hay credenciales.

## Convenciones

- Documentación en español; identificadores, comandos y rutas de código en
  inglés.
- Enlaces relativos dentro del repo. No se usan rutas absolutas locales,
  secretos ni datos de entorno.
- La documentación de diseño de cada componente vive en su repo. El workspace
  enlaza esa documentación y no la duplica.
- Si añades, renombras o eliminas una página, actualiza el inventario y el mapa
  de tareas en el mismo cambio.
