# Estado y roadmap

Última revisión: 2026-12-13. Este documento resume el estado del kernel y del
workspace. El detalle por subsistema vive en la documentación técnica de cada
repo, indexada en [`tecnica.md`](tecnica.md).

## Resumen

| Área | Estado |
|---|---|
| Fases F0-F5 | Cerradas en VM; F4.4 (Mesa/EGL) queda diferida. La validación en hardware real sigue pendiente. |
| F6 | El laboratorio arranca Arch con systemd 262 y alcanza `multi-user.target`. |
| Tests de host | Referencia de la última validación: 1833 en verde. |
| virtio-blk | EIO intermitente resuelto con lectura atómica de `used.idx`. |
| CI | Workflows en `.github/workflows/` (`ci.yml` hospedada TCG y `ci-kvm.yml` self-hosted KVM) y matriz local `scripts/ci-release-matrix.sh`. Los fixtures de laboratorio (`cache/`) se aprovisionan fuera de git. |

## F6

F6 valida un rootfs Arch real sobre el kernel. El smoke `f6-rootfs-smoke.py`
monta la imagen ext4 y prueba `chroot` y binarios dinámicos; con `F6_SYSTEMD=1`
arranca systemd como PID 1 y llega a `multi-user.target`.

También quedó resuelto el EIO intermitente de virtio-blk: la lectura del índice
`used.idx` se hace de forma atómica, sin ventanas de carrera con el dispositivo.

## Pendientes

### Cerrar F6

- Capabilities, namespaces y seccomp para servicios con sandbox.
- Login por serie, udev y logind.
- Controladores cgroup2 de memoria y pids.

### Kernel y hardware

- KMA-M3.
- Validación en hardware real.

### Entrega

- Release firmado.
- Aprovisionar los fixtures de laboratorio en el runner KVM y validar la matriz
  completa release en CI.

La CI del workspace ya está definida en `.github/workflows/ci.yml` y
`.github/workflows/ci-kvm.yml`; los jobs hospedados corren TCG y el runner KVM
necesita `/dev/kvm` y los fixtures persistentes de `cache/`. El tarball de
`cargo xtask dist` es una distribución de fuentes y no está firmado.

## Ramas

| Repo | Estado de ramas |
|---|---|
| 13 repos de componentes | `main` y `dev`, con `main == dev`. `sync-repos.sh` deja `dev`. |
| `kavrion/libs` | `main` y `dev`. `sync-repos.sh` deja `dev`. |
| `xpm`, `xpkg` (opcionales) | Rama `feature/kavrion-kernel` cuando se habilitan. |

Los checkouts de componentes se dejan en `dev`. Cada cambio se hace en el repo
correspondiente, no desde la raíz del workspace.
