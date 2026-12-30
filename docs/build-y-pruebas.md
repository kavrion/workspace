# Build y pruebas

Todos los comandos se ejecutan desde la raíz del workspace. `xtask` y los
scripts calculan la raíz por su cuenta; `esp/`, `dist/` y `target/` son relativos
a ella.

## Preparación

```bash
./scripts/sync-repos.sh
source scripts/env.sh
```

`sync-repos.sh` clona o actualiza los repos de `scripts/repos.list` (los 16
componentes en `repos/` con rutas sin prefijo `kernel-`, incluidos `repos/abi`,
`repos/abi-linux`, `repos/abi-native` y `repos/services`, además de `libs/`,
`vendor/`, herramientas `xpm`/`xpkg`/`xpm-aur`, `mkxiso` y el contexto privado
`.local/kernel-meta` de `kavrion/meta`), alinea `origin`, descarga todas
las ramas sin tocar etiquetas locales, deja la rama `dev` y avanza con
`merge --ff-only`. No cambia de rama si un repo tiene cambios locales y un fallo
de avance no detiene al resto. Si no hay credenciales para el repo privado
`kavrion/meta`, lo omite con aviso.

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

La referencia vigente es la validación local del 2026-12-30 (cierre A–E,
  extracción Linux completada, seguridad estructural, IOMMU/ASLR y validación
  real). El corte está commiteado, pusheado a `dev` y mergeado a `main` mediante
  PR en todos los repositorios; los cortes anteriores se conservan como
  referencia histórica. `cargo test --workspace --offline --no-fail-fast --
  --test-threads=1` dio 3251 passed, 0 failed y 7 ignored (reparto:
`kavrion-abi` 37, `abi-native` 3, `abi-linux` 880 = 60 contrato + 820
adaptador, `kernel-boot` 3, `kernel-core` 252 lib + 29 de arquitectura,
`kernel-services` 773, `kernel-fs` 289, `kernel-net` 169 = 82 unit + 87
integración, `kernel-gfx` 91 = 65 unit + 26 integración, `kernel-drivers` 406,
`kernel-libs` 62, `kernel-user` 22, `kernel-tools` 6, `kernel` 5 default y 5
con `abi-linux`, `libs/ext4-ro` 120, `libs/free-list-alloc` 15, `kma` 88 + 1
doctest; aparte, `abi-linux` da 60 con `--no-default-features` y `kernel` da 5
con `--features abi-linux`). Pasaron `cargo fmt --check`, clippy host
(`--workspace --all-targets --offline -- -D warnings`), clippy bare-metal de
`kernel` (`x86_64-unknown-none`, default y con `--features abi-linux`), clippy
UEFI con `--features uefi,abi-linux --bin kernel-uefi`, los builds release
native-only y UEFI (`--features uefi,abi-linux`), `cargo tree -p kernel`
(default sin `abi-linux`; con la feature lo incluye) y
`repos/packaging/tests/run.sh` (`kernel-packaging: ok`). `repos/tests/userland/build.sh`
está gateado: por defecto sale rc=2 con instrucciones; el build explícito
`KAVRION_ABI=linux bash repos/tests/userland/build.sh` (o
`KAVRION_BUILD_LINUX_FIXTURES=1`) genera `build/compositor.elf` y
`build/initramfs.cpio`; los fuentes Linux viven en `repos/tests/userland/linux/`
y los scripts de la raíz de `userland/` son enlaces simbólicos a `linux/`.
`mkxiso/tests/test.sh` no se re-ejecutó tras la última oleada; su última
ejecución histórica dio 785 passed, 1 failed (caso 629 preexistente) y 0
skipped. En el corte 2026-12-30 sí se ejecutaron `scripts/build-iso-online.sh`
(ISO `final5` y doble build reproducible `final6`), `boot-smoke` con
`MEMORY=8G`, `compositor-smoke`, `iommu-ir-smoke`, `iommu-smoke` y libvirt
`live`/`auto`/`installed` con `repos/tests/qemu/libvirt-live-smoke.py`; la
ISO vigente es `out/kavrion-online-final5/kavrion-2026.12.20-x86_64.iso`
(821.641.216 bytes, SHA-256
`d25cac3d31d7b29eb6ba766e00b23d1861d13e0cab42234bc4e821c9ecd56fd5`,
reproducible con `final6`, SBOM SPDX-2.3 con 203 packages). La validación
histórica del 2026-12-25 (2833 tests, 1 ignorado, `kernel-packaging` 252 checks,
`mkxiso` 786/786, `xpm` 564, `xpkg` 335, `xpm-aur` 83 y libvirt real con
`repos/tests/qemu/libvirt-live-smoke.py`) y la del 2026-12-20 con kernel Arch
de compatibilidad quedan registradas más abajo. El número exacto de tests del
workspace lo imprime `cargo test`. No uses `--all-features` en el workspace:
activa la feature `uefi` del crate `kernel` para el host. El stub se compila
aparte con su target.

