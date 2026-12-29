# Estado y roadmap

Última revisión: 2026-12-29. Este documento resume el estado del kernel y del
workspace. El detalle por subsistema vive en la documentación técnica de cada
repo, indexada en [`tecnica.md`](tecnica.md). El corte 2026-12-29 está
commiteado, pusheado a `dev` y mergeado a `main` mediante PR en todos los
repos del workspace; el árbol está limpio y `origin/main` y `origin/dev`
coinciden en contenido.

## Resumen

| Área | Estado |
|---|---|
| Fases F0-F4.4 | Cerradas en VM; Mesa llvmpipe y sesión Wayland genérica verdes sin shim. |
| F5 / F6 | Cerradas en VM: NVMe, xHCI, e1000e, IOMMU, TPM2, KMA-M3, sandbox real, systemd 262 hasta `multi-user.target`, login serie y login interactivo. |
| Red e interfaces | TCP fiable (retransmisión SYN/datos, RTO/RTT, reensamblado OOO, ventana del peer, congestión, TIME_WAIT, keepalive, errores ICMP), DHCP con renovación/rebinding, mutaciones reales de `NETLINK_ROUTE` (FIB/ARP/link/addr), socket options (`SO_PRIORITY`, `SO_BINDTODEVICE`, timeouts, `MSG_PEEK`), salida WAN verificada en QEMU (`curl` HTTPS a Internet) además de `lo`/`eth0` en sysfs/uevent, `ip a`/`ip route`, NetworkManager, HTTP/TCP contra `10.0.2.2`. |
| Arranque instalado | Initramfs oficial, KBI y `systemd-boot` (`timeout 0`) validados en QEMU/OVMF; la imagen full instalada con `final65` arranca, muestra `Kavrion version 0.1.0-kavrion`, login serie y SDDM activo; el ciclo `core` `--phase all` pasa `live`/`auto`/`installed`. El login gráfico Hyprland vía SDDM funciona con contraseña (teclado VNC): inicia Hyprland 0.57.2 y Quickshell (`hyprctl version` responde); `power-profiles-daemon.service` es la única unidad fallida. La causa raíz del fallo previo de `dbus-broker` de usuario era `SCM_RIGHTS` con slots ocultos sujetos a `RLIMIT_NOFILE`; ahora comparte referencias `FdObject`, y se corrigieron `FIONREAD` de inotify y `bind`/`listen`/`rename` de sockets Unix. `/proc/<pid>/status` publica `SigPnd`/`ShdPnd`/`SigBlk`/`SigIgn`/`SigCgt` reales; identidad X + Kavrion (`os-release` con `NAME/PRETTY_NAME="X"`, `ID=x`, `ID_LIKE=arch`, hostname `x`, `/etc/issue` `X (Kavrion)`; `/proc/version` Kavrion con sysname `Linux` por ABI). |
| Empaquetado | `kavrion-kernel` y `kavrion-kernel-policy` con `makepkg`/`xpkg`; `repos/packaging/tools/build-packages.sh` genera 11 `.xp` y repo local `kavrion.db` firmado con GPG (`sig_level=required`, keyring y scriptlets acotados). Herramientas en repos `kavrion/xpm`, `kavrion/xpkg`, `kavrion/xpm-aur`; `xpm-aur` gestiona AUR sobre `xpm` con procedencia y resolución de dependencias. |
| Instalador | `xinstall` adaptado a Kavrion: GPT (ESP FAT32 + raíz ext4), xpm, `x setup`, `systemd-boot` + KBI, usuario, NetworkManager habilitado por defecto, perfiles de escritorio Hyprland/KDE/Sway/Niri/GNOME con listas oficiales y `.aur` (instaladas con `xpm-aur`), autoinstalación por `cidata`, cancelación/EOF segura y log interactivo en `/tmp/kavrion-install.log`, validación post-instalación (`repos/packaging/installer/validate.sh`); SDDM Wayland/XKB/wallpaper y staging/rollback de KBI. |
| ISO | **ISO online de X con live Kavrion real** en `out/kavrion-live-final69/kavrion-2026.12.20-x86_64.iso` (871.362.560 bytes, SHA-256 `bb7c9166efcc76690623df12dda4ddad0a54dc50f8584d3664b7c623cb87e038`, `SOURCE_DATE_EPOCH=1797724800`): segundo build independiente en `out/kavrion-live-final70/` con el mismo SHA-256 bit a bit; sistema **systemd 263-1** y correcciones del 2026-12-24/25 (PS/2/VGA, SMP >8 vCPU, O_NONBLOCK de consola, branding systemd y consola GOP monocroma a pantalla completa sin franjas, con ANSI/cursor/UTF-8). El live arranca con kernel Kavrion propio mediante ISO9660 + SquashFS + loop + overlay y systemd-boot UEFI, sin `linux`/`mkinitcpio-archiso` ni `quiet`; perfiles `profile/` (core) y `profile-full/` (Hyprland), `kavrion_overlay="online"` sin `.xp` ni repo local. Generador `mkxiso` con modos `iso`/`netboot`/`bootstrap`, perfiles archiso-compatibles, `--dry-run`, `--resume`, rootless, erofs/ext4+squashfs, Secure Boot/firmas, dm-verity, SBOM y reproducibilidad (última ejecución de la jornada: 785 passed, 1 failed por el caso 629 preexistente, 0 skipped; no re-ejecutado tras la última oleada); `mkarchiso` queda como legado. Validación libvirt real: `--phase all` (`live`, `auto` core con `X_AUR_TOOLS=0` e `installed`) verde con `repos/tests/qemu/libvirt-live-smoke.py`; branding X + Kavrion y `/proc/version` Kavrion en live e instalado. El ciclo `--phase all` tardó 13 min 25 s y la autoinstalación core ~12 min 20 s (mejora desde ~24 min) tras amortiguar la extracción regular de `xpm` con `BufWriter` de 1 MiB y subir `parallel_downloads` a 32 en el instalador. |
| Filesystems y datos | ext4 persiste uid/gid/mode/times/nlink, xattrs/ACL/`security.capability`, `mknod`, `fsync`/`sync` reales y `statfs`; driver vfat lectura/escritura (ESP); `devfs` con nodos de bloque escribibles; virtio-blk con flush; `kernel-drivers` aporta ECAM/PCIe, AHCI, xHCI/HID, firmware, r8169, HDA y energía con tests de host; AHCI y PS/2 están cableados en el arranque y el resto queda documentado para integración. |
| Seguridad y límites | Autorización UID/CAP en señales, reboot, chroot, setpriority y capget remoto; `noexec`/`nodev`/`nosymfollow`, `openat2` con `RESOLVE_*`, `O_NOFOLLOW`, seccomp letal, CSPRNG ChaCha20 con RDRAND/RDSEED; `EFER.NXE`, `CR0.WP`, SMEP/SMAP; COW fork, 2048 procesos, 4096 fds, rutas 4 KiB, argv/envp grandes y tmpfs sin techo de 64 MiB. |
| Tests de host | Corte 2026-12-29 (extracción de semántica Linux residual y KNA-1 ampliada): `cargo test --workspace --offline --no-fail-fast -- --test-threads=1` = 3006 passed, 0 failed, 1 ignored (reparto: `kavrion-abi` 33, `abi-native` 3, `abi-linux` 773 = 50 contrato + 723 adaptador, `kernel-boot` 3, `kernel-core` 230 + 5 de arquitectura, `kernel-services` 705, `kernel-fs` 280, `kernel-net` 166, `kernel-gfx` 59 unit + 28 integración, `kernel-drivers` 404, `kernel-libs` 61, `kernel-user` 22, `kernel-tools` 6, `kernel` 5, `libs/ext4-ro` 120, `libs/free-list-alloc` 14, `kma` 88 + 1 doctest; aparte, `abi-linux` da 50 tests con `--no-default-features` y `kernel` da 5 con `--features abi-linux`). `cargo fmt --check`, clippy host + bare-metal (default y con `abi-linux`) + UEFI (`--features uefi,abi-linux`) limpios; `cargo xtask uefi --release --offline` OK; UEFI native-only `--features uefi` OK; `repos/packaging/tests/run.sh` OK (`kernel-packaging: ok`); `mkxiso/tests/test.sh` no se re-ejecutó tras la última oleada y su última ejecución dio 785 passed, 1 failed (caso 629 preexistente), 0 skipped. No se ejecutaron smokes QEMU/libvirt/E2E, builds de ISO ni `xpm`/`xpkg`/`xpm-aur`. Validación histórica 2026-12-25: 2833 tests (1 ignorado), `kernel-packaging` 252 checks, `mkxiso` 786/786, `xpm` 564, `xpkg` 335, `xpm-aur` 83; libvirt real con `repos/tests/qemu/libvirt-live-smoke.py` (fases `live`, `auto` e `installed`). Smokes QEMU/KVM históricos verdes: boot, DHCP/net/TCP cliente y servidor, TLS, DRM/GPU/input/fbcon/compositor, ext4/NVMe/virtio/particiones/9p/persist/overlay, sandbox, señales/PTY/job control, bash/ash/fsmeta y xHCI. |
| CI | Sin CI remoto: pruebas, builds y verificaciones solo en local. Los workflows del workspace quedan solo `workflow_dispatch` y no son dependencia; la matriz local `scripts/ci-release-matrix.sh` pasó en la validación local del 2026-12-20 (16 PASS / 0 FAIL / 7 SKIP: `f6-*`/`mesa`/`wayland` sin rootfs cacheado, `dist`/`secureboot`/`tpm` opt-in). |

