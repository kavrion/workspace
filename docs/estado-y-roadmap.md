# Estado y roadmap

Última revisión: 2026-12-29. Este documento resume el estado del kernel y del
workspace. El detalle por subsistema vive en la documentación técnica de cada
repo, indexada en [`tecnica.md`](tecnica.md).

## Resumen

| Área | Estado |
|---|---|
| Fases F0-F4.4 | Cerradas en VM; Mesa llvmpipe y sesión Wayland genérica verdes sin shim. |
| F5 / F6 | Cerradas en VM: NVMe, xHCI, e1000e, IOMMU, TPM2, KMA-M3, sandbox real, systemd 262 hasta `multi-user.target`, login serie y login interactivo. |
| Red e interfaces | TCP fiable (retransmisión SYN/datos, RTO/RTT, reensamblado OOO, ventana del peer, congestión, TIME_WAIT, keepalive, errores ICMP), DHCP con renovación/rebinding, mutaciones reales de `NETLINK_ROUTE` (FIB/ARP/link/addr), socket options (`SO_PRIORITY`, `SO_BINDTODEVICE`, timeouts, `MSG_PEEK`), salida WAN verificada en QEMU (`curl` HTTPS a Internet) además de `lo`/`eth0` en sysfs/uevent, `ip a`/`ip route`, NetworkManager, HTTP/TCP contra `10.0.2.2`. |
| Arranque instalado | Initramfs oficial, KBI y `systemd-boot` (`timeout 0`) validados en QEMU/OVMF; la imagen full instalada con `final65` arranca, muestra `Kavrion version 0.1.0-kavrion`, login serie y SDDM activo; el ciclo `core` `--phase all` pasa `live`/`auto`/`installed`. El login gráfico Hyprland vía SDDM funciona con contraseña (teclado VNC): inicia Hyprland 0.57.2 y Quickshell (`hyprctl version` responde); `power-profiles-daemon.service` es la única unidad fallida. La causa raíz del fallo previo de `dbus-broker` de usuario era `SCM_RIGHTS` con slots ocultos sujetos a `RLIMIT_NOFILE`; ahora comparte referencias `FdObject`, y se corrigieron `FIONREAD` de inotify y `bind`/`listen`/`rename` de sockets Unix. `/proc/<pid>/status` publica `SigPnd`/`ShdPnd`/`SigBlk`/`SigIgn`/`SigCgt` reales; identidad X + Kavrion (`os-release` con `NAME/PRETTY_NAME="X"`, `ID=x`, `ID_LIKE=arch`, hostname `x`, `/etc/issue` `X (Kavrion)`; `/proc/version` Kavrion con sysname `Linux` por ABI). |
| Empaquetado | `kavrion-kernel` y `kavrion-kernel-policy` con `makepkg`/`xpkg`; `tools/build-packages.sh` genera 11 `.xp` y repo local `kavrion.db` firmado con GPG (`sig_level=required`, keyring y scriptlets acotados). Herramientas en repos `kavrion/xpm`, `kavrion/xpkg`, `kavrion/xpm-aur`; `xpm-aur` gestiona AUR sobre `xpm` con procedencia y resolución de dependencias. |
| Instalador | `xinstall` adaptado a Kavrion: GPT (ESP FAT32 + raíz ext4), xpm, `x setup`, `systemd-boot` + KBI, usuario, NetworkManager habilitado por defecto, perfiles de escritorio Hyprland/KDE/Sway/Niri/GNOME con listas oficiales y `.aur` (instaladas con `xpm-aur`), autoinstalación por `cidata`, cancelación/EOF segura y log interactivo en `/tmp/kavrion-install.log`, validación post-instalación (`installer/validate.sh`); SDDM Wayland/XKB/wallpaper y staging/rollback de KBI. |
| ISO | **ISO online de X con live Kavrion real** en `out/kavrion-live-final69/kavrion-2026.12.20-x86_64.iso` (871.362.560 bytes, SHA-256 `bb7c9166efcc76690623df12dda4ddad0a54dc50f8584d3664b7c623cb87e038`, `SOURCE_DATE_EPOCH=1797724800`): segundo build independiente en `out/kavrion-live-final70/` con el mismo SHA-256 bit a bit; sistema **systemd 263-1** y correcciones del 2026-12-24/25 (PS/2/VGA, SMP >8 vCPU, O_NONBLOCK de consola, branding systemd y consola GOP monocroma a pantalla completa sin franjas, con ANSI/cursor/UTF-8). El live arranca con kernel Kavrion propio mediante ISO9660 + SquashFS + loop + overlay y systemd-boot UEFI, sin `linux`/`mkinitcpio-archiso` ni `quiet`; perfiles `profile/` (core) y `profile-full/` (Hyprland), `kavrion_overlay="online"` sin `.xp` ni repo local. Generador `mkxiso` con modos `iso`/`netboot`/`bootstrap`, perfiles archiso-compatibles, `--dry-run`, `--resume`, rootless, erofs/ext4+squashfs, Secure Boot/firmas, dm-verity, SBOM y reproducibilidad (última ejecución de la jornada: 785 passed, 1 failed por el caso 629 preexistente, 0 skipped; no re-ejecutado tras la última oleada); `mkarchiso` queda como legado. Validación libvirt real: `--phase all` (`live`, `auto` core con `X_AUR_TOOLS=0` e `installed`) verde con `repos/tests/qemu/libvirt-live-smoke.py`; branding X + Kavrion y `/proc/version` Kavrion en live e instalado. El ciclo `--phase all` tardó 13 min 25 s y la autoinstalación core ~12 min 20 s (mejora desde ~24 min) tras amortiguar la extracción regular de `xpm` con `BufWriter` de 1 MiB y subir `parallel_downloads` a 32 en el instalador. |
| Filesystems y datos | ext4 persiste uid/gid/mode/times/nlink, xattrs/ACL/`security.capability`, `mknod`, `fsync`/`sync` reales y `statfs`; driver vfat lectura/escritura (ESP); `devfs` con nodos de bloque escribibles; virtio-blk con flush; `kernel-drivers` aporta ECAM/PCIe, AHCI, xHCI/HID, firmware, r8169, HDA y energía con tests de host; AHCI y PS/2 están cableados en el arranque y el resto queda documentado para integración. |
| Seguridad y límites | Autorización UID/CAP en señales, reboot, chroot, setpriority y capget remoto; `noexec`/`nodev`/`nosymfollow`, `openat2` con `RESOLVE_*`, `O_NOFOLLOW`, seccomp letal, CSPRNG ChaCha20 con RDRAND/RDSEED; `EFER.NXE`, `CR0.WP`, SMEP/SMAP; COW fork, 2048 procesos, 4096 fds, rutas 4 KiB, argv/envp grandes y tmpfs sin techo de 64 MiB. |
| Tests de host | Corte 2026-12-29 (limpieza de deuda ABI neutral): `cargo test --workspace --offline --no-fail-fast -- --test-threads=1` = 2891 passed, 0 failed, 1 ignored (reparto: `kernel-services` 779, `abi-linux` 404 con `kernel-adapter` y 49 standalone, `kavrion-abi` 22, `abi-native` 2, `kernel` 4 por defecto y 4 con `abi-linux`, `kernel-core` 225 + 5 de arquitectura, `kernel-fs` 406, `kernel-net` 221, `kernel-drivers` 397, `kernel-user` 23, `kernel-tools` 6). `cargo fmt --check`, clippy host + bare-metal (default y con `abi-linux`) + UEFI (`--features uefi,abi-linux`) limpios; `repos/packaging/tests/run.sh` OK (`kernel-packaging: ok`); `mkxiso/tests/test.sh` no se re-ejecutó tras la última oleada y su última ejecución dio 785 passed, 1 failed (caso 629 preexistente), 0 skipped. No se ejecutaron smokes QEMU/libvirt/E2E, builds de ISO, `cargo xtask uefi` ni `xpm`/`xpkg`/`xpm-aur`. Validación histórica 2026-12-25: 2833 tests (1 ignorado), `kernel-packaging` 252 checks, `mkxiso` 786/786, `xpm` 564, `xpkg` 335, `xpm-aur` 83; libvirt real con `repos/tests/qemu/libvirt-live-smoke.py` (fases `live`, `auto` e `installed`). Smokes QEMU/KVM históricos verdes: boot, DHCP/net/TCP cliente y servidor, TLS, DRM/GPU/input/fbcon/compositor, ext4/NVMe/virtio/particiones/9p/persist/overlay, sandbox, señales/PTY/job control, bash/ash/fsmeta y xHCI. |
| CI | Sin CI remoto: pruebas, builds y verificaciones solo en local. Los workflows del workspace quedan solo `workflow_dispatch` y no son dependencia; la matriz local `scripts/ci-release-matrix.sh` pasó en la validación local del 2026-12-20 (16 PASS / 0 FAIL / 7 SKIP: `f6-*`/`mesa`/`wayland` sin rootfs cacheado, `dist`/`secureboot`/`tpm` opt-in). |