## Builds específicos

Kernel bare-metal (por defecto native-only: `abi-native` + `kernel-services`,
sin `abi-linux`):

```bash
cargo build -p kernel --target x86_64-unknown-none --release
cargo tree -p kernel   # no muestra abi-linux con la feature por defecto
```

Perfil Arch-compat (personalidad Linux explícita):

```bash
cargo build -p kernel --target x86_64-unknown-none --release --features abi-linux
cargo tree -p kernel --features abi-linux   # incluye abi-linux
```

Comprobación sin `std` y lint del target del kernel:

```bash
cargo check -p kernel --target x86_64-unknown-none
cargo clippy -p kernel --target x86_64-unknown-none -- -D warnings
cargo clippy -p kernel --target x86_64-unknown-none --features abi-linux -- -D warnings
```

Stub UEFI native-only y perfil compat:

```bash
# Stub sin personalidad Linux
cargo build -p kernel --target x86_64-unknown-uefi --features uefi --bin kernel-uefi
# Perfil Arch-compat (el que usa el empaquetado y la ISO)
cargo build -p kernel --target x86_64-unknown-uefi --features uefi,abi-linux --bin kernel-uefi
```

El binario queda en
`target/x86_64-unknown-uefi/<debug|release>/kernel-uefi.efi`.
`cargo xtask uefi [--release]` compila el stub con `--features uefi,abi-linux`
(perfil Arch-compat; `kernel-services` + `abi-linux` + `kernel`);
`scripts/build-iso-online.sh` y `repos/packaging/PKGBUILD` lo invocan así;
`cargo xtask image` es el que copia el PE a la ESP. El target UEFI no tiene
tests de host: se valida con el build y con los smokes de arranque. El build
del stub solo con `--features uefi` enlaza la ruta native-only (`native.rs`).

## Imagen, QEMU y captura

Los fixtures Linux deben construirse explícitamente antes de preparar la ESP:
`build.sh` está gateado y sin `KAVRION_ABI=linux` o
`KAVRION_BUILD_LINUX_FIXTURES=1` sale con rc=2 sin compilar ni empaquetar.

```bash
KAVRION_ABI=linux bash repos/tests/userland/build.sh
cargo xtask image
cargo xtask run
cargo xtask screenshot
```

| Comando | Qué hace |
|---|---|
| `image` | Compila el stub, copia `esp/EFI/BOOT/BOOTX64.EFI` e intenta ejecutar `userland/build.sh` si falta `initramfs.cpio` (por defecto el script gateado sale rc=2, así que hay que ejecutarlo antes con `KAVRION_ABI=linux` o `KAVRION_BUILD_LINUX_FIXTURES=1`); después copia `initramfs.cpio` a la ESP. |
| `run` | Ejecuta `image` y arranca QEMU/OVMF con la consola serie en `stdio`. |
| `screenshot` | Ejecuta `image`, arranca QEMU, captura la pantalla y verifica la consola monocroma con texto. |