Las validaciones QEMU/libvirt/E2E/ISO, `mkxiso` y `xpm`/`xpkg`/`xpm-aur`
reflejadas en este documento son históricas (con su fecha); no se
re-ejecutaron en la oleada del corte 2026-12-29.

## Correcciones históricas del 2026-12-24/25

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

## F6, arranque y red (validación histórica 2026-12-17)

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
los falsos `POLLNVAL`. Artefactos de esa validación:
`cache/live-test/install-target.qcow2` y `cache/live-test/final4-serial.log`
(~28 s de pared hasta login; `Startup finished in 250ms (kernel) + 24.897s
(userspace) = 25.148s`). La instalación offline `core` y la autoinstalación con
`cidata` pasaron la validación post-instalación; el detalle está en
`repos/packaging/docs/instalador-y-iso.md`.

## Identidad X + Kavrion y tiempo de arranque (medición histórica 2026-12-17)

- Identidad X + Kavrion: la marca visible del sistema instalado es X + Kavrion:
  `/etc/os-release` expone `NAME/PRETTY_NAME="X"`, `ID=x`, `ID_LIKE=arch`,
  hostname `x` y `/etc/issue` `X (Kavrion)`. Entonces
  la identidad se centralizaba en `src/identity.rs` del antiguo repo
  `kernel-abi` (hoy `repos/abi`); hoy la identidad de producto está en
  `repos/abi/src/identity.rs` (`kavrion-abi`) y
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
   `repos/packaging/installer/validate.sh`, fallos fatales, NetworkManager por defecto,
   autoinstalación estricta y E2E `core` + `cidata` validados.