## Correcciones del 2026-12-24/25

- **Teclado VGA/PS2 del TUI:** `terminal_key` emite CR para Enter/Enter
  numérico, DEL para Backspace, bytes de control con Ctrl y secuencias xterm
  para flechas/edición/funciones; la secuencia se encola atómicamente. La
  disciplina canónica conserva `ICRNL` para shells.
- **SMP con 10-16 vCPU:** la etapa de 16 bits del trampoline usa DS/ES/SS=CS
  con offsets de 16 bits (antes usaba una base lineal plana y fallaba por el
  límite de 64 KiB en páginas >= 0x10000); probado con 12 y 16 vCPU
  (`ap parked/online = 11/11` y `15/15`).
- **systemd 263:** el bloqueo tras la consulta de terminal era porque
  `fd_open` no conservaba `O_NONBLOCK` en el `FileObject` de `/dev/tty1`;
  ahora un `read` no bloqueante devuelve `EAGAIN` y systemd 263 completa el
  arranque. El instalador acepta versiones systemd de uno o varios componentes
  (`263-1-arch` y `262.3-1-arch`) al aplicar el branding `-kavr`.
- **Consola GOP/TUI:** el framebuffer se limpia a negro al arrancar y la
  consola ocupa toda la pantalla (no queda el patrón de bandas de colores);
  `TextGrid` soporta movimiento de cursor, `ESC[J`/`ESC[K`, cursor
  `?25h/?25l`, OSC/DCS y transliteración UTF-8, y publica `TIOCGWINSZ` real
  para que el TUI redibuje limpio. `installer.sh` limpia la pantalla antes
  del configurador y `cargo xtask screenshot` valida consola monocroma.