`run` y `screenshot` necesitan QEMU y OVMF instalados. Si falta el initramfs,
`image` avisa y la ESP queda sin `initramfs.cpio`; los smokes que lo necesitan
fallarán. La forma recomendada de generarlo es
`KAVRION_ABI=linux bash repos/tests/userland/build.sh` (o
`KAVRION_BUILD_LINUX_FIXTURES=1 bash repos/tests/userland/build.sh`).
`image`, `run` y `screenshot` aceptan `--release` para usar el perfil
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
`libs/`, `scripts/env.sh`, el `README.md` raíz y los 16 repositorios de
componentes bajo `repos/` (incluido `repos/services`); excluye `target/`,
`esp/`, logs y artefactos de build.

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
bash repos/tests/qemu/boot-smoke.sh esp
bash repos/tests/qemu/matrix-smoke.sh
python3 repos/tests/qemu/kma-smoke.py esp
```

- `boot-smoke.sh` exige el arranque UEFI y la línea `kernel: boot ok`.
- `matrix-smoke.sh` orquesta arranque TCG/KVM, KBI, KMA con `KMA=1`, SMP,
  gráficos, almacenamiento, red, `xpm` y screenshot.
- `kma-smoke.py` valida el cargador KMA-M1 y rechaza el fixture manipulado.

Matriz focalizada de ejemplo:

```bash
SMP=1 KMA=1 NVME=1 XHCI=1 E1000E=1 IOMMU=1 TIMEOUT=90 \
  bash repos/tests/qemu/matrix-smoke.sh
```

La matriz omite con aviso algunos pasos si falta su fixture; otros, como
`fsmeta` o `9p`, fallan si el fixture no está. Los requisitos, las variables y
los marcadores de cada smoke están en
[`../repos/tests/qemu/README.md`](../repos/tests/qemu/README.md).
Los logs de arranque quedan en `target/kernel-tests/`.

### Laboratorio F6

El laboratorio F6 usa `cache/f6/arch-rootfs.img` y el bootstrap Arch de `cache/`:

```bash
F6_SYSTEMD=1 python3 repos/tests/qemu/f6-rootfs-smoke.py esp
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

El wrapper cambia a un directorio neutral, usa `--manifest-path`, fija
`RUSTUP_TOOLCHAIN` con el canal de `rust-toolchain.toml` si no está definido y
mantiene el cache normal de Cargo. `scripts/build-iso-online.sh` lo invoca con
`--release --locked --offline` para `xpm`, `xpkg` y `xpm-aur`. Los checkouts no
forman parte del workspace raíz y no se prueban con `cargo test --workspace`.

## Empaquetado, instalador e ISO

El empaquetado real, el repositorio local `kavrion.db`, el instalador
`xinstall` y los scripts `x` portados de equislinux viven en
`repos/packaging`; su perfil `iso/` es legado. El generador oficial y los
perfiles ISO actuales viven en `mkxiso` (`profile/` online y `profile-full/`
Hyprland):

```bash
# Construir .xp con xpkg y el repositorio local cache/kavrion-repo/repo/
bash repos/packaging/tools/build-packages.sh

# Comprobaciones de empaquetado (sin root/red/QEMU)
bash repos/packaging/tests/run.sh

# Plan del instalador
X_DRY=1 X_INSTALL_JSON=/tmp/x-install.json \
  bash repos/packaging/installer/install.sh

# ISO online oficial (perfil mkxiso/profile, kavrion_overlay="online")
bash scripts/build-iso-online.sh
```

El perfil `mkxiso/profile` requiere binarios `xpm`/`xpkg`/`xpm-aur` y assets de
kernel/initramfs (`KAVRION_KERNEL_EFI`/`KAVRION_ONLINE_INITRAMFS` o equivalentes);
`scripts/build-iso-online.sh` los compila y exporta antes de llamar a `mkxiso`.
El detalle completo está en [`../mkxiso/README.md`](../mkxiso/README.md) y, para
el empaquetado/instalador y el perfil legado, en
[`../repos/packaging/docs/instalador-y-iso.md`](../repos/packaging/docs/instalador-y-iso.md)
y
[`../repos/packaging/docs/build-e-instalacion.md`](../repos/packaging/docs/build-e-instalacion.md).

## Validación local y matriz de release

No hay CI remota: todas las pruebas, builds y verificaciones se ejecutan en
local. Los workflows de `.github/workflows/` se conservan solo para disparo
manual (`workflow_dispatch`) y no son dependencia del proyecto.

Validación libvirt real (fases encadenables; `auto` incluye también la fase
`installed`):

```bash
python3 repos/tests/qemu/libvirt-live-smoke.py \
  --iso out/kavrion-online-final5/kavrion-2026.12.20-x86_64.iso \
  --phase live --keep --workdir /tmp/kav-live
python3 repos/tests/qemu/libvirt-live-smoke.py \
  --iso out/kavrion-online-final5/kavrion-2026.12.20-x86_64.iso \
  --phase auto --keep --workdir /tmp/kav-auto --timeout-install 1650
```