### Limitaciones conocidas

- La validación de QEMU/OVMF/KVM está en verde; queda la matriz en hardware
  físico UEFI (Secure Boot/TPM reales, portátiles y sobremesas de la lista de
  `repos/drivers/docs/hardware-soportado.md`).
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
- La última ISO construida es
  `out/kavrion-live-final69/kavrion-2026.12.20-x86_64.iso`
  (871.362.560 bytes, SHA-256
  `bb7c9166efcc76690623df12dda4ddad0a54dc50f8584d3664b7c623cb87e038`,
  `SOURCE_DATE_EPOCH=1797724800`); es reproducible bit a bit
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
  usa `dev` (igual que el resto de checkouts); el corte 2026-12-29 está
  commiteado, pusheado a `dev` y mergeado a `main` mediante PR en todos los
  repos del workspace.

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

El corte 2026-12-29 está commiteado, pusheado a `dev` y mergeado a `main`
mediante PR en todos los repos del workspace; el árbol está limpio y
`origin/main` y `origin/dev` coinciden en contenido. Los checkouts se dejan en
`dev` según `scripts/repos.list`. Cada cambio se hace en el repo correspondiente,
no desde la raíz del workspace.

## Actualización histórica 2026-12-27/28 — full ISO Hyprland E2E PASS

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

