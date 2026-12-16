# Estado y roadmap

Última revisión: 2026-12-16. Este documento resume el estado del kernel y del
workspace. El detalle por subsistema vive en la documentación técnica de cada
repo, indexada en [`tecnica.md`](tecnica.md).

## Resumen

| Área | Estado |
|---|---|
| Fases F0-F4.4 | Cerradas en VM; Mesa llvmpipe y sesión Wayland genérica verdes sin shim. |
| F5 / F6 | Cerradas en VM: NVMe, xHCI, e1000e, IOMMU, TPM2, KMA-M3, sandbox real, systemd 262 hasta `multi-user.target` y login serie. Hardware físico pendiente. |
| Arranque instalado | Initramfs oficial (`kernel-packaging/initramfs`), KBI y `systemd-boot` con `root=UUID=...` validados en QEMU/OVMF hasta `Multi-User System`. |
| Empaquetado | `kavrion-kernel` y `kavrion-kernel-policy` con `makepkg`/`xpkg`; `tools/build-packages.sh` genera `.xp` y repo local `kavrion.db` con `kavrion-scripts`, `xpm` y `xpkg`. |
| Instalador | `xinstall` adaptado a Kavrion: GPT (ESP FAT32 + raíz ext4), xpm, `x setup`, `systemd-boot` + KBI; autoinstalación por `cidata`. |
| ISO | Perfil `mkarchiso` y `build-iso.sh` listos; falta construir la ISO y validar la instalación limpia completa en una VM. |
| Tests de host | Workspace en verde (referencia: 921 tests en el crate `kernel`); `kernel-packaging/tests/run.sh` en verde. |
| CI | Workflows en `.github/workflows/` (`ci.yml` hospedada TCG y `ci-kvm.yml` self-hosted KVM) y matriz local `scripts/ci-release-matrix.sh`. |

## F6 y arranque

F6 arranca un rootfs Arch real con systemd 262 como PID 1 y alcanza
`multi-user.target`; el login serie con autologin root funciona. El initramfs
oficial monta la raíz ext4 (por `root=UUID=...`, `root=/dev/...` o escaneo de
dispositivos), monta los pseudo-filesystems y executa systemd. El stub UEFI
propaga `LoadOptions` a `/proc/cmdline`.

## Pendientes

### Entrega

- Construir la ISO con `mkarchiso` en un host con root y validar
  `xinstall`/autoinstalación en una VM limpia (arranque, login, red, KBI,
  `systemd-boot`) y medir tamaño.
- Cablear `source=()` reproducible en `kernel-packaging/PKGBUILD` desde el
  tarball de `xtask dist` y probar en chroot limpio.
- Integrar `xpm`/`xpkg` en `feature/kavrion-kernel` (commit/push autorizados)
  y publicar el repositorio `[x]` firmado con SBOM.
- Ejecutar CI remoto y validar el runner KVM self-hosted con fixtures `cache/`.

### Kernel y hardware

- Validación en hardware físico UEFI con Secure Boot y TPM 2.0 reales.
- Deuda opcional no bloqueante: UTS namespaces/ENOSYS benignos observados en
  la VM, versión reportada frente a la baseline de systemd.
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
correspondiente, no desde la raíz del workspace.
