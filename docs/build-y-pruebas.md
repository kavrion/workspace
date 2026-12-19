# Build y pruebas

Todos los comandos se ejecutan desde la raíz del workspace. `xtask` y los
scripts calculan la raíz por su cuenta; `esp/`, `dist/` y `target/` son relativos
a ella.

## Preparación

```bash
./scripts/sync-repos.sh
source scripts/env.sh
```

`sync-repos.sh` clona o actualiza los repos de `scripts/repos.list` (componentes
en `repos/`, `libs/`, `vendor/`, herramientas `xpm`/`xpkg`/`xpm-aur`, `mkxiso`
y el contexto privado `.local/kernel-meta`), alinea `origin`, descarga todas
las ramas sin tocar etiquetas locales, deja la rama `dev` y avanza con
`merge --ff-only`. No cambia de rama si un repo tiene cambios locales y un
fallo de avance no detiene al resto. Si no hay credenciales para el repo
privado `kernel-meta`, lo omite con aviso.

Sin `repos/`, `libs/` y `vendor/` clonados, el workspace Cargo no resuelve sus miembros y
los comandos de esta página fallan.

## Comprobaciones de host

```bash
cargo check --workspace
cargo test --workspace
cargo clippy --workspace --all-targets -- -D warnings
```

Los tres tienen alias en `xtask`: `cargo xtask check`, `cargo xtask test` y
`cargo xtask clippy`.

La referencia de la última validación local (2026-12-17) está en verde:
`cargo test --workspace --offline -- --test-threads=1`, `cargo fmt --check`, clippy host + UEFI y
tests de `kernel-packaging`. El número exacto de tests del workspace lo imprime
`cargo test`. No uses `--all-features` en el workspace:
activa la feature `uefi` del crate `kernel` para el host. El stub se compila
aparte con su target.

## Builds específicos

Kernel bare-metal:

```bash
cargo build -p kernel --target x86_64-unknown-none --release
```

Comprobación sin `std` y lint del target del kernel:

```bash
cargo check -p kernel --target x86_64-unknown-none
cargo clippy -p kernel --target x86_64-unknown-none -- -D warnings
```

Stub UEFI:

```bash
cargo build -p kernel --target x86_64-unknown-uefi --features uefi --bin kernel-uefi
```

El binario queda en
`target/x86_64-unknown-uefi/<debug|release>/kernel-uefi.efi`.
`cargo xtask uefi [--release]` ejecuta el mismo build; `cargo xtask image` es el
que lo copia a la ESP. El target UEFI no tiene tests de host: se valida con el
build y con los smokes de arranque.

## Imagen, QEMU y captura

```bash
cargo xtask image
cargo xtask run
cargo xtask screenshot
```

| Comando | Qué hace |
|---|---|
| `image` | Compila el stub, copia `esp/EFI/BOOT/BOOTX64.EFI` e intenta construir el userland si falta `initramfs.cpio`; después lo copia a la ESP. |
| `run` | Ejecuta `image` y arranca QEMU/OVMF con la consola serie en `stdio`. |
| `screenshot` | Ejecuta `image`, arranca QEMU, captura la pantalla y verifica las bandas RGB/W. |

`run` y `screenshot` necesitan QEMU y OVMF instalados. Si falta el initramfs,
`image` avisa y la ESP queda sin `initramfs.cpio`; los smokes que lo necesitan
fallarán. `image`, `run` y `screenshot` aceptan `--release` para usar el perfil
release.

`cargo xtask uefi` no copia nada a `esp/`. Usa `cargo xtask image` para preparar
la ESP de trabajo.

## Distribución de fuentes

```bash
cargo xtask dist
cargo xtask dist --release --with-kbi
```

`dist` escribe `dist/kavrion-kernel-src-<pkgver>.tar.zst` (o `.tar.gz` si no hay
`zstd`), `SHA256SUMS` y `dist/README`. Incluye los metadatos Cargo, `vendor/`,
`libs/`, `scripts/env.sh`, el `README.md` raíz y todos los `repos/kernel*`;
excluye `target/`, `esp/`, logs y artefactos de build.