## Actualización 2026-12-29 (primera oleada) — resumen histórico

La primera oleada del día cerró el split neutral base: repositorios renombrados
sin prefijo `kernel-`, nuevos repos `abi-linux`, `abi-native` y `services`,
contrato `kavrion-abi` reducido a primitivas neutrales, `kernel-services`
inicial sin seccomp/señales Linux/waitid/wait4/signalfd/inotify/timerfd ni
`ostype` fijo, `abi-linux` con contrato + dispatcher + seccomp + frame de señal,
`kernel` native-only por defecto con `abi-linux` opcional y `kernel-core` con
`int 0x80` neutral. Los conteos y detalles de aquella pasada quedaron
sustituidos por la extracción de semántica Linux residual y la ampliación de
KNA-1 documentadas en la sección siguiente y en el último corte de
`HANDOFF.md`.

## Actualización 2026-12-29 — extracción de semántica Linux residual y KNA-1 ampliada (corte actual)

- **Corte 2026-12-29 commiteado, pusheado a `dev` y mergeado a `main` mediante
  PR en todos los repos del workspace; árbol limpio y `origin/main` y
  `origin/dev` coinciden en contenido.** Sobre la base neutral anterior se
  extraen de `services`, `fs`, `net`, `gfx` y `drivers` la semántica Linux
  residual y se concentra en `abi-linux`; `kernel-services` queda con 705 tests
  neutrales, `abi-linux` con 773 (50 contrato + 723 adaptador) y `kavrion-abi`
  con 33.
- **Red:** `kernel_net::network` neutral (`IpFamily`, `LinkFlags`, `OperState`,
  `DeviceType`, `RouteScope`, `RouteProtocol`, `RouteKind`, `RouteTable`,
  `RouteFlags`, `NeighborState`, `RouteLink/Addr/Entry/Neighbor/Snapshot/
  Provider`); servicios con `SocketOption*`/`TimestampingFlags`/`DeviceName`,
  `AuxData`/`ReceivedAux`/`SocketRights` sin `cmsghdr`/`SCM_*`, `ShutdownHow`,
  `MAX_UNIX_PATH=108`, `MessageSocket`/`MessageProtocol`/`NetlinkOption`;
  `repos/abi-linux/src/dispatch/net/` aloja `sockopt_uapi.rs`, `cmsg.rs`,
  `unix_addr.rs`, `netlink_uapi.rs`, `netlink/{wire,generic,uevent,route/**}` y
  `linux_errno`; se eliminó `src/net/uevent.rs` de `repos/services`;
  `repos/abi-linux/abi-linux.toml` declara `contract_tests=50`,
  `adapter_tests=723`. `kernel-net` conserva IPPROTO IANA en cabeceras IPv4 y
  tablas numéricas rtnetlink privadas en `repos/net/src/netlink/route.rs` (sin
  API pública) con `repos/net/src/network/convert.rs`.
- **Input/DRM/display:** `kernel-gfx::input`/`drm` neutrales (`EventType`,
  `InputEvent` sin layout Linux, `DisplayMode`/`DisplayFormat`/`DumbBuffer`/
  `PlaneRequest`/`PageFlip`/`BlobData`/`DrmEvent`/`Capability`, `DrmError`);
  services solo hooks (`InputDeviceOps`/`InputEventCodec`/`DrmIoctlHook`/
  `DrmEventCodec`); se eliminaron `src/drm/ioctl*` y `src/input/ioctl.rs` de
  `repos/services`; toda la uAPI Linux en
  `repos/abi-linux/src/dispatch/io/{drm,input}/**`; HID→evdev Linux en
  `repos/abi-linux/src/dispatch/io/input/{hid,firmware}.rs`; drivers emiten
  `InputEvent` neutral y `repos/drivers/src/firmware.rs` expone `FirmwarePaths`
  neutral inyectable (default sin `/lib/firmware`; política Linux en
  `abi-linux`). `repos/tests/userland/compositor.rs` aún usa constantes DRM
  antiguas (fuera de workspace tests).
