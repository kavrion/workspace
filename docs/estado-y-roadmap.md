# Estado y roadmap

Última revisión: 2026-12-20. Este documento resume el estado del kernel y del
workspace. El detalle por subsistema vive en la documentación técnica de cada
repo, indexada en [`tecnica.md`](tecnica.md).

## Resumen

| Área | Estado |
|---|---|
| Fases F0-F4.4 | Cerradas en VM; Mesa llvmpipe y sesión Wayland genérica verdes sin shim. |
| F5 / F6 | Cerradas en VM: NVMe, xHCI, e1000e, IOMMU, TPM2, KMA-M3, sandbox real, systemd 262 hasta `multi-user.target`, login serie y login interactivo. |
| Red e interfaces | TCP fiable (retransmisión SYN/datos, RTO/RTT, reensamblado OOO, ventana del peer, congestión, TIME_WAIT, keepalive, errores ICMP), DHCP con renovación/rebinding, mutaciones reales de `NETLINK_ROUTE` (FIB/ARP/link/addr), socket options (`SO_PRIORITY`, `SO_BINDTODEVICE`, timeouts, `MSG_PEEK`), salida WAN verificada en QEMU (`curl` HTTPS a Internet) además de `lo`/`eth0` en sysfs/uevent, `ip a`/`ip route`, NetworkManager, HTTP/TCP contra `10.0.2.2`. |
| Arranque instalado | Initramfs oficial, KBI y `systemd-boot` (`timeout 0`) validados en QEMU/OVMF; imagen full instalada arranca en ~3,7 s (`~150ms` kernel + `~3,6s` userspace) y login ~5,8 s; Hyprland/Quickshell/XWayland, `systemd --user`, ping y `/dev/kmsg` operativos; `/proc/<pid>/status` publica `SigPnd`/`ShdPnd`/`SigBlk`/`SigIgn`/`SigCgt` reales, desbloqueando journald/udevd/logind/dbus-broker/NetworkManager; identidad X + Kavrion (`os-release` con `NAME/PRETTY_NAME="X"`, `ID=x`, `ID_LIKE=arch`, hostname `x`, `/etc/issue` `X (Kavrion)`; `/proc/version` Kavrion con sysname `Linux` por ABI). |
| Empaquetado | `kavrion-kernel` y `kavrion-kernel-policy` con `makepkg`/`xpkg`; `tools/build-packages.sh` genera 11 `.xp` y repo local `kavrion.db` firmado con GPG (`sig_level=required`, keyring y scriptlets acotados). Herramientas en repos `kavrion/xpm`, `kavrion/xpkg`, `kavrion/xpm-aur`; `xpm-aur` gestiona AUR sobre `xpm` con procedencia y resolución de dependencias. |
| Instalador | `xinstall` adaptado a Kavrion: GPT (ESP FAT32 + raíz ext4), xpm, `x setup`, `systemd-boot` + KBI, usuario, NetworkManager habilitado por defecto, perfiles de escritorio Hyprland/KDE/Sway/Niri/GNOME con listas oficiales y `.aur` (instaladas con `xpm-aur`), autoinstalación por `cidata`, cancelación/EOF segura y log interactivo en `/tmp/kavrion-install.log`, validación post-instalación (`installer/validate.sh`); SDDM Wayland/XKB/wallpaper y staging/rollback de KBI. |
| ISO | **ISO online de X (kernel Kavrion)** construida con `scripts/build-iso-online.sh` en `out/kavrion-online/kavrion-2026.12.20-x86_64.iso` (1.245.003.776 bytes, SHA-256 `82243b58d2250a49b7fc25ee6b1905a849e3af086358465d6a7964bdd640b8a0`, doble build bit a bit idéntico): sin `.xp` ni repo local, con kernel, scripts y `xpm`/`xpkg`/`xpm-aur` directos; instalación online Arch + AUR vía `xpm`/`xpm-aur`; marca visible X + Kavrion en live e instalado (`NAME/PRETTY_NAME="X"`, `ID=x`, `ID_LIKE=arch`, `/etc/issue` `X (Kavrion)`, kernel `Kavrion version 0.1.0-kavrion`, sysname `Linux` solo por ABI), `quiet` en el kernel live de compatibilidad, configurador con paridad de opciones de equislinux, autoinstalación por `cidata`, shell live con `xpm`/`xpm-aur`, limpieza de procesos/sockets del target y desmontaje limpio sin fallback lazy. Validado en QEMU/OVMF sobre el ISO 2026.12.20 final: autoinstalación `core` (`X_AUR_TOOLS=0`) hasta `KAVRION_INSTALL_DONE` sin `target is busy`, y arranque del disco instalado (UEFI/OVMF) con `kavrion-init: root mounted`, systemd `running`, login `x`/`kavrion`, `/proc/version` Kavrion y sin cadenas Linux/Arch en el log de arranque; E2E interactivo full/Hyprland (14 GiB/4 vCPU, AUR vía `xpm-aur`) completado en 1257 s con `KAVRION_INSTALL_DONE`, validación completa y sin `target is busy`; el qcow2 instalado arranca por UEFI/Kavrion hasta Graphical Interface con SDDM, login `x`/`kavrion`, `/proc/version` Kavrion y `os-release` X (`systemd` queda `degraded` solo por `power-profiles-daemon` en VM). Generador `mkxiso` en repo `kavrion/mkxiso` con modos `iso`/`netboot`/`bootstrap`, perfiles archiso-compatibles, `--dry-run`, `--resume`, rootless, erofs/ext4+squashfs, Secure Boot/firmas, dm-verity, SBOM y reproducibilidad (785 tests rootless); `mkarchiso` queda como legado. |
| Filesystems y datos | ext4 persiste uid/gid/mode/times/nlink, xattrs/ACL/`security.capability`, `mknod`, `fsync`/`sync` reales y `statfs`; driver vfat lectura/escritura (ESP); `devfs` con nodos de bloque escribibles; virtio-blk con flush; `kernel-drivers` aporta ECAM/PCIe, AHCI, xHCI/HID, firmware, r8169, HDA y energía con tests de host; AHCI y PS/2 están cableados en el arranque y el resto queda documentado para integración. |
| Seguridad y límites | Autorización UID/CAP en señales, reboot, chroot, setpriority y capget remoto; `noexec`/`nodev`/`nosymfollow`, `openat2` con `RESOLVE_*`, `O_NOFOLLOW`, seccomp letal, CSPRNG ChaCha20 con RDRAND/RDSEED; `EFER.NXE`, `CR0.WP`, SMEP/SMAP; COW fork, 2048 procesos, 4096 fds, rutas 4 KiB, argv/envp grandes y tmpfs sin techo de 64 MiB. |
| Tests de host | Workspace en verde: 2797 tests (1 ignorado), `cargo fmt --check`, clippy host + UEFI limpios; `kernel-packaging/tests/run.sh` (OK, 252 checks `ok -`), `mkxiso/tests/test.sh` (785 ok), `xpm` 585, `xpkg` 335, `xpm-aur` 83. Smokes QEMU/KVM verdes: boot, DHCP/net/TCP cliente y servidor, TLS, DRM/GPU/input/fbcon/compositor, ext4/NVMe/virtio/particiones/9p/persist/overlay, sandbox, señales/PTY/job control, bash/ash/fsmeta y xHCI. |
| CI | Sin CI remoto: pruebas, builds y verificaciones solo en local. Los workflows del workspace quedan solo `workflow_dispatch` y no son dependencia; la matriz local `scripts/ci-release-matrix.sh` pasó en la validación local del 2026-12-20 (16 PASS / 0 FAIL / 7 SKIP: `f6-*`/`mesa`/`wayland` sin rootfs cacheado, `dist`/`secureboot`/`tpm` opt-in). |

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
  `/proc/sys/kernel/osrelease` es `0.1.0-kavrion`. El live usa el kernel Arch
  de compatibilidad `linux` + `mkinitcpio-archiso`, oculto con `quiet`.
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
- Almacenamiento avanzado: LUKS/dm-crypt, btrfs, exFAT/NTFS, FUSE, loop devices
  y arranque desde squashfs/ISO9660 no están implementados en el kernel;
  `xinstall` instala raíz ext4 sin cifrar.
