# Estado y roadmap

Última revisión: 2026-12-25. Este documento resume el estado del kernel y del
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
| ISO | **ISO online de X con live Kavrion real** en `out/kavrion-live-final69/kavrion-2026.12.20-x86_64.iso` (871.362.560 bytes, SHA-256 `bb7c9166efcc76690623df12dda4ddad0a54dc50f8584d3664b7c623cb87e038`, `SOURCE_DATE_EPOCH=1797724800`): segundo build independiente en `out/kavrion-live-final70/` con el mismo SHA-256 bit a bit; sistema **systemd 263-1** y correcciones del 2026-12-24/25 (PS/2/VGA, SMP >8 vCPU, O_NONBLOCK de consola, branding systemd y consola GOP monocroma a pantalla completa sin franjas, con ANSI/cursor/UTF-8). El live arranca con kernel Kavrion propio mediante ISO9660 + SquashFS + loop + overlay y systemd-boot UEFI, sin `linux`/`mkinitcpio-archiso` ni `quiet`; perfiles `profile/` (core) y `profile-full/` (Hyprland), `kavrion_overlay="online"` sin `.xp` ni repo local. Generador `mkxiso` con modos `iso`/`netboot`/`bootstrap`, perfiles archiso-compatibles, `--dry-run`, `--resume`, rootless, erofs/ext4+squashfs, Secure Boot/firmas, dm-verity, SBOM y reproducibilidad (786 tests rootless); `mkarchiso` queda como legado. Validación libvirt real: `--phase all` (`live`, `auto` core con `X_AUR_TOOLS=0` e `installed`) verde con `repos/kernel-tests/qemu/libvirt-live-smoke.py`; branding X + Kavrion y `/proc/version` Kavrion en live e instalado. El ciclo `--phase all` tardó 13 min 25 s y la autoinstalación core ~12 min 20 s (mejora desde ~24 min) tras amortiguar la extracción regular de `xpm` con `BufWriter` de 1 MiB y subir `parallel_downloads` a 32 en el instalador. |
| Filesystems y datos | ext4 persiste uid/gid/mode/times/nlink, xattrs/ACL/`security.capability`, `mknod`, `fsync`/`sync` reales y `statfs`; driver vfat lectura/escritura (ESP); `devfs` con nodos de bloque escribibles; virtio-blk con flush; `kernel-drivers` aporta ECAM/PCIe, AHCI, xHCI/HID, firmware, r8169, HDA y energía con tests de host; AHCI y PS/2 están cableados en el arranque y el resto queda documentado para integración. |
| Seguridad y límites | Autorización UID/CAP en señales, reboot, chroot, setpriority y capget remoto; `noexec`/`nodev`/`nosymfollow`, `openat2` con `RESOLVE_*`, `O_NOFOLLOW`, seccomp letal, CSPRNG ChaCha20 con RDRAND/RDSEED; `EFER.NXE`, `CR0.WP`, SMEP/SMAP; COW fork, 2048 procesos, 4096 fds, rutas 4 KiB, argv/envp grandes y tmpfs sin techo de 64 MiB. |
| Tests de host | Workspace en verde (2026-12-25): 2833 tests (1 ignorado), `cargo fmt --check`, clippy host + UEFI limpios; `kernel-packaging/tests/run.sh` OK (252 checks `ok -`), `mkxiso/tests/test.sh` 786/786, `xpm` 564, `xpkg` 335, `xpm-aur` 83; validación real en libvirt con `repos/kernel-tests/qemu/libvirt-live-smoke.py` (fases `live`, `auto` e `installed`). Smokes QEMU/KVM históricos verdes: boot, DHCP/net/TCP cliente y servidor, TLS, DRM/GPU/input/fbcon/compositor, ext4/NVMe/virtio/particiones/9p/persist/overlay, sandbox, señales/PTY/job control, bash/ash/fsmeta y xHCI. |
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
`repos/kernel-packaging/docs/instalador-y-iso.md`.

## Identidad X + Kavrion y tiempo de arranque (medición histórica 2026-12-17)

- Identidad X + Kavrion: la marca visible del sistema instalado es X + Kavrion:
  `/etc/os-release` expone `NAME/PRETTY_NAME="X"`, `ID=x`, `ID_LIKE=arch`,
  hostname `x` y `/etc/issue` `X (Kavrion)`. `kernel-abi/src/identity.rs`
  centraliza `SYSNAME="Linux"`, `RELEASE="0.1.0-kavrion"`,
  `VERSION="#1 Kavrion 0.1.0"` y
  `VERSION_LINE="Kavrion version 0.1.0-kavrion (Kavrion) #1 Kavrion 0.1.0"`.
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
- Arranque (medición histórica 2026-12-17): `kernel-fs/src/ext4_fs/dir_cache.rs`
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

1. **Identidad del kernel:** cerrado con `kernel-abi/src/identity.rs`; la marca
   visible es X + Kavrion (`os-release` `NAME/PRETTY_NAME="X"`, `ID=x`,
   `ID_LIKE=arch`, hostname `x`, `/etc/issue` `X (Kavrion)`), `/proc/version`
   identifica Kavrion y el sysname sigue siendo `Linux` por ABI.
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
- `xpm`, `xpkg` y `xpm-aur` viven en repos `kavrion` con `main` y `dev`; los
  cambios están en el árbol de trabajo de `dev` y los merges a `main` los decide
  el propietario.

### Kernel y hardware

- Validación en hardware físico UEFI con Secure Boot y TPM 2.0 reales.
- Capa opcional equisdots como paquetes/perfil/sesión, sin acoplarla al kernel
  ni a la imagen base.

## Ramas

| Repo | Estado de ramas |
|---|---|
| 13 repos de componentes | `main` y `dev`; `sync-repos.sh` deja `dev`. |
| `kavrion/libs` | `main` y `dev`. `sync-repos.sh` deja `dev`. |
| `kavrion/workspace` | `main` y `dev`; `sync-repos.sh`/desarrollo en `dev`. |
| `kavrion/xpm`, `kavrion/xpkg`, `kavrion/xpm-aur`, `kavrion/mkxiso`, `kavrion/kernel-meta` | `main` y `dev` desde `main`; `sync-repos.sh` deja `dev` (`kernel-meta` privado). |
| `equislinux/*` | Remotos historicos de referencia; no se modifican desde este workspace. |

Los checkouts de componentes se dejan en `dev`. Cada cambio se hace en el repo
correspondiente, no desde la raíz del workspace. Los merges a `main` los realiza
el propietario.