- **Validación real (final69):** `libvirt-live-smoke.py` fase `live` verde
  (captura monocroma sin píxeles de color), fases `auto` core e `installed`
  verdes, `ps2-tui-smoke.py` recorre el configurador completo por PS/2/VGA
  con captura monocroma final, y el par reproducible `final69`/`final70`
  comparte SHA-256. Evidencia en `.local/tmp/final69-all/`.

## F6, arranque y red

F6 arranca un rootfs Arch real con systemd 262 como PID 1 y alcanza
`multi-user.target`; el login serie, `getty@tty1`, el login interactivo
(`x`/`kavrion` con zsh) y la consola funcionan. El initramfs oficial monta la
raíz ext4 (por `root=UUID=...`, `root=/dev/...` o escaneo de dispositivos),
copia `/etc/resolv.conf` a la raíz, monta los pseudo-filesystems y executa
systemd. El stub UEFI propaga `LoadOptions` a `/proc/cmdline`.

La red está validada sobre la imagen instalada: netlink `ROUTE` completo y
`NETLINK_GENERIC`; `lo` (ifindex 1, `ARPHRD_LOOPBACK`) y `eth0` (ifindex 2)
publicados en sysfs y en el snapshot de `uevent` con `IFINDEX`, de modo que udev
identifica las interfaces; NetworkManager arranca sin crash y gestiona ambas
como `connected` (`externally`); DHCP del kernel con `10.0.2.15/24`, gateway
`10.0.2.2` y DNS `10.0.2.3`; `ip a`, `ip route`, HTTP y TCP contra `10.0.2.2`
funcionan. La corrección de la completion de poll/epoll/deadlines (usaba el slot
del hilo en vez del líder del grupo) eliminó el crash de GLib/NetworkManager y
los falsos `POLLNVAL`. Artefactos de la última validación:
`cache/live-test/install-target.qcow2` y `cache/live-test/final4-serial.log`
(~28 s de pared hasta login; `Startup finished in 250ms (kernel) + 24.897s
(userspace) = 25.148s`). La instalación offline `core` y la autoinstalación con
`cidata` pasaron la validación post-instalación; el detalle está en
`repos/packaging/docs/instalador-y-iso.md`.