| Opción | Efecto |
|---|---|
| `--out DIR` | Cambia el directorio de salida (relativo a la raíz). |
| `--release` | Ejecuta antes `cargo xtask image --release`. |
| `--with-kbi` | Añade `kbi/kernel.efi` e `kbi/initramfs.cpio` desde la ESP. |

El tarball es una distribución de fuentes, no un release firmado. La firma del
release sigue pendiente.

## Smokes de integración

Con la ESP preparada:

```bash
bash repos/kernel-tests/qemu/boot-smoke.sh esp
bash repos/kernel-tests/qemu/matrix-smoke.sh
python3 repos/kernel-tests/qemu/kma-smoke.py esp
```

- `boot-smoke.sh` exige el arranque UEFI y la línea `kernel: boot ok`.
- `matrix-smoke.sh` orquesta arranque TCG/KVM, KBI, KMA con `KMA=1`, SMP,
  gráficos, almacenamiento, red, `xpm` y screenshot.
- `kma-smoke.py` valida el cargador KMA-M1 y rechaza el fixture manipulado.

Matriz focalizada de ejemplo:

```bash
SMP=1 KMA=1 NVME=1 XHCI=1 E1000E=1 IOMMU=1 TIMEOUT=90 \
  bash repos/kernel-tests/qemu/matrix-smoke.sh
```

La matriz omite con aviso algunos pasos si falta su fixture; otros, como
`fsmeta` o `9p`, fallan si el fixture no está. Los requisitos, las variables y
los marcadores de cada smoke están en
[`../repos/kernel-tests/qemu/README.md`](../repos/kernel-tests/qemu/README.md).
Los logs de arranque quedan en `target/kernel-tests/`.

### Laboratorio F6

El laboratorio F6 usa `cache/f6/arch-rootfs.img` y el bootstrap Arch de `cache/`:

```bash
F6_SYSTEMD=1 python3 repos/kernel-tests/qemu/f6-rootfs-smoke.py esp
```

Sin `F6_SYSTEMD`, el smoke monta la imagen y prueba `chroot` y un binario
dinámico. Con `F6_SYSTEMD=1` arranca systemd como PID 1 y exige
`Startup finished in`, el marcador de arranque completado que acompaña a
`multi-user.target`. La validación final del arranque instalado sobre QEMU/OVMF
usa la imagen `cache/live-test/install-target.qcow2` y deja el log en
`cache/live-test/final4-serial.log` (~28 s de pared hasta login; `Startup
finished in 250ms (kernel) + 24.897s (userspace) = 25.148s`). El estado actual
está en [`estado-y-roadmap.md`](estado-y-roadmap.md).

## Herramientas `xpm`, `xpkg` y `xpm-aur`

`repos/xpm`, `repos/xpkg` y `repos/xpm-aur` se clonan con `./scripts/sync-repos.sh`
y se compilan con el wrapper. No ejecutes cargo directamente dentro de esos
checkouts: heredan la sustitución de crates.io del workspace.

```bash
scripts/repo-cargo.sh xpm test -p xpm-core -p xpm --offline
scripts/repo-cargo.sh xpm build -p xpm --release --offline
scripts/repo-cargo.sh xpkg test --offline
scripts/repo-cargo.sh xpm-aur test --offline
```

El wrapper cambia a un directorio neutral, usa `--manifest-path` y mantiene el
cache normal de Cargo. Los checkouts no forman parte del workspace raíz y no se
prueban con `cargo test --workspace`.

## Empaquetado, instalador e ISO

El empaquetado real, el repositorio local `kavrion.db`, el instalador
`xinstall`, los scripts `x` portados de equislinux y el perfil ISO viven en
`repos/kernel-packaging`:

```bash
# Construir .xp con xpkg y el repositorio local cache/kavrion-repo/repo/
bash repos/kernel-packaging/tools/build-packages.sh

# Comprobaciones de empaquetado (sin root/red/QEMU)
bash repos/kernel-packaging/tests/run.sh

# Plan del instalador
X_DRY=1 X_INSTALL_JSON=/tmp/x-install.json \
  bash repos/kernel-packaging/installer/install.sh

# ISO con mkxiso (perfil incluido; ver mkxiso/README.md)
cd mkxiso && ./mkxiso -v -w ./work -o ./out profile
```