- **Proceso/exec/señales/seguridad:** RLIMIT neutral (`Resource`/
  `ResourceLimit`), Linux `Rlimit`/`RLIMIT_*`/`prlimit64` en `abi-linux`;
  wait/waitid/wait4 y señales neutrales con hooks;
  `repos/abi-linux/src/signal_frame.rs`; seccomp BPF en
  `repos/abi-linux/src/seccomp/`; file caps/securebits/exec privilege en
  `repos/abi-linux/src/security_uapi/` con
  `ExecPolicyHook`/`FilePrivilegeReader`; `repos/services/src/vfs/security.rs`
  por nombre/hook; exec/dynamic neutrales con hooks
  `ImageFormat`/`AuxvProfile`/`ScriptInvocationHook`; ELF Linux/`PT_INTERP`/
  auxv/shebang en `repos/abi-linux/src/dispatch/process/exec/` y
  `repos/abi-linux/src/dispatch/process/exec_format.rs`; `kavrion-abi` solo con
  tipos neutrales (`Timespec`, escalares, `CLOCK_*`, `PeerCredentials`,
  flags/handles/ipc/syscall/VM/FS metadata); todos los layouts Linux
  (`Timeval`/`Itimerval`/`Itimerspec`/`Termios`/`WinSize`/`Rlimit`/
  `SignalfdSiginfo`/`UtsName`/`SockaddrIn`/`SigEvent`) en
  `repos/abi-linux/src/structs.rs`; runtime Linux en
  `repos/abi-linux/src/user_runtime/` (`user-runtime`); `repos/user` nativo
  KNA-1 sobre `kavrion-abi`.
- **VFS/montajes/vistas:** `MountFlags` con `NOSYMFOLLOW`; `MountRequest`/
  `UmountRequest` neutrales; flags Linux de montaje/`fsconfig`/`at` en
  `repos/abi-linux/src/dispatch/fs/`; `dev_t` neutral en `kernel_fs::vfs` y
  conversión Linux en `repos/abi-linux/src/dispatch/fs/meta.rs`; vistas
  `/proc`, `/sys`, cgroup2, `/dev`, `/dev/pts` y `/dev/kmsg` movidas a
  `repos/abi-linux/src/linux_views/` e instaladas por `linux_views::install()`
  desde `repos/kernel/src/init.rs`; `kernel-fs` (280 tests) con
  contenedores/hooks y fallbacks mínimos (`repos/fs/src/sysfs/fallback.rs`,
  `repos/fs/src/devfs/catalog.rs`); `vfs::init` ya no monta
  ProcFs/SysFs/DevPtsFs/Cgroup2Fs; tests de vistas (130+) movidos a
  `abi-linux`.
- **Consola/PTY/SysV/poll/select/klog/timer:** terminal neutral en
  `repos/services/src/console/terminal.rs` y termios/ioctls en
  `repos/abi-linux/src/dispatch/io/console.rs`;
  `Readiness`/`Interest`/`EpollOp` neutrales y layouts Linux con límite
  1024/rutas especiales en `repos/abi-linux/src/dispatch/{poll,select}.rs`;
  SysV IPC neutral en servicios y estado/uAPI en
  `repos/abi-linux/src/dispatch/sysvipc/`; klog ring neutral y `/dev/kmsg` 1:11
  en `repos/abi-linux/src/linux_views/kmsg.rs`; timers services en
  ns/Timespec y marshalling Linux en `repos/abi-linux/src/dispatch/time/`;
  sockopt timeouts con `Duration` y `timeout_from_timeval`/`to_timeval`;
  scheduler `NICE_TO_WEIGHT`.
