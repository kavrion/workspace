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
y el contexto privado `kernel-meta` de `kavrion/kernel-meta`), alinea `origin`,
descarga todas las ramas sin tocar etiquetas locales, deja la rama `dev` y
avanza con `merge --ff-only`. No cambia de rama si un repo tiene cambios
locales y un fallo de avance no detiene al resto. Si no hay credenciales para el
repo privado `kavrion/kernel-meta`, lo omite con aviso.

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

La referencia vigente es la validación local del 2026-12-20 (detalle más abajo):
`cargo test --workspace --offline -- --test-threads=1`, `cargo fmt --check`,
clippy host + UEFI y tests de `kernel-packaging`. La validación histórica del
2026-12-17 quedó registrada más abajo. El número exacto de tests del workspace lo
imprime `cargo test`. No uses `--all-features` en el workspace:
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

El wrapper cambia a un directorio neutral, usa `--manifest-path`, fija
`RUSTUP_TOOLCHAIN` con el canal de `rust-toolchain.toml` si no está definido y
mantiene el cache normal de Cargo. `scripts/build-iso-online.sh` lo invoca con
`--release --locked --offline` para `xpm`, `xpkg` y `xpm-aur`. Los checkouts no
forman parte del workspace raíz y no se prueban con `cargo test --workspace`.

## Empaquetado, instalador e ISO

El empaquetado real, el repositorio local `kavrion.db`, el instalador
`xinstall` y los scripts `x` portados de equislinux viven en
`repos/kernel-packaging`; su perfil `iso/` es legado. El generador oficial y los
perfiles ISO actuales viven en `mkxiso` (`profile/` online y `profile-full/`
Hyprland):

```bash
# Construir .xp con xpkg y el repositorio local cache/kavrion-repo/repo/
bash repos/kernel-packaging/tools/build-packages.sh

# Comprobaciones de empaquetado (sin root/red/QEMU)
bash repos/kernel-packaging/tests/run.sh

# Plan del instalador
X_DRY=1 X_INSTALL_JSON=/tmp/x-install.json \
  bash repos/kernel-packaging/installer/install.sh

# ISO online oficial (perfil mkxiso/profile, kavrion_overlay="online")
bash scripts/build-iso-online.sh
```

El perfil `mkxiso/profile` requiere binarios `xpm`/`xpkg`/`xpm-aur` y assets de
kernel/initramfs (`KAVRION_KERNEL_EFI`/`KAVRION_ONLINE_INITRAMFS` o equivalentes);
`scripts/build-iso-online.sh` los compila y exporta antes de llamar a `mkxiso`.
El detalle completo está en [`../mkxiso/README.md`](../mkxiso/README.md) y, para
el empaquetado/instalador y el perfil legado, en
[`../repos/kernel-packaging/docs/instalador-y-iso.md`](../repos/kernel-packaging/docs/instalador-y-iso.md)
y
[`../repos/kernel-packaging/docs/build-e-instalacion.md`](../repos/kernel-packaging/docs/build-e-instalacion.md).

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

Validación local histórica (2026-12-17):

- `cargo test --workspace --offline -- --test-threads=1`, `cargo fmt --check`, clippy host + UEFI y
  tests de `kernel-packaging`: OK.
- QEMU/OVMF final sobre la imagen instalada: ~28 s de pared hasta login (`250ms` kernel + `24.897s` userspace),
  validación post-instalación superada (`polkit.service` falla en el perfil
  `core` mínimo, limitación conocida), sin crash de GLib; único `kernel: enosys
  467` benigno.
- Imagen `cache/live-test/target.qcow2` y log
  `cache/live-test/final3-serial.log`.


## Validación local de referencia (2026-12-20)

- **ISO final:** `out/kavrion-online/kavrion-2026.12.20-x86_64.iso`
  (1.245.003.776 bytes, SHA-256
  `82243b58d2250a49b7fc25ee6b1905a849e3af086358465d6a7964bdd640b8a0`,
  `SOURCE_DATE_EPOCH=1797724800`). Dos builds con workdirs limpios
  (`mkxiso-online-final21` y `mkxiso-online-final22`) produjeron el mismo hash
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
- **Pruebas:** `repos/kernel-packaging/tests/run.sh` OK (252 checks `ok -`,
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
| Imagen de laboratorio | `cargo xtask image --release --offline` | `esp/EFI/BOOT/BOOTX64.EFI` existe. |
| Arranque | `bash repos/kernel-tests/qemu/boot-smoke.sh esp` | `kernel: boot ok`. |
| Empaquetado | `bash repos/kernel-packaging/tests/run.sh` | `kernel-packaging: ok`. |
| Paquetes xpkg | `bash repos/kernel-packaging/tools/build-packages.sh` | `repo/kavrion.db` con 11 `.xp` (6 base + 5 extras Hyprland). |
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
- Arranque live: se pasa `quiet` a la cmdline para que el kernel/initramfs de
  compatibilidad no muestre mensajes Linux/Arch; los menus GRUB/SYSLINUX/
  systemd-boot usan `X (Kavrion) ...`, y el hook
  `mkxiso/profile/hooks/post_packages/10-x-branding.sh` escribe
  `os-release` `NAME/PRETTY_NAME="X"` (`ID=x`, `ID_LIKE=arch`), `/etc/issue`
  `X (Kavrion)`, hostname `x`, MOTD X, elimina `/etc/arch-release`, enmascara
  el timer de `archlinux-keyring` y marca los binarios systemd live (`-arch` ->
  `-kavr`). El kernel Kavrion instalado expone `/proc/version` como
  `Kavrion version ...` y `uname -s` sigue siendo `Linux` por compatibilidad
  ABI.
- Al arrancar, `tty1` autologuea root y ejecuta `xinstall`; al salir/cancelar
  el instalador (o con `kavrion.no_tui=1`) queda una shell autologueada con
  `/usr/bin/xpm`, `/usr/bin/xpm-aur` y `/etc/xpm.conf` preconfigurados para
  instalar paquetes online manualmente. `ttyS0` ofrece shell autologueada.
- El configurador (`installer/configurator.sh`) cubre espejo de opciones de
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
  (2026-12-20), [`estado-y-roadmap.md`](estado-y-roadmap.md) y la matriz local
  `scripts/ci-release-matrix.sh`.