## Identidad X + Kavrion y tiempo de arranque (medición histórica 2026-12-17)

- Identidad X + Kavrion: la marca visible del sistema instalado es X + Kavrion:
  `/etc/os-release` expone `NAME/PRETTY_NAME="X"`, `ID=x`, `ID_LIKE=arch`,
  hostname `x` y `/etc/issue` `X (Kavrion)`. Entonces
  `kernel-abi/src/identity.rs` centralizaba la identidad; hoy la identidad de
  producto está en `repos/abi/src/identity.rs` (`kavrion-abi`) y
  `SYSNAME="Linux"` en `repos/abi-linux/src/identity.rs` (con
  `RELEASE="0.1.0-kavrion"`, `VERSION="#1 Kavrion 0.1.0"` y
  `VERSION_LINE="Kavrion version 0.1.0-kavrion (Kavrion) #1 Kavrion 0.1.0"`).
  El sistema instalado expone `/proc/version` como `Kavrion version
  0.1.0-kavrion (Kavrion) #1 Kavrion 0.1.0` y mantiene `uname -s` `Linux`
  (sysname ABI) para glibc/systemd/NetworkManager/iproute2;
  `/proc/sys/kernel/osrelease` es `0.1.0-kavrion`. El live arranca con el
  propio kernel Kavrion (KBI UEFI + initramfs live; ISO9660, SquashFS, loop y
  overlay; systemd-boot UEFI) sin `linux`, `mkinitcpio-archiso` ni `quiet`;
  `Startup finished` medido ~5,1 s en userspace y el arranque instalado
  conserva el mismo kernel y branding.
  systemd mantiene el aviso/taint `old-kernel` porque el número `0.1.0` es
  menor que 5.14; es benigno y no rompe la compatibilidad.
- Arranque (medición histórica 2026-12-17): `repos/fs/src/ext4_fs/dir_cache.rs`
  añade una caché de entradas de
  directorio por montaje (LRU de 16384 entradas, invalidada en mutaciones) y
  `inode_cache` usa referencias débiles; `ext4-ro` expone `readdir_inode(ino)`.
  En VM, `stat` de `/usr/bin/ls` pasó de 1.004 ms a 0.068 ms y
  `scandir+stat` de `/usr/bin` de 1365.6 ms a 186.7 ms. Fases medidas: firmware
  load 0.506 s, kernel-uefi start 0.633 s, kernel boot ok 0.640 s, entering
  userland 0.816 s, systemd start 1.163 s, local-fs 11.793 s, sysinit 22.375 s,
  basic 22.881 s, multi-user 25.879 s, login prompt 26.288 s.

## Pendientes

### Obligatorios del propietario

1. **Identidad del kernel:** cerrado con la identidad de producto en
   `repos/abi/src/identity.rs` y `SYSNAME="Linux"` en
   `repos/abi-linux/src/identity.rs`; la marca visible es X + Kavrion
   (`os-release` `NAME/PRETTY_NAME="X"`, `ID=x`, `ID_LIKE=arch`, hostname `x`,
   `/etc/issue` `X (Kavrion)`), `/proc/version` identifica Kavrion y el sysname
   sigue siendo `Linux` por ABI.
2. **Tiempo de arranque del kernel:** cerrado (2026-12-17); medido por fases y
   reducido de ~41 s a ~28 s de pared (~25 s de userspace, ~0.25 s de kernel)
   con la caché de directorios ext4.
3. **Instalación completa vía `xinstall`:** cerrado (2026-12-17) con
   `installer/validate.sh`, fallos fatales, NetworkManager por defecto,
   autoinstalación estricta y E2E `core` + `cidata` validados.

### Limitaciones conocidas

- La validación de QEMU/OVMF/KVM está en verde; queda la matriz en hardware
  físico UEFI (Secure Boot/TPM reales, portátiles y sobremesas de la lista de
  `kernel-drivers/docs/hardware-soportado.md`).
- Red: IPv6/ICMPv6, SACK/window scaling anunciado distinto de 0, WiFi/Bluetooth
  y NICs distintos de virtio/e1000e/r8169 quedan fuera de la validación actual.