Crea dominios libvirt temporales (q35, OVMF 4m + NVRAM propia, virtio-blk,
virtio-gpu, virtio-rng, xHCI, CD SATA, PS/2 y red virtio) con UUID y discos
qcow2 privados, sin tocar dominios ni UUID del usuario. Comprueba branding,
`/proc/version` Kavrion, nodos de dispositivo, autoinstalación `core` por
`cidata`, login `x`/`kavrion` y `/etc/os-release` del disco instalado.

La matriz de release en local es:

```bash
scripts/ci-release-matrix.sh
FULL=1 DIST=1 SECUREBOOT=1 TPM=1 scripts/ci-release-matrix.sh
```

Escribe un log por paso en `cache/logs/release-matrix-<timestamp>`, resume
PASS/FAIL/SKIP y devuelve código distinto de cero si algo falla. No ejecuta
`git` ni requiere `sudo`. El detalle de pasos, fixtures y variables está en
[`../repos/tests/ci/README.md`](../repos/tests/ci/README.md).

Validación local histórica (2026-12-17):

- `cargo test --workspace --offline -- --test-threads=1`, `cargo fmt --check`, clippy host + UEFI y
  tests de `kernel-packaging`: OK.
- QEMU/OVMF final sobre la imagen instalada: ~28 s de pared hasta login (`250ms` kernel + `24.897s` userspace),
  validación post-instalación superada (`polkit.service` falla en el perfil
  `core` mínimo, limitación conocida), sin crash de GLib; único `kernel: enosys
  467` benigno.
- Imagen `cache/live-test/target.qcow2` y log
  `cache/live-test/final3-serial.log`.


## Validación histórica (2026-12-25, systemd 263, consola GOP y TUI)

- **ISO histórica de ese corte:** `out/kavrion-live-final69/kavrion-2026.12.20-x86_64.iso`
  (871.362.560 bytes, SHA-256
  `bb7c9166efcc76690623df12dda4ddad0a54dc50f8584d3664b7c623cb87e038`,
  `SOURCE_DATE_EPOCH=1797724800`). El segundo build independiente
  `out/kavrion-live-final70/kavrion-2026.12.20-x86_64.iso` tiene el mismo
  SHA-256 (comparado con `cmp`): reproducibilidad bit a bit con workdirs
  limpios (systemd 263-1, rootfs `dfbd3026...`).
- **Live Kavrion real en libvirt:** `libvirt-live-smoke.py --phase all` OK
  con dominio q35/OVMF 4m/virtio-gpu/virtio-rng/xHCI/SATA/virtio-net. El
  serial muestra `X (Kavrion): medium /dev/sr0`, `ISO9660 mounted`, `loop
  attached /dev/loop0`, `SquashFS mounted`, `overlay ready` y `Startup
  finished in 3.628s`; valida `/proc/version` Kavrion, `uname -s=Linux` por
  ABI, `/etc/issue` `X (Kavrion)`, `os-release` X y nodos `/dev/sr0`,
  `/dev/vda`, `/dev/loop0`, `/dev/loop-control`; guarda captura de pantalla.
- **Autoinstalación `core` y arranque instalado en libvirt:** el mismo ISO
  pasó `--phase all` (`live`, `auto` e `installed`) con `X_AUR_TOOLS=0` en
  `cidata` (`x-install.env`): `autoinstall phase OK`, `installed phase OK`,
  `KAVRION_INSTALL_DONE`, `post-install validation passed`, sin
  `target is busy` ni `warning: target filesystems busy`. El ciclo `--phase
  all` completo tardó 13 min 25 s en la VM de 14 GiB/4 vCPU (la
  autoinstalación `core` quedó en ~12 min 20 s frente a ~23 min de la
  referencia anterior; el arranque instalado tras el apagado tardó ~26 s). El
  log de arranque instalado muestra
  `kavrion-init: root mounted /dev/vda2 init=/usr/lib/systemd/systemd`,
  login `x`/`kavrion`, `/proc/version` Kavrion y `os-release` X. Evidencia:
  `.local/tmp/final69-all/` (`live-serial.log`, `live-screen.ppm`,
  `autoinstall-serial.log`, `installed-serial.log`).
