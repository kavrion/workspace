# kernel workspace — documentación

Portal de documentación del workspace de build del kernel de X (Kavrion).
El [README raíz](../README.md) explica qué es y cómo empezar; estas páginas
desarrollan el detalle operativo y de mantenimiento.

Estado de referencia (2026-12-25): F0-F6 cerrados en VM (Mesa llvmpipe/Wayland
genérico, sandbox, TPM2, KMA-M3 y Secure Boot/QEMU incluidos); el kernel arranca
con el initramfs oficial, KBI y systemd-boot hasta `Multi-User System` en ~28 s
de pared (~25 s de usuarios; la caché de directorios ext4 redujo el arranque
anterior de ~41 s). La marca visible es X + Kavrion: `os-release` con
`NAME/PRETTY_NAME="X"`, `ID=x`, `ID_LIKE=arch`, hostname `x` y `/etc/issue`
`X (Kavrion)`; el sistema instalado expone `/proc/version`
`Kavrion version 0.1.0-kavrion (Kavrion) #1 Kavrion 0.1.0` y mantiene
`uname -s` `Linux` por ABI. Red validada (netlink `ROUTE`/`NETLINK_GENERIC`,
`lo`/`eth0` en sysfs/uevent con `IFINDEX`, NetworkManager habilitado por
defecto y DHCP del kernel `10.0.2.15/24`). El live completo arranca con el
kernel Kavrion real (KBI UEFI, initramfs live, ISO9660 + SquashFS + loop +
overlay, systemd-boot UEFI, sin kernel Arch ni `quiet`) y `Startup finished`
quedó en ~2,3-3,6 s en la última validación libvirt.

El configurador de `xinstall` adapta las opciones de equislinux (disco
excluyendo el medio live, wipe/dualboot con comprobación de espacio, ESP
auto/manual, idioma/locale, teclado, zona horaria, hostname por defecto `x`,
usuario/contraseña, perfil full/core, escritorio
none/sway/hyprland/niri/kde/gnome, extras, virtualización y NetworkManager),
cancela/aborta de forma segura ante cancel/EOF, registra en
`/tmp/kavrion-install.log`, soporta autoinstalación `cidata` y deja shell
autologueada con `xpm`/`xpm-aur` al salir. El generador y los perfiles ISO
oficiales viven en `mkxiso` (`profile/` online y `profile-full/` Hyprland);
`repos/packaging/iso` es legado. La ISO final vigente es
`out/kavrion-live-final69/kavrion-2026.12.20-x86_64.iso` (871.362.560 bytes,
SHA-256
`bb7c9166efcc76690623df12dda4ddad0a54dc50f8584d3664b7c623cb87e038`,
`SOURCE_DATE_EPOCH=1797724800`), reproducible bit a bit con un segundo build
independiente en `out/kavrion-live-final70/` con el mismo SHA-256; incluye systemd 263-1 y las correcciones del 2026-12-24/25 (teclado PS/2/VGA, SMP >8 vCPU, O_NONBLOCK de consola para systemd 263, branding systemd sin punto de versión y consola GOP monocroma a pantalla completa con ANSI/cursor/UTF-8, sin franjas de color). El live arranca
con el kernel Kavrion real (ISO9660 + SquashFS + loop + overlay, UEFI
systemd-boot, sin kernel Arch ni `quiet`), muestra el branding X + Kavrion y
está validado en libvirt fases `live`, `auto` (core) e `installed` mediante
`repos/tests/qemu/libvirt-live-smoke.py`; el ciclo completo `--phase all`
tardó ~13 min 25 s en la VM de 14 GiB/4 vCPU, frente a ~23 min 55 s de la
referencia anterior, tras amortiguar la extracción regular de `xpm` con
`BufWriter` de 1 MiB, subir `parallel_downloads` a 32 en el instalador y
sustituir la lista libre lineal del heap del kernel (`free-list-alloc`) por bins
por tamaño con enlaces dobles O(1).
Validación local (2026-12-25): workspace 2833 tests (1 ignorado), `mkxiso` 786/786,
`kernel-packaging` 252 checks, `xpm` 564, `xpkg` 335, `xpm-aur` 83, `cargo fmt
--check` y clippy host + UEFI sin avisos. La validación interactiva full/Hyprland histórica con
`final65` instaló 623 paquetes oficiales, 6 bases AUR (incluidos
`quickshell-git` y `swayosd-git` con Ninja/`ppoll`) y `xfetch`/`xtop`; el
wrapper de 3 h agotó el tiempo en el último paso de `x setup --user` y la
finalización (`x setup --user`, `x kernel sync`, sellos `.updated`) se completó
manualmente sobre el disco. El sistema instalado arranca con KBI/systemd-boot y
SDDM; el login gráfico con contraseña inicia Hyprland 0.57.2 + Quickshell
(validado por teclado VNC y `hyprctl version`; el autologin de SDDM también
inicia la sesión). La limitación del bus de usuario `dbus-broker` quedó
resuelta en el kernel: `SCM_RIGHTS` comparte referencias `FdObject` sin slots
ocultos ni dependencia de `RLIMIT_NOFILE` del emisor, se respeta el límite del
receptor con `MSG_CTRUNC`, `inotify` responde `FIONREAD`, y
`bind`/`listen`/`rename` de sockets Unix actualizan correctamente el registro
(necesario para Qt `QLocalServer`, SDDM y Weston); la configuración SDDM ya no
usa `QT_WAYLAND_SHELL_INTEGRATION=layer-shell`. Solo
`power-profiles-daemon.service` queda como unidad fallida. El detalle y los
pendientes (release firmado y hardware físico) están en
[`estado-y-roadmap.md`](estado-y-roadmap.md). Sin CI remoto: la validación es
local.