- Almacenamiento avanzado: LUKS/dm-crypt, btrfs, exFAT/NTFS y FUSE no están
  implementados en el kernel; ISO9660 (Rock Ridge/Joliet), SquashFS
  (gzip/LZ4), dispositivos loop, overlay y arranque desde squashfs/ISO9660 sí
  están implementados y son la base del live Kavrion. `xinstall` instala raíz
  ext4 sin cifrar.
- Sin `ptrace` completo/SMP real/namespaces de usuario completos; KMA sigue en
  modo demostración; GPU acelerada nativa (Intel/AMD/NVIDIA) no es objetivo
  (GOP/simple-framebuffer + llvmpipe).
- Aviso/taint `old-kernel` de systemd por el número de versión `0.1.0`
  (menor que el umbral 5.14); benigno, la identidad ya es Kavrion.
- La ISO final vigente `out/kavrion-live-final69/kavrion-2026.12.20-x86_64.iso`
  (871.362.560 bytes, SHA-256
  `bb7c9166efcc76690623df12dda4ddad0a54dc50f8584d3664b7c623cb87e038`,
  `SOURCE_DATE_EPOCH=1797724800`) está construida, es reproducible bit a bit
  (`out/kavrion-live-final70/` con el mismo SHA-256) y está validada en libvirt
  real (`--phase all`: `live`, `auto` core e `installed`) con systemd 263-1; el
  TUI de `xinstall` se recorre completo por teclado PS/2/VGA con
  `ps2-tui-smoke.py`, y `smp-park-smoke.py` valida 12 y 16 vCPU. La ISO histórica
  `out/kavrion-live-final3/...` (SHA-256 `9eb1eb00...`) y la del ciclo con
  kernel Arch de compatibilidad `out/kavrion-online/...` (SHA-256
  `82243b58...`) quedan como referencias históricas. El E2E interactivo
  full/Hyprland con `final65` instaló 623 paquetes oficiales, 6 bases AUR
  (incluidos `quickshell-git` y `swayosd-git` con Ninja/`ppoll`) y
  `xfetch`/`xtop`; el wrapper de 3 h agotó el tiempo en el último paso de
  `x setup --user`, la finalización (`x setup --user`, `x kernel sync`, sellos
  `.updated`) se completó manualmente y el disco arranca con KBI/systemd-boot y
  SDDM activo. El login gráfico con contraseña inicia Hyprland 0.57.2 y
  Quickshell (verificado por teclado VNC, `loginctl`, `/run/user/1000/hypr` y
  `hyprctl version`; el autologin de SDDM también inicia Hyprland/Quickshell).
  La limitación del bus de usuario `dbus-broker` (`launcher_add_listener ...
  Invalid argument`) quedó resuelta con referencias compartidas en
  `SCM_RIGHTS`, `FIONREAD` de inotify, notificación de sockets al hacer
  `listen`, actualización del registro al renombrar sockets Unix y retirando
  `QT_WAYLAND_SHELL_INTEGRATION=layer-shell` del greeter SDDM. Quedan
  pendientes el release firmado de producción con claves/credenciales del
  propietario y la validación en hardware físico.
- Live Kavrion: cerrado en libvirt con ISO9660/SquashFS/loop/overlay,
  initramfs live y KBI UEFI; autoinstalación `core` y arranque instalado
  validados; el ciclo completo `--phase all` tardó ~13 min 25 s (core ~12 min 20 s
  frente a ~24 min). El E2E interactivo full/Hyprland completó la instalación
  de paquetes/AUR y el login gráfico Hyprland vía SDDM funciona con contraseña y
  con autologin; el release firmado de producción queda pendiente.
- Rendimiento y transparencia: el live muestra trazas propias
  `X (Kavrion): ...` (medio, ISO9660, loop, SquashFS, overlay) sin `quiet`;
  el log de arranque/instalación es visible por consola/serie y `Startup
  finished` queda en ~2,3-3,6 s. La extracción ext4-ro usa inserción de
  directorios desde el final, caché de ausencias y barreras diferidas con
  volcado al soltar el último inodo; `xpm` amortigua la extracción regular con
  `BufWriter` de 1 MiB y el instalador usa `parallel_downloads = 32`, con
  `XPM_EXTRACT_WORKERS=1` para evitar fragmentación; el heap del kernel
  (`free-list-alloc`) usa bins por tamaño y listas dobles O(1) (la lista libre
  lineal estancaba la extracción full); ACL POSIX,
  `readlinkat(fd, "", ...)`, locks OFD y `unshare(CLONE_NEWPID)` de
  compatibilidad están cubiertos por tests.