- **Correcciones necesarias para cerrar el ciclo:** `mkfs.ext4` con
  `-E revision=1` y features explícitas sin `metadata_csum` (evita grupos
  sin inicializar y ENOSPC); `bind_pseudo` después de instalar
  `filesystem`/`bash`; descarga con `BufWriter` y extracción secuencial
  (`XPM_EXTRACT_WORKERS=1`) para no fragmentar extents, ampliada a extracción
  regular con `BufWriter` de 1 MiB y `parallel_downloads = 32` en el
  instalador (acelera la extracción de paquetes grandes ~3-4x y reduce el
  tiempo de instalación core); heap del kernel (`free-list-alloc`) con bins
  exactos/logarítmicos y listas dobles por tamaño para eliminar el coste
  lineal de `alloc`/`dealloc` que estancaba la extracción del perfil full;
  `libvirt-live-smoke.py` drena la salida serie tras el apagado antes de
  declarar ausente `KAVRION_INSTALL_DONE`; inserción de directorios ext4-ro desde el
  final y caché de ausencias; volcado de barreras diferidas al soltar el
  último inodo del montaje; lectura/escritura de ACL POSIX
  (`system.posix_acl_access/default` con nombre vacío en ext4);
  `readlinkat(fd, "", ...)` sobre `O_PATH` para tmpfiles; liberación de locks
  OFD al cerrar el descriptor (sysusers/useradd); aceptación modelada de
  `unshare(CLONE_NEWPID)` para `arch-chroot`.
- **Pruebas de host en verde:** `cargo test --workspace --offline --
  --test-threads=1` = 2833 tests (1 ignorado), `cargo fmt --check`, clippy
  host + UEFI con `-D warnings`, `repos/packaging/tests/run.sh` = 252 checks
  `ok -`, `mkxiso/tests/test.sh` = 786/786, `xpm` 564, `xpkg` 335,
  `xpm-aur` 83. Evidencia en `.local/tmp/` (logs de validación, builds y
  tests; no versionada).
- **E2E interactivo full+Hyprland (histórico con `final65`):** se instalaron 623 paquetes
  oficiales, 6 bases AUR (incluidos `quickshell-git` y `swayosd-git` con
  Ninja/`ppoll`) y `xfetch`/`xtop`; el wrapper de 3 h agotó el tiempo en el
  último paso de `x setup --user` (`== nvim config`). La finalización
  (`x setup --user`, `x kernel sync`, sellos `.updated`) se completó
  manualmente sobre el disco y el sistema arranca con KBI/systemd-boot y SDDM
  activo. El login gráfico con contraseña funciona (teclado VNC): inicia
  Hyprland 0.57.2 y Quickshell, confirmado con `loginctl`, `/run/user/1000/hypr`
  y `hyprctl version`; el autologin de SDDM también inicia la sesión. La
  limitación de `dbus-broker` de usuario quedó resuelta (`SCM_RIGHTS` con
  referencias compartidas sin slots ocultos, `FIONREAD` en inotify,
  notificación de sockets Unix al hacer `listen`, registro actualizado en
  `rename` y configuración SDDM sin `layer-shell`).
- **Pendiente:** release firmado con claves del propietario y validación en
  hardware físico (Secure Boot/TPM reales).

## Validación histórica (2026-12-29, extracción/neutralización de semántica Linux residual y guard)

- **Estado del árbol (corte 2026-12-29, histórico):** pasada commiteada y pusheada a `dev`; el 2026-12-30 se mergeó a `main` con la ISO `final5` y el correo de validación vigente.
- **Workspace:** `cargo test --workspace --offline --no-fail-fast --
  --test-threads=1` = 3251 passed, 0 failed, 7 ignored. Reparto:
  `kavrion-abi` 37, `abi-native` 3, `abi-linux` 880 con `kernel-adapter` (60 de contrato + 820 de adaptador), `kernel-boot` 3, `kernel-core` 252 tests de
  lib + 29 de arquitectura (`repos/core/tests/architecture.rs`),
  `kernel-services` 773, `kernel-fs` 289, `kernel-net` 169 = 82 unit + 87
  integración, `kernel-gfx` 91 = 65 unit + 26 integración, `kernel-drivers`
  406, `kernel-libs` 62, `kernel-user` 22, `kernel-tools` 6, `kernel` 5
  default y 5 con `abi-linux`, `libs/ext4-ro` 120, `libs/free-list-alloc` 15,
  `kma` 88 + 1 doctest; aparte, `abi-linux` da 60 con
  `--no-default-features` y `kernel` da 5 con `--features abi-linux`.
