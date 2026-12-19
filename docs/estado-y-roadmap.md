# Estado y roadmap

Última revisión: 2026-12-19. Este documento resume el estado del kernel y del
workspace. El detalle por subsistema vive en la documentación técnica de cada
repo, indexada en [`tecnica.md`](tecnica.md) y el contexto de produccion en
`kavrion/kernel-meta` (`HANDOFF.md`).

## Resumen

| Área | Estado |
|---|---|
| Fases F0-F4.4 | Cerradas en VM; Mesa llvmpipe y sesión Wayland genérica verdes sin shim. |
| F5 / F6 | Cerradas en VM: NVMe, xHCI, e1000e, IOMMU, TPM2, KMA-M3, sandbox real, systemd 262 hasta `multi-user.target`, login serie y login interactivo. |
| Red e interfaces | Netlink `ROUTE` completo (dumps, ACK/DONE, mutaciones, grupos y opciones) y `NETLINK_GENERIC`; `lo` y `eth0` publicados en sysfs/uevent con `IFINDEX`; NetworkManager arranca y gestiona `lo`/`eth0` como `connected` (`externally`); DHCP del kernel `10.0.2.15/24`, gw `10.0.2.2` y DNS `10.0.2.3`; `ip a`/`ip route`, HTTP y TCP contra `10.0.2.2` validados. |
| Arranque instalado | Initramfs oficial, KBI y `systemd-boot` (`timeout 0`) validados en QEMU/OVMF; imagen full instalada arranca en ~3,7 s (`~150ms` kernel + `~3,6s` userspace) y login ~5,8 s; Hyprland/Quickshell/XWayland, `systemd --user`, ping y `/dev/kmsg` operativos; identidad Kavrion con sysname `Linux`. |
| Empaquetado | `kavrion-kernel` y `kavrion-kernel-policy` con `makepkg`/`xpkg`; `tools/build-packages.sh` genera 11 `.xp` y repo local `kavrion.db` (kernel, policy, scripts, `xpm`, `xpkg`, `xpm-aur` y 5 extras Hyprland). Herramientas en repos `kavrion/xpm`, `kavrion/xpkg`, `kavrion/xpm-aur`. |
| Instalador | `xinstall` adaptado a Kavrion: GPT (ESP FAT32 + raíz ext4), xpm, `x setup`, `systemd-boot` + KBI, usuario, NetworkManager habilitado por defecto (opt-out JSON/entorno), perfiles, autoinstalación por `cidata` y validación post-instalación (`installer/validate.sh`, aborta antes de `KAVRION_INSTALL_DONE`); branding Kavrion en `os-release`/`issue`/systemd y login `x`/`kavrion` con zsh. |
| ISO | Generador `mkxiso` en repo `kavrion/mkxiso` (prototipo con 87 tests rootless); `mkarchiso` queda como legado; falta construir/validar ISO real y superar a archiso. |
| Tests de host | Workspace en verde (última validación local: kernel 1047, kernel-fs 370, kernel-net 203, ext4-ro 112; `kernel-packaging/tests/run.sh` y `mkxiso/tests/test.sh` OK); `cargo fmt --check` y clippy host + UEFI limpios. |
| CI | Sin CI remoto: pruebas, builds y verificaciones solo en local. Los workflows del workspace quedan solo `workflow_dispatch` y no son dependencia; la matriz local es `scripts/ci-release-matrix.sh`. |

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

## Identidad y tiempo de arranque (2026-12-17)

- Identidad: `kernel-abi/src/identity.rs` centraliza `SYSNAME="Linux"`,
  `RELEASE="0.1.0-kavrion"`, `VERSION="#1 Kavrion 0.1.0"` y `VERSION_LINE`.
  `uname -a` muestra `Linux kavrion 0.1.0-kavrion #1 Kavrion 0.1.0 x86_64
  GNU/Linux`; `hostnamectl` muestra `Operating System: Kavrion` y `Kernel:
  Linux 0.1.0-kavrion`; `/proc/sys/kernel/osrelease` es `0.1.0-kavrion`. El
  sysname sigue siendo `Linux` para glibc/systemd/NetworkManager/iproute2.
  systemd mantiene el aviso/taint `old-kernel` porque el número `0.1.0` es menor
  que 5.14; es benigno y no rompe la compatibilidad.
- Arranque: `kernel-fs/src/ext4_fs/dir_cache.rs` añade una caché de entradas de
  directorio por montaje (LRU de 16384 entradas, invalidada en mutaciones) y
  `inode_cache` usa referencias débiles; `ext4-ro` expone `readdir_inode(ino)`.
  En VM, `stat` de `/usr/bin/ls` pasó de 1.004 ms a 0.068 ms y
  `scandir+stat` de `/usr/bin` de 1365.6 ms a 186.7 ms. Fases medidas: firmware
  load 0.506 s, kernel-uefi start 0.633 s, kernel boot ok 0.640 s, entering
  userland 0.816 s, systemd start 1.163 s, local-fs 11.793 s, sysinit 22.375 s,
  basic 22.881 s, multi-user 25.879 s, login prompt 26.288 s.

## Pendientes

### Obligatorios del propietario

1. **Identidad del kernel:** cerrado (2026-12-17) con
   `kernel-abi/src/identity.rs`; `uname`/`hostnamectl` identifican Kavrion y el
   sysname sigue siendo `Linux`.
2. **Tiempo de arranque del kernel:** cerrado (2026-12-17); medido por fases y
   reducido de ~41 s a ~28 s de pared (~25 s de userspace, ~0.25 s de kernel)
   con la caché de directorios ext4.
3. **Instalación completa vía `xinstall`:** cerrado (2026-12-17) con
   `installer/validate.sh`, fallos fatales, NetworkManager por defecto,
   autoinstalación estricta y E2E `core` + `cidata` validados.

### Limitaciones conocidas

- La salida a Internet de la VM con `-nic user` sigue sin resolver (solo llega a
  `10.0.2.2`); DNS/TCP externos fallan y bloquean `xpm sync`/AUR online.
- LUKS y btrfs están fuera del MVP (raíz ext4).
- Aviso/taint `old-kernel` de systemd por el número de versión `0.1.0`
  (menor que el umbral 5.14); benigno, la identidad ya es Kavrion.
- polkit, portales, SDDM, audio de hardware, ACL de journal y drivers de
  hardware real tienen limitaciones conocidas (ver plan de produccion en
  `kavrion/kernel-meta/HANDOFF.md`).
- Construir y validar la ISO real con `mkxiso` (repo `kavrion/mkxiso`) sigue
  pendiente; `mkarchiso` queda como legado.
- Cablear `source=()` reproducible en `kernel-packaging/PKGBUILD` desde el
  tarball de `xtask dist` sigue pendiente; el release de fuentes no está firmado.
- `xpm`, `xpkg` y `xpm-aur` viven en repos `kavrion` con `main` y `dev`; los
  merges a `main` los decide el propietario.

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