Detalle completo en
[`../repos/kernel-packaging/docs/instalador-y-iso.md`](../repos/kernel-packaging/docs/instalador-y-iso.md),
[`../repos/kernel-packaging/docs/build-e-instalacion.md`](../repos/kernel-packaging/docs/build-e-instalacion.md)
y [`../mkxiso/README.md`](../mkxiso/README.md).

## Validación local y matriz de release

No hay CI remota: todas las pruebas, builds y verificaciones se ejecutan en
local. Los workflows de `.github/workflows/` se conservan solo para disparo
manual (`workflow_dispatch`) y no son dependencia del proyecto.

La matriz de release en local es:

```bash
scripts/ci-release-matrix.sh
FULL=1 DIST=1 SECUREBOOT=1 TPM=1 scripts/ci-release-matrix.sh
```

Escribe un log por paso en `cache/logs/release-matrix-<timestamp>`, resume
PASS/FAIL/SKIP y devuelve código distinto de cero si algo falla. No ejecuta
`git` ni requiere `sudo`. El detalle de pasos, fixtures y variables está en
[`../repos/kernel-tests/ci/README.md`](../repos/kernel-tests/ci/README.md).

Validación local de referencia (2026-12-17):

- `cargo test --workspace --offline -- --test-threads=1`, `cargo fmt --check`, clippy host + UEFI y
  tests de `kernel-packaging`: OK.
- QEMU/OVMF final sobre la imagen instalada: ~28 s de pared hasta login (`250ms` kernel + `24.897s` userspace),
  validación post-instalación superada (`polkit.service` falla en el perfil
  `core` mínimo, limitación conocida), sin crash de GLib; único `kernel: enosys
  467` benigno.
- Imagen `cache/live-test/target.qcow2` y log
  `cache/live-test/final3-serial.log`.

## Verificación mínima

| Comprobación | Comando | Señal |
|---|---|---|
| Toolchain | `rustc --version` | `rustc 1.100.0`. |
| Host | `cargo test --workspace --offline -- --test-threads=1` | Código 0; tests de host en verde. |
| Formato y lint | `cargo fmt --check` y clippy host + UEFI con `-D warnings` | Sin avisos. |
| Stub UEFI | `cargo xtask uefi --release --offline` | `target/x86_64-unknown-uefi/release/kernel-uefi.efi` existe. |
| Imagen de laboratorio | `cargo xtask image --release --offline` | `esp/EFI/BOOT/BOOTX64.EFI` existe. |
| Arranque | `bash repos/kernel-tests/qemu/boot-smoke.sh esp` | `kernel: boot ok`. |
| Empaquetado | `bash repos/kernel-packaging/tests/run.sh` | `kernel-packaging: ok`. |
| Paquetes xpkg | `bash repos/kernel-packaging/tools/build-packages.sh` | `repo/kavrion.db` con 11 `.xp` (6 base + 5 extras Hyprland). |
| Pantalla | `cargo xtask screenshot` | `screenshot: OK`. |
| Release de fuentes | `cargo xtask dist --release` | Tarball y `SHA256SUMS` en `dist/`. |
| Matriz de release | `scripts/ci-release-matrix.sh` | Resumen PASS/FAIL/SKIP sin FAIL. |

## ISO online de X Linux (kernel Kavrion)

- Construir: `scripts/build-iso-online.sh` (salida por defecto en
  `out/kavrion-online/`). Compila `xpm`, `xpkg`, `xpm-aur` y el kernel UEFI,
  genera el initramfs oficial y llama a `mkxiso` con el perfil online.
- El ISO no contiene `.xp` ni repo Kavrion local; el instalador descarga
  paquetes Arch/AUR online con `xpm`/`xpm-aur` y copia kernel, scripts y
  herramientas desde el medio live al target.
- Prueba E2E local: autoinstalación con `cidata`/`x-install.json` en QEMU UEFI
  (`--allow-rootless` para construir el ISO como usuario normal).