- **Formato y lint:** `cargo fmt --check` OK; `cargo clippy --workspace
  --all-targets --offline -- -D warnings` OK; clippy bare-metal de `kernel`
  para `x86_64-unknown-none` (default y con `--features abi-linux`) OK;
  `cargo clippy -p kernel --target x86_64-unknown-uefi --features uefi,abi-linux
  --bin kernel-uefi --offline -- -D warnings` OK.
- **Builds, UEFI y empaquetado:** build release native-only
  (`cargo build -p kernel --target x86_64-unknown-none --release --offline`)
  OK; build release UEFI (`cargo build -p kernel --target x86_64-unknown-uefi
  --features uefi,abi-linux --bin kernel-uefi --release --offline`) OK;
  `cargo tree -p kernel` default sin `abi-linux` y con la feature
  incluyéndolo; `bash repos/packaging/tests/run.sh` OK
  (`kernel-packaging: ok`); `bash repos/tests/userland/build.sh` sin entorno
  rc=2 con instrucciones y con `KAVRION_ABI=linux` build y cpio OK
  (`build/compositor.elf` y `build/initramfs.cpio`). `mkxiso/tests/test.sh` no
  se re-ejecutó tras la última oleada; su última ejecución dio 785 passed, 1
  failed (caso 629 preexistente), 0 skipped.
- **No ejecutado en ese corte:** smokes QEMU/libvirt/E2E, builds de ISO,
  `xtask image` y `xpm`/`xpkg`/`xpm-aur`; superseded por la validación vigente
  del 2026-12-30 descrita arriba.

## Validación local histórica (2026-12-21, live Kavrion real con ISO anterior)

- **ISO:** `out/kavrion-live-final3/kavrion-2026.12.20-x86_64.iso`
  (873.371.648 bytes, SHA-256
  `9eb1eb00956505fcccbad4f5763465ea75d92221cc8c7449c1df35bc231f0137`,
  `SOURCE_DATE_EPOCH=1797724800`), reproducible con `out/kavrion-live-final4/`.
- **Validación:** libvirt fases `live`, `auto` (core) e `installed` con
  `X_AUR_TOOLS=0`; autoinstalación core ~23 min 55 s, `KAVRION_INSTALL_DONE`,
  `post-install validation passed`, login `x`/`kavrion`, `/proc/version`
  Kavrion y `os-release` X. Evidencia en `.local/tmp/final3-validation/`.

## Validación local histórica (2026-12-20, kernel Arch de compatibilidad)

- **ISO final:** `out/kavrion-online/kavrion-2026.12.20-x86_64.iso`
  (1.245.003.776 bytes, SHA-256
  `82243b58d2250a49b7fc25ee6b1905a849e3af086358465d6a7964bdd640b8a0`,
  `SOURCE_DATE_EPOCH=1797724800`). Dos builds con workdirs limpios
  (`mkxiso-online-final21` y `mkxiso-online-final31`) produjeron el mismo hash
  bit a bit.
- **Branding X + Kavrion:** en el log de arranque del sistema instalado no
  aparecen `Linux`, `Arch`, `X Linux` ni `Kavrion Linux`; login y `/etc/issue`
  muestran `X (Kavrion)`, `/etc/os-release` es `NAME/PRETTY_NAME="X"` e
  `ID=x`, y `/proc/version` es `Kavrion version 0.1.0-kavrion (Kavrion) #1
  Kavrion 0.1.0` (`uname -s` sigue siendo `Linux` por ABI). El live de
  compatibilidad usa `quiet` y títulos `X (Kavrion)`.
- **Autoinstalación E2E final (`core`, `X_AUR_TOOLS=0`):** sobre QEMU/OVMF/KVM
  con `cidata`; `KAVRION_INSTALL_DONE` en ~156 s, validación post-instalación
  completa, sin `warning: target filesystems busy` ni `target is busy`, y
  apagado automático. El qcow2 instalado arranca solo (sin ISO) por
  systemd-boot -> KBI -> Kavrion: `kernel: ext4 mounted partition=2`,
  `kavrion-init: root mounted /dev/vda2 init=/usr/lib/systemd/systemd`,
  systemd `running` y login `x`/`kavrion` correcto.