- **Core/ABI/KNA:** `kernel-core` (230 tests + 5 de arquitectura) con
  `WriteExecutePolicy::{Strict,AllowUser}` y hooks (`Strict` en nativo,
  `AllowUser` instalado por `repos/abi-linux/src/linux_entry.rs`; default de
  librería `AllowUser`), `SyscallEntryLayout`/`RegisterSlot`/`NEUTRAL_FMASK`/
  `set_entry_layout`, `int 0x80` neutral;
  `repos/abi-linux/src/linux_entry.rs` con `LINUX_FMASK=0x257fd5`,
  `LINUX_ENTRY_LAYOUT`, hook int80 e `install`/`uninstall`. `kavrion-abi`
  ampliado con `Handle`/`Rights`/`ObjectKind`, `IpcHub`,
  `FileMetadata`/`FsDirEntry`, `VmMapRequest`, `TimerSpec` y features
  `HANDLES|IPC|EVENT_QUEUE|HANDLE_FS|TIMERS|VM|CONSOLE|TIME`.
  Dispatcher nativo en `repos/kernel/src/abi.rs` implementa VERSION/EXIT/YIELD/
  TASK_SELF/CONSOLE_WRITE/TIME_*/HANDLE_*/CHANNEL_*/EVENT_WAIT/VM_*/FS_*/
  TIMER_*; solo `TASK_SPAWN` queda reservado `NotSupported`. Límites: 32
  handles/4 canales/8 timers/16 mappings; canales sin transferencia de handles
  (flags HANDLES/CLOSE -> `NotSupported`); VM anónimo privado W^X/FIXED/LAZY sin
  SHARED/RESERVE/GUARD ni unmap/protect parciales; FS solo ficheros regulares/
  directorios, buffers 64 KiB, path 4096, FDs internos ocultos; `EVENT_WAIT`
  con timer/deadline y polling con `yield_current` (sin cola de espera nativa
  aún).
- **Validación 2026-12-29 (local, sin CI remota; corte commiteado, pusheado a
  `dev` y mergeado a `main` mediante PR):**
  `cargo test --workspace --offline --no-fail-fast -- --test-threads=1` =
  **3006 passed, 0 failed, 1 ignored** (`kavrion-abi` 33, `abi-native` 3,
  `abi-linux` 773 = 50 contrato + 723 adaptador, `kernel-boot` 3,
  `kernel-core` 230 + 5 arquitectura, `kernel-services` 705, `kernel-fs` 280,
  `kernel-net` 166, `kernel-gfx` 59 unit + 28 integración, `kernel-drivers`
  404, `kernel-libs` 61, `kernel-user` 22, `kernel-tools` 6, `kernel` 5,
  `libs/ext4-ro` 120, `libs/free-list-alloc` 14, `kma` 88 + 1 doctest; aparte,
  `abi-linux` da 50 tests con `--no-default-features` y `kernel` da 5 con
  `--features abi-linux`). `cargo fmt --check` OK; clippy host/bare-metal
  (default y `abi-linux`)/UEFI (`uefi,abi-linux`) OK; `cargo xtask uefi
  --release --offline` OK; UEFI native-only `--features uefi` OK;
  `repos/packaging/tests/run.sh` OK. No ejecutados: smokes QEMU/libvirt/E2E,
  build ISO, `mkxiso` (última pasada previa 785/786, caso 629 preexistente),
  `xpm`/`xpkg`/`xpm-aur`.
- **Deuda restante honesta:** `TASK_SPAWN`/transferencia de handles IPC/VM
  shared/reserve/guard/parcial/timers wait-queue pendientes de servicios
  nativos; `repos/abi-linux/abi-linux.toml` `signed=false` (sin clave del
  propietario en el workspace); tablas rtnetlink privadas en
  `repos/net/src/netlink/route.rs`; fallbacks mínimos en
  `repos/fs/src/sysfs/fallback.rs` y `repos/fs/src/devfs/catalog.rs`;
  comentarios residuales en `repos/services/src/fd/mount.rs`;
  `repos/tests/userland/compositor.rs` con constantes DRM antiguas; wrapper
  `dynamic::plan_main(&Elf64Header)`/`ElfError` en
  `repos/services/src/dynamic/mod.rs` usado por
  `repos/abi-linux/src/dispatch/mm.rs`; default `AllowUser` en
  `repos/core/src/policy.rs`; reloj/timers KNA con polling/yield;
  `kavrion-abi` aún conserva `Timespec`, escalares y `CLOCK_*`. Pendientes:
  userland ring 3 nativo completo, revalidación E2E Arch-compat,
  ARM/aarch64/microkernel, release firmado y hardware físico.