- `xpm`, `xpkg` y `xpm-aur` viven en repos `kavrion` y `scripts/repos.list`
  usa `dev` (igual que el resto de checkouts); los merges a `main` los decide
  el propietario.

### Kernel y hardware

- Validación en hardware físico UEFI con Secure Boot y TPM 2.0 reales.
- Capa opcional equisdots como paquetes/perfil/sesión, sin acoplarla al kernel
  ni a la imagen base.

## Ramas

| Repo | Estado de ramas |
|---|---|
| 16 repos de componentes | `scripts/repos.list` usa `dev` en todos (rutas bajo `repos/`, URLs `kavrion/<nombre>.git`, incluidos `abi-linux`/`abi-native`/`services`); `sync-repos.sh` deja `dev`. |
| `kavrion/libs-incubator` | `dev`; `sync-repos.sh` deja `dev`. |
| `kavrion/workspace` | `dev`. |
| `kavrion/xpm`, `kavrion/xpkg`, `kavrion/xpm-aur`, `kavrion/mkxiso`, `kavrion/meta` | `dev`; `sync-repos.sh` deja `dev` (`kernel-meta` privado en `.local/kernel-meta`). |
| `equislinux/*` | Remotos historicos de referencia; no se modifican desde este workspace. |

Los checkouts se dejan en `dev` según `scripts/repos.list`. Cada cambio se hace
en el repo correspondiente, no desde la raíz del workspace.


## Actualización 2026-12-27/28 — full ISO Hyprland E2E PASS

- E2E interactivo normal `--phase all` **PASS** en
  `.local/tmp/full-dev-install-run27/report.json`: SDDM + Hyprland 0.57.2 +
  Quickshell/equisdots (barra visible) + XWayland + `hyprctl` + validaciones.
- ISO full dev sin firmar: `out/kavrion-full-dev/kavrion-full-2026.12.20-x86_64.iso`,
  3,112,269,824 bytes, SHA256
  `b395b13213d888fb588dfbfbbf94bec405c7c0d4cab11abd882495400efa0927`.
- Instalación: mejor 61.3 s (run15), 89.4 s en run27 con host cargado; xlinux
  92 s. Target ext4 5888 MiB comprimido ~2.2 GiB.
- Ajustes clave: EGLDevice visible (sin `LIBGL_ALWAYS_SOFTWARE`, con
  `GBM_BACKEND=dri`), blur/shadows/animaciones Hyprland desactivados para
  llvmpipe, Quickshell lanzado en diferido, sysfs `device/drm` con render node,
  timeouts de poll/epoll/select calibrados, `recvmsg` Unix bloqueante, XSAVE/AVX
  BSP, fast-zstd, validación host-side (~3 s), teardown casi nulo.
- Pendiente: wallpaper xwww (EBADMSG SCM_RIGHTS), conflicto getty@tty1/SDDM y
  fuga de teclado PS/2, build de target desde cero, test mkxiso 629, warning
  ABI Qt/Quickshell, release firmado y hardware físico. Ver HANDOFF.

## Actualización 2026-12-29 — refactor ABI Fase 2/3 y limpieza de deuda neutral

- **Renombrado de repos y split de crates:** los repositorios del workspace
  perdieron el prefijo `kernel-`: `repos/abi` (package `kavrion-abi`, import
  `kavrion_abi`, contrato neutral KNA-1), `repos/boot` (`kernel-boot`),
  `repos/core` (`kernel-core`), `repos/drivers` (`kernel-drivers`),
  `repos/fs` (`kernel-fs`), `repos/gfx` (`kernel-gfx`), `repos/libs`
  (`kernel-libs`, subcrate `kma` en `repos/libs/kma`), `repos/net`
  (`kernel-net`), `repos/packaging`, `repos/tests`, `repos/tools`
  (`kernel-tools`) y `repos/user` (`kernel-user`); `repos/kernel` conserva su
  nombre. Se añadieron `repos/abi-linux`, `repos/abi-native` y
  `repos/services` (`kernel-services`). Los nombres de crate/package `kernel-*`
  no cambiaron salvo el nuevo `kernel-services`; `scripts/repos.list` apunta a
  las 16 rutas de componentes con URLs `kavrion/<nombre>.git` y rama `dev`, y
  `repos/tools/src/dist.rs` incluye los 16 repos en `SOURCE_REPOS`. Hay 17
  miembros en el workspace Cargo (14 repos de componentes + `libs/ext4-ro` +
  `libs/free-list-alloc` + `repos/libs/kma`).