- **Pruebas:** `repos/packaging/tests/run.sh` OK (252 checks `ok -`,
  shellcheck y guards incluidos); `mkxiso/tests/test.sh` 785 passed / 0 failed /
  0 skipped; `scripts/ci-release-matrix.sh` 16 PASS / 0 FAIL / 7 SKIP (`fmt`,
  `clippy-workspace`, `test-workspace`, `kernel-packaging-tests`, `xpm-tests`,
  `xpkg-tests`, `xpm-aur-tests`, `mkxiso-tests`, `clippy-uefi`,
  `image-release`, `esp-artifacts` y smokes QEMU; los SKIP son los pasos
  opt-in o sin rootfs cacheado).
- **E2E interactivo full+Hyprland (14 GiB/4 vCPU, AUR vía `xpm-aur`):**
  completado en 1257 s con `KAVRION_INSTALL_DONE`, todos los AUR de Hyprland y
  `xfetch-core-bin`/`xtop-bin`, validación post-instalación completa y log sin
  `target is busy`, `warning: target filesystems busy` ni `umount:`. El qcow2
  instalado arranca por UEFI/systemd-boot/KBI/Kavrion hasta Graphical
  Interface con SDDM, login `x`/`kavrion` (zsh), `/proc/version` Kavrion,
  `/etc/issue` `X (Kavrion)` y `os-release` X; no aparecen `Arch`, `X Linux`
  ni `Kavrion Linux` en el arranque (`Linux` solo en `uname -s`). `systemd`
  queda `degraded` en la VM por `power-profiles-daemon`, no por el sistema
  base. Nota: con 8 GiB el instalador serializa AUR (`--jobs 1` por RAM) y
  puede agotar timeouts largos; la VM del usuario tiene 14 GiB y usa 4 jobs.

## Verificación mínima

| Comprobación | Comando | Señal |
|---|---|---|
| Toolchain | `rustc --version` | `rustc 1.100.0`. |
| Host | `cargo test --workspace --offline -- --test-threads=1` | Código 0; tests de host en verde. |
| Formato y lint | `cargo fmt --check` y clippy host + UEFI con `-D warnings` | Sin avisos. |
| Stub UEFI | `cargo xtask uefi --release --offline` | `target/x86_64-unknown-uefi/release/kernel-uefi.efi` existe. |
| Fixtures Linux | `KAVRION_ABI=linux bash repos/tests/userland/build.sh` (o `KAVRION_BUILD_LINUX_FIXTURES=1`) | `userland/build/initramfs.cpio` existe; sin gate el script sale rc=2. |
| Imagen de laboratorio | `cargo xtask image --release --offline` | `esp/EFI/BOOT/BOOTX64.EFI` existe. |
| Arranque | `bash repos/tests/qemu/boot-smoke.sh esp` | `kernel: boot ok`. |
| Empaquetado | `bash repos/packaging/tests/run.sh` | `kernel-packaging: ok`. |
| Paquetes xpkg | `bash repos/packaging/tools/build-packages.sh` | `repo/kavrion.db` con 11 `.xp` (6 base + 5 extras Hyprland). |
| Pantalla | `cargo xtask screenshot` | `screenshot: OK`. |
| Release de fuentes | `cargo xtask dist --release` | Tarball y `SHA256SUMS` en `dist/`. |
| Matriz de release | `scripts/ci-release-matrix.sh` | Resumen PASS/FAIL/SKIP sin FAIL. |

## ISO online de X (kernel Kavrion)

- Construir: `scripts/build-iso-online.sh` (salida por defecto en
  `out/kavrion-online/`). Compila `xpm`, `xpkg`, `xpm-aur` y el kernel UEFI,
  genera el initramfs oficial y llama a `mkxiso` con el perfil online.
- Reproducibilidad: el script usa `SOURCE_DATE_EPOCH` (por defecto el fichero
  `mkxiso/profile/source-date-epoch`), fija `umask`/locale/TZ, compila
  `xpm`/`xpkg`/`xpm-aur` mediante `scripts/repo-cargo.sh` con el toolchain
  pinneado (`RUSTUP_TOOLCHAIN` de `rust-toolchain.toml`) y `--locked --offline`,
  remapea rutas de Cargo/workspace (`--remap-path-prefix`) y normaliza el
  timestamp/checksum PE de `kernel.efi`. `mkxiso` elimina estado de build no determinista
  (journals de xpm, keyring GPG de build, `aux-cache` de ldconfig, backups de
  sysusers), normaliza `/etc/shadow` a la fecha de build y fija timestamps de
  inodo y superbloque en squashfs. Dos builds con el mismo perfil, cache y
  `SOURCE_DATE_EPOCH` producen el mismo ISO bit a bit. Para congelar paquetes
  online usar `KAVRION_ALA_DATE=YYYY/MM/DD` (Arch Linux Archive).
