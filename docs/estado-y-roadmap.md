# Estado y roadmap

Última revisión: 2026-12-17. Este documento resume el estado del kernel y del
workspace. El detalle por subsistema vive en la documentación técnica de cada
repo, indexada en [`tecnica.md`](tecnica.md).

## Resumen

| Área | Estado |
|---|---|
| Fases F0-F4.4 | Cerradas en VM; Mesa llvmpipe y sesión Wayland genérica verdes sin shim. |
| F5 / F6 | Cerradas en VM: NVMe, xHCI, e1000e, IOMMU, TPM2, KMA-M3, sandbox real, systemd 262 hasta `multi-user.target`, login serie y login interactivo. |
| Red e interfaces | Netlink `ROUTE` completo (dumps, ACK/DONE, mutaciones, grupos y opciones) y `NETLINK_GENERIC`; `lo` y `eth0` publicados en sysfs/uevent con `IFINDEX`; NetworkManager arranca y gestiona `lo`/`eth0` como `connected` (`externally`); DHCP del kernel `10.0.2.15/24`, gw `10.0.2.2` y DNS `10.0.2.3`; `ip a`/`ip route`, HTTP y TCP contra `10.0.2.2` validados. |
| Arranque instalado | Initramfs oficial (copia `/etc/resolv.conf` a la raíz), KBI y `systemd-boot` con `root=UUID=...` validados en QEMU/OVMF hasta `Multi-User System` (~41 s); 0 unidades fallidas, sin crash GLib; único `kernel: enosys 467` benigno. |
| Empaquetado | `kavrion-kernel` y `kavrion-kernel-policy` con `makepkg`/`xpkg`; `tools/build-packages.sh` genera `.xp` y repo local `kavrion.db` con `kavrion-scripts`, `xpm` y `xpkg`. |
| Instalador | `xinstall` adaptado a Kavrion: GPT (ESP FAT32 + raíz ext4), xpm, `x setup`, `systemd-boot` + KBI, usuario, NetworkManager, perfiles y autoinstalación por `cidata`; branding Kavrion en `os-release`/`issue`/systemd y login `x`/`kavrion` con zsh. |
| ISO | Perfil `mkarchiso` y `build-iso.sh` listos; falta construir la ISO real y validar la instalación limpia desde el medio. |
| Tests de host | Workspace en verde en la última validación local (`cargo test --workspace --offline`); `kernel-packaging/tests/run.sh` en verde; `cargo fmt --check` y clippy host + UEFI limpios. |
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
`cache/live-test/target.qcow2` y `cache/live-test/final3-serial.log` (~41 s hasta
`Multi-User System`, 0 unidades fallidas).

## Pendientes

### Obligatorios del propietario

1. **Identidad del kernel:** `hostnamectl`/`uname` muestran Linux 0.1.0; debe
   identificarse como Kavrion sin romper la compatibilidad Linux (systemd,
   glibc, NetworkManager, iproute2).
2. **Tiempo de arranque del kernel:** medir por fases y reducirlo; hoy son
   ~41 s totales con userspace dominante y ~0.2-0.25 s de kernel.
3. **Instalación completa vía `xinstall`:** garantizar todo lo que contempla
   (paquetes, servicios, bootloader, usuario, NetworkManager, perfiles y
   autoinstalación) sin fallos silenciosos y con validación post-instalación.

### Limitaciones conocidas

- `ping` falla porque faltan sockets ICMP `SOCK_DGRAM`/`SOCK_RAW`.
- El DNS externo (`example.com`) no es verificable porque el host no resuelve.
- LUKS y btrfs están fuera del MVP (raíz ext4).
- Taint `old-kernel` por `uname` 0.1.0.
- polkit y las ACL de journal tienen limitaciones conocidas.
- Construir y validar la ISO real con `mkarchiso` sigue pendiente.
- Cablear `source=()` reproducible en `kernel-packaging/PKGBUILD` desde el
  tarball de `xtask dist` sigue pendiente; el release de fuentes no está firmado.
- La integración de `xpm`/`xpkg` en `feature/kavrion-kernel` la revisa el
  propietario; los merges a `main` los decide él.

### Kernel y hardware

- Validación en hardware físico UEFI con Secure Boot y TPM 2.0 reales.
- Capa opcional equisdots como paquetes/perfil/sesión, sin acoplarla al kernel
  ni a la imagen base.

## Ramas

| Repo | Estado de ramas |
|---|---|
| 13 repos de componentes | `main` y `dev`; `sync-repos.sh` deja `dev`. |
| `kavrion/libs` | `main` y `dev`. `sync-repos.sh` deja `dev`. |
| `kavrion/workspace` | Solo `main`. |
| `xpm`, `xpkg` (opcionales) | Rama `feature/kavrion-kernel` cuando se habilitan. |

Los checkouts de componentes se dejan en `dev`. Cada cambio se hace en el repo
correspondiente, no desde la raíz del workspace. Los merges a `main` los realiza
el propietario.