- Sin `ptrace` completo/SMP real/namespaces de usuario completos; KMA sigue en
  modo demostración; GPU acelerada nativa (Intel/AMD/NVIDIA) no es objetivo
  (GOP/simple-framebuffer + llvmpipe).
- Aviso/taint `old-kernel` de systemd por el número de versión `0.1.0`
  (menor que el umbral 5.14); benigno, la identidad ya es Kavrion.
- La ISO final `out/kavrion-online/kavrion-2026.12.20-x86_64.iso` (SHA-256
  `82243b58d2250a49b7fc25ee6b1905a849e3af086358465d6a7964bdd640b8a0`,
  `SOURCE_DATE_EPOCH=1797724800`) está construida, es reproducible bit a bit y
  está validada en QEMU/OVMF (autoinstalación `core`, E2E interactivo
  full/Hyprland y arranque del sistema instalado). Quedan pendientes el release
  firmado de producción con claves/credenciales del propietario y la validación
  en hardware físico.
- Próximo hito: live Kavrion completo con soporte de kernel para
  ISO9660/SquashFS/loop, initramfs live y KBI UEFI; `mkxiso --kavrion-live` es
  un adaptador experimental UEFI-only mientras el live usa el kernel Arch de
  compatibilidad `linux` + `mkinitcpio-archiso` oculto con `quiet`.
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