- El ISO no contiene `.xp` ni repo Kavrion local; el instalador descarga
  paquetes usuario/Arch/AUR online con `xpm`/`xpm-aur` y copia kernel, scripts y
  herramientas desde el medio live al target.
- Arranque live: el perfil `profile/` usa por defecto el live Kavrion real
  (`initramfs_mode="kavrion"`, `live_kernel_package="kavrion-kernel"`,
  `bootmodes=('uefi.systemd-boot')`); `scripts/build-iso-online.sh` construye y
  pasa `--kavrion-live --kavrion-kernel-efi ... --kavrion-initramfs ...`. El
  KBI arranca con el initramfs live, monta ISO9660 + SquashFS + loop + overlay
  y muestra trazas propias `X (Kavrion): ...` por consola/serie sin `quiet` ni
  kernel Arch en la ISO. El hook
  `mkxiso/profile/hooks/post_packages/10-x-branding.sh` escribe
  `os-release` `NAME/PRETTY_NAME="X"` (`ID=x`, `ID_LIKE=arch`), `/etc/issue`
  `X (Kavrion)`, hostname `x`, MOTD X, elimina `/etc/arch-release`, enmascara
  el timer de `archlinux-keyring` y marca los binarios systemd live (`-arch` ->
  `-kavr`). El kernel Kavrion (live e instalado) expone `/proc/version` como
  `Kavrion version ...` y `uname -s` sigue siendo `Linux` por compatibilidad
  ABI.
- Al arrancar, `tty1` autologuea root y ejecuta `xinstall`; al salir/cancelar
  el instalador (o con `kavrion.no_tui=1`) queda una shell autologueada con
  `/usr/bin/xpm`, `/usr/bin/xpm-aur` y `/etc/xpm.conf` preconfigurados para
  instalar paquetes online manualmente. `ttyS0` ofrece shell autologueada.
- El configurador (`repos/packaging/installer/configurator.sh`) cubre espejo de opciones de
  equislinux adaptado a Kavrion: disco (excluyendo el medio live), wipe o
  dualboot con comprobación de espacio libre, ESP auto/manual 4-10 GiB,
  idioma/locale, teclado, zona horaria, hostname (defecto `x`), usuario y
  contraseña, perfil full/core, escritorio none/sway/hyprland/niri/kde/gnome,
  paquetes extra, virtualización y NetworkManager; el backend xpm, kernel
  Kavrion y systemd-boot son fijos y se informa de que LUKS/btrfs/NVIDIA no
  están soportados. Las selecciones canceladas o EOF abortan sin aplicar
  valores por defecto destructivos. El log interactivo captura toda la salida
  (incluido xpm/xpm-aur) en `/tmp/kavrion-install.log`.
- El instalador instala esos paquetes con `xpm` y los exige en la validación
  post-instalación; comprueba espacio libre antes de las fases AUR y limpia
  `/var/cache/xpm/pkg` y las cachés de `xpm-aur` (`/var/lib/archbuild/xpm-aur`,
  `~/.cache/xpm-aur`) al terminar.
- Desmontaje limpio del target: el instalador hace privada la propagación de
  `/` (`mount --make-rprivate /`) antes de montar `/mnt`, evita `rbind` de
  pseudo-filesystems live, y antes de desmontar detiene procesos con
  root/cwd/exe/fd/maps/cmdline bajo `/mnt` (incluidos `gpg-agent`/`scdaemon`
  vivos con `--homedir /mnt/...`, cuyos sockets Unix mantenían el montaje
  ocupado aunque su fd resolviera a `socket:[inode]`) y ejecuta
  `gpgconf --kill all` para los keyrings del target. El `umount -Rl` queda solo
  como último recurso.
- Estado validado: ver la sección de validación local de referencia
  (2026-12-29), [`estado-y-roadmap.md`](estado-y-roadmap.md) y la matriz local
  `scripts/ci-release-matrix.sh`.