Refactor ABI Fase 2/3 y limpieza de deuda (2026-12-29): el workspace queda con
16 repositorios de componentes en `repos/`; los repositorios se renombraron sin
el prefijo `kernel-` (`repos/abi`, `repos/boot`, `repos/core`, `repos/drivers`,
`repos/fs`, `repos/gfx`, `repos/libs`, `repos/net`, `repos/packaging`,
`repos/tests`, `repos/tools` y `repos/user`; los packages `kernel-*` conservan
su nombre) y se añadieron `repos/abi-linux`, `repos/abi-native` y
`repos/services`. `repos/services` (`kernel-services`, 779 tests) concentra los
servicios neutrales (procesos, fd, VFS, consola, red, DRM, input,
almacenamiento, drivers, init, `user_mem`, `console_io`, `timer`, `poll_support`,
`select`, `sysvipc`, etc.), sin depender de capas ABI y sin constantes ni
structs Linux/`errno` en los caminos de proceso/fd/hooks. Los frames de syscalls bloqueadas escriben estados
neutrales `KvError::as_status()`; el hook `AbiResultEncoder`
(`process::result`) los traduce a `-errno` solo para `AbiId::LINUX` con feature
`abi-linux` (`kernel/src/abi.rs::encode_result`). Seccomp (`src/seccomp/` con
`mod`, `engine`, `abi` y tests), el codec Linux del frame de señal
(`signal_frame.rs`, 404 tests abi-linux en total), `waitid`/`wait4`, signalfd,
inotify (`NotifyMask` propio en `fd/notify_mask.rs`), timerfd, `ostype` fijo
(`set_proc_ostype`/`proc_ostype`, default producto Kavrion y `Linux` solo en
compat), int 0x80 (`set_int80_hook`/`clear_int80_hook`, fallback neutral) y el
antiguo adaptador de tests de `abi-linux` se neutralizaron o eliminaron; los hooks se instalan con
`abi_linux::dispatch::install_kernel_hooks()` en `init.rs` del perfil
Arch-compat. La feature `test-support` de `kernel-services` expone helpers de
prueba con `cfg(any(test, feature = "test-support"))`; `abi-linux` la usa como
dev-dependency y hace `pub use kernel_services`. La personalidad ABI del proceso
se cachea en `CURRENT_ABI: AtomicU16` (`process/table.rs`,
`publish_current_abi`), por lo que `current_abi_id()` no toma `PROCESSES` en
cada syscall; `dispatch_current` hace match directo sin trait object. `repos/abi`
(`kavrion-abi`, 22 tests) conserva el contrato neutral KNA-1 con los tipos
compartidos que siguen en servicios (`Timespec`, `Timeval`, `Rlimit`, `Termios`,
`WinSize`, `Itimerval`, `Itimerspec`, escalares, `CLOCK_*`, `seek`,
`PeerCredentials`); `UtsName`, `SockaddrIn`, `SigEvent` y `SignalfdSiginfo`
viven ya en `repos/abi-linux/src/structs.rs`. `repos/abi-native` sigue con 2
tests y el build por defecto de `kernel` es native-only (`cargo tree -p kernel`
no incluye `abi-linux`); `kernel-user` usa `abi-linux` con
`default-features = false`. El manifiesto `repos/abi-linux/abi-linux.toml`
(schema 1, `default = false`) y el `PKGBUILD` de `kavrion-abi-linux` ya existen.

Deuda restante honesta: la reducción anterior no hace que todo el kernel sea
neutral. Siguen siendo superficies de servicio/protocolo `/proc`, `/sys`,
cgroup2 y sus backends en `kernel-fs`/servicios; netlink y
`net/netlink_socket`; DRM/input/console termios e ioctls UAPI; los structs
POSIX/Linux compartidos (`Termios`, `WinSize`, `Timeval`, `Itimerval`,
`Itimerspec`, `Rlimit`) en `kavrion-abi`; las tablas wire 9P2002.L/netlink
(`wire_error`, `linux_errno`), que son codecs de protocolo; y el loader
ELF/auxv/platform Linux en servicios. Los servidores KNA-1 nativos completos
(VM/IPC/FS por handles), el userland ring3 nativo, ARM/aarch64 y microkernel
siguen pendientes. El init nativo actual es consola de línea en contexto kernel
y el perfil compat sigue usando Arch/systemd/Hyprland con `abi-linux`.

Validación del corte (2026-12-29): `cargo test --workspace --offline
--no-fail-fast -- --test-threads=1` dio 2891 passed, 0 failed y 1 ignored
(reparto: `kernel-services` 779, `abi-linux` 404 con `kernel-adapter` y 49
standalone, `kavrion-abi` 22, `abi-native` 2, `kernel` 4 por defecto y 4 con
`abi-linux`, `kernel-core` 225 + 5 de arquitectura, `kernel-fs` 406,
`kernel-net` 221, `kernel-drivers` 397, `kernel-user` 23, `kernel-tools` 6).
`cargo fmt --check`, clippy host (`--workspace --all-targets --offline -- -D
warnings`), clippy bare-metal (default y con `abi-linux`) y clippy UEFI
(`--features uefi,abi-linux --bin kernel-uefi`) pasaron sin avisos.
`repos/packaging/tests/run.sh` OK (`kernel-packaging: ok`);
`mkxiso/tests/test.sh` no se re-ejecutó tras la última oleada; su última
ejecución dio 785 passed, 1 failed (caso 629 preexistente), 0 skipped. No se
ejecutaron smokes QEMU/libvirt/E2E, builds de ISO ni
`xpm`/`xpkg`/`xpm-aur`; no hay VM ni build corriendo.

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