- **`repos/services` (`kernel-services`, 779 tests):** contiene los servicios
  neutrales (acpi, ahci, console, crypto, drm, dynamic, e1000e, exec, fd, gfx,
  input, iommu, kma, loop_device, mmio_mapper, net, nvme, page_cache, pci,
  proc_backend, process, pty, sched, signals, smp, tpm, user, user_mem, vfs,
  virtio_*, console_io, init, poll_support, select, sysvipc, timer/timer::posix
  y `process/{limits,prctl,priority}`) con APIs `KernelError`/`KernelResult`
  (`KvError` de `kavrion-abi`), sin constantes ni structs Linux/`errno` y sin
  dependencias de `abi-linux`, `abi-native` ni `kernel`. Los frames de syscalls
  bloqueadas escriben estados neutrales `KvError::as_status()` mediante
  `process::result` (`AbiResultEncoder`, `set_result_encoder`, `encode_result`,
  `complete_slot_result`/`complete_slot_value`); el `encode_result` de
  `kernel/src/abi.rs` traduce a `-errno` solo para `AbiId::LINUX` con feature
  `abi-linux`. Seccomp se movió a `abi-linux` (`src/seccomp/`), quedando en
  servicios `no_new_privs` y `process::policy` con hooks
  `set_policy_reset_hook`/`set_policy_inherit_hook`, `force_policy_trap` y
  `terminate_current_for_policy`. Señales, frame de señal, `waitid`, `wait4`,
  `rt_sigtimedwait`/signalfd, inotify (`NotifyMask` en `fd/notify_mask.rs`),
  timerfd (`TimerfdCreateFlags`/`TimerfdSetFlags`), `ostype` fijo
  (`set_proc_ostype`/`proc_ostype`) y `NetSocket::take_error -> Option<KernelError>`
  quedaron neutrales con hooks/codecs que instala `abi-linux`. La feature
  `test-support = []` expone helpers de prueba con
  `cfg(any(test, feature = "test-support"))`; `abi-linux` la usa como
  dev-dependency y hace `pub use kernel_services`. `CURRENT_ABI: AtomicU16` en
  `process/table.rs` (`publish_current_abi`, actualizado en init, scheduler,
  exec y tests) evita tomar `PROCESSES` en `current_abi_id()` por syscall.
- **`repos/abi-linux` (`abi-linux`, 404 tests con `kernel-adapter` y 49
  standalone):** mantiene el contrato Linux opcional y añade `src/dispatch/`
  (62 archivos), `src/seccomp/{mod,abi,engine,tests}.rs` (contrato siempre;
  motor con `kernel-adapter`) y `src/signal_frame.rs` (codec Linux de
  `rt_sigframe`/`siginfo_t`/`ucontext_t`, validación canónica ring3 y altstack;
  los tests de layout se movieron aquí). `dispatch::install_kernel_hooks()`
  instala result encoder, hooks de política seccomp, `waitid`/`wait4`,
  signal-wait, signalfd, inotify y signal-frame; `kernel/src/init.rs` lo llama
  en el bloque `#[cfg(feature = "abi-linux")]`, junto con
  `set_result_encoder(crate::abi::encode_result)` y
  `set_proc_ostype(abi_linux::identity::SYSNAME)`. `kernel-user` usa
  `default-features = false` y solo enlaza `kavrion-abi`. El manifiesto
  `abi-linux.toml` (schema 1, `default=false`) y el `PKGBUILD` de
  `kavrion-abi-linux` existen.
- **`repos/abi` (`kavrion-abi`, 22 tests):** contrato neutral KNA-1; conserva
  los tipos compartidos que siguen usándose en servicios (`Timespec`, `Timeval`,
  `Rlimit`, `Termios`, `WinSize`, `Itimerval`, `Itimerspec`, escalares,
  `CLOCK_*`, `seek`, `PeerCredentials`). `UtsName`, `SockaddrIn`, `SigEvent` y
  `SignalfdSiginfo` se movieron a `repos/abi-linux/src/structs.rs` y ya no están
  en el crate neutral. `abi-native` sigue con 2 tests.
- **`repos/kernel` delgado:** `src/lib.rs` reexporta los módulos de
  `kernel-services`; `src/init.rs` mantiene la secuencia de arranque, usa
  `kernel_services::init` para allocator/initramfs/espacios y registra
  `set_result_encoder(crate::abi::encode_result)`; `src/abi.rs` registra
  `NATIVE_PERSONALITY` siempre y `LINUX_PERSONALITY` solo con
  `#[cfg(feature = "abi-linux")]` apuntando a `abi_linux::dispatch::dispatch`;
  `dispatch_current` hace match directo (`NATIVE`/`LINUX`) sin trait object y
  `dispatch_for` conserva el registro estático. El dispatcher nativo KNA-1
  cubre `VERSION` (copia validada con `kernel_services::user_mem::write_user`),
  `TASK_SELF`, `YIELD` y `EXIT`; el resto devuelve `KvError::NotSupported`.
  `src/native.rs` implementa el init nativo por defecto; features:
  `default = ["abi-native"]`, `abi-native = []`, `abi-linux = ["dep:abi-linux"]`,
  `uefi = ["dep:uefi", "dep:free-list-alloc"]`. El build por defecto es
  native-only (`cargo tree -p kernel` no incluye `abi-linux`); el perfil
  Arch-compat activa `--features abi-linux`.
- **`repos/core` (`kernel-core`, 225 tests + 5 de arquitectura):** `int 0x80`
  quedó fuera de `kernel-core` como lógica Linux: `set_int80_hook`/
  `clear_int80_hook` (`Int80Hook = fn(&mut InterruptFrame)`) delegan en la
  personalidad y, sin hook ni handler, devuelven
  `KernelError::NotSupported.as_status()`; se eliminaron las constantes y la
  consola Linux heredadas.
- **Validación 2026-12-29 (local, sin CI remota ni commits/pushes):**
  `cargo test --workspace --offline --no-fail-fast -- --test-threads=1` =
  **2891 passed, 0 failed, 1 ignored** (`kernel-services` 779; `abi-linux` 404
  con adaptador y 49 standalone; `kavrion-abi` 22; `abi-native` 2; `kernel` 4
  por defecto y 4 con `abi-linux`; `kernel-core` 225 + 5 de arquitectura;
  `kernel-fs` 406; `kernel-net` 221; `kernel-drivers` 397; `kernel-user` 23;
  `kernel-tools` 6). `cargo fmt --check` OK; clippy host
  (`--workspace --all-targets --offline -- -D warnings`) OK; clippy bare-metal
  (`-p kernel --target x86_64-unknown-none`, default y con
  `--features abi-linux`) OK; clippy UEFI (`--features uefi,abi-linux --bin
  kernel-uefi`) OK. `repos/packaging/tests/run.sh` OK (`kernel-packaging: ok`);
  `mkxiso/tests/test.sh` no se re-ejecutó tras la última oleada; última
  ejecución: 785 passed, 1 failed (caso 629 preexistente), 0 skipped. No
  ejecutados: smokes QEMU/libvirt/E2E, builds de ISO, `cargo xtask uefi`,
  `xpm`/`xpkg`/`xpm-aur`; no hay VM ni build corriendo.
- **Deuda restante honesta:** siguen siendo superficies de servicio/protocolo
  `/proc`, `/sys`, cgroup2 y sus backends en `kernel-fs`/servicios; netlink y
  `net/netlink_socket`; DRM/input/console termios e ioctls UAPI; structs
  POSIX/Linux compartidos (`Termios`, `WinSize`, `Timeval`, `Itimerval`,
  `Itimerspec`, `Rlimit`) en `kavrion-abi`; tablas wire 9P2002.L/netlink
  (`wire_error`, `linux_errno`) como codecs de protocolo; y loader
  ELF/auxv/platform Linux en servicios. Los servidores KNA-1 nativos completos
  (VM/IPC/FS por handles), el userland ring3 nativo, ARM/aarch64 y microkernel
  son el siguiente gran bloque. El init nativo actual es consola de línea en
  contexto kernel y el perfil compat sigue usando Arch/systemd/Hyprland con
  `abi-linux`.
