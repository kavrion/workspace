# Estructura del workspace

Este documento describe el mapa físico de la raíz, qué se versiona, cómo se
compone el workspace Cargo y dónde añadir repos, scripts o documentación.

## Árbol

```text
kernel/
├── README.md
├── Cargo.toml                 # Workspace Cargo: miembros y exclusiones
├── Cargo.lock                 # Versiones resueltas
├── rust-toolchain.toml        # Rust 1.100.0 y targets
├── .cargo/
│   └── config.toml            # Fuente vendorizada y alias xtask
├── .github/
│   └── workflows/
│       ├── ci.yml             # workflow_dispatch manual (TCG)
│       └── ci-kvm.yml         # workflow_dispatch manual (KVM)
├── .gitignore
├── LICENSE
├── LICENSE-GPL-3.0
├── COMMERCIAL.md
├── NOTICE
├── docs/
│   ├── README.md
│   ├── proposito-y-alcance.md
│   ├── estructura.md
│   ├── entorno-y-toolchain.md
│   ├── build-y-pruebas.md
│   ├── estado-y-roadmap.md
│   ├── licencia.md
│   └── tecnica.md
├── scripts/
│   ├── README.md
│   ├── build-iso-online.sh
│   ├── ci-release-matrix.sh
│   ├── env.sh
│   ├── repo-cargo.sh
│   ├── sync-repos.sh
│   └── repos.list
├── vendor/                    # repo kavrion/vendor; ignorado (se clona aparte)
├── repos/                     # ignorado; se clona con sync-repos.sh
│   ├── kernel/
│   ├── kernel-abi/
│   ├── kernel-boot/
│   ├── kernel-core/
│   ├── kernel-drivers/
│   ├── kernel-fs/
│   ├── kernel-gfx/
│   ├── kernel-libs/
│   ├── kernel-net/
│   ├── kernel-packaging/
│   ├── kernel-tests/
│   ├── kernel-tools/
│   ├── kernel-user/
│   ├── xpm/                   # repo kavrion/xpm
│   ├── xpkg/                  # repo kavrion/xpkg
│   └── xpm-aur/               # repo kavrion/xpm-aur
├── kernel-meta/               # repo kavrion/kernel-meta (privado, ignorado)
├── mkxiso/                    # repo kavrion/mkxiso (ignorado); perfil online/ y profile-full/
├── libs/                      # ignorado; repo kavrion/libs
│   ├── ext4-ro/
│   └── free-list-alloc/
├── target/                    # generado
├── esp/                       # generado
├── dist/                      # generado
├── out/                       # generado; ISO online
└── cache/                     # generado; laboratorio, fixtures, logs y caché xpm
```

## Responsabilidad de cada ruta

| Ruta | Responsabilidad | Se versiona |
|---|---|---|
| `README.md` y `docs/` | Presentación del workspace y documentación de orquestación. | Sí |
| `.github/workflows/` | Workflows de GitHub Actions conservados solo con disparo manual (`workflow_dispatch`); no hay CI remota automática. La validación del workspace es local. | Sí |
| `scripts/` | Toolchain, sincronización, `repos.list`, `repo-cargo.sh` para `xpm`/`xpkg`/`xpm-aur`, construcción de ISO online `build-iso-online.sh` y matriz de release `ci-release-matrix.sh`. | Sí |
| `Cargo.toml` | Miembros del workspace, exclusiones y perfil de release. | Sí |
| `Cargo.lock` | Versiones resueltas de las dependencias. | Sí |
| `rust-toolchain.toml` | Canal 1.100.0, componentes y targets. | Sí |
| `.cargo/config.toml` | Sustitución de crates.io por `vendor/` y alias `xtask`. | Sí |
| `vendor/` | Repo `kavrion/vendor`: fuentes vendorizadas para compilar sin red. | No (repo aparte) |
| `repos/` | Repos de componentes y herramientas (`xpm`, `xpkg`, `xpm-aur`). | No |
| `kernel-meta/` | Repo privado `kavrion/kernel-meta`: ADRs, estándares y contexto interno. | No (repo aparte) |
| `mkxiso/` | Repo `kavrion/mkxiso`: generador oficial de ISO con perfiles `profile/` (online) y `profile-full/` (Hyprland). | No (repo aparte) |
| `libs/` | Repo de librerías en incubación. | No |
| `target/` | Artefactos de Cargo y logs de smokes. | No |
| `esp/` | ESP de trabajo con `BOOTX64.EFI` e `initramfs.cpio`. | No |
| `dist/` | Tarball de fuentes, `SHA256SUMS` y `README` del release. | No |
| `out/` | Salida generada de ISO (por ejemplo `out/kavrion-live-final57/` con `scripts/build-iso-online.sh`). | No |
| `cache/` | Laboratorio F6: bootstrap Arch, imágenes ext4, imágenes qcow2 de la VM, shim, fixtures de userland, logs (incluido `cache/live-test/`), logs de la matriz de release en `cache/logs/` y caché de xpm. | No |
| `LICENSE`, `LICENSE-GPL-3.0`, `COMMERCIAL.md`, `NOTICE` | Licencia doble, texto GPL, términos comerciales y atribución. | Sí |
| `.gitignore` | Reglas de exclusión de repos clonados, artefactos y secretos. | Sí |

## Qué se versiona y qué se genera

Se versiona lo necesario para reconstruir el workspace: metadatos Cargo,
toolchain, `.cargo/config.toml`, scripts, documentación y archivos de
licencia. `vendor/` vive en su propio repositorio y se clona aparte.

Quedan fuera del control de versiones los artefactos generados, los checkouts
clonados y el material que no debe publicarse:

| Ruta | Origen |
|---|---|
| `repos/`, `libs/`, `vendor/`, `mkxiso/` y `kernel-meta` (privado) | `scripts/sync-repos.sh`; cada uno conserva su propio `.git`. |
| `target/` | `cargo build`, `cargo test`, `cargo clippy` y logs de smokes. |
| `esp/` | `cargo xtask image`, `run` o `screenshot`. |
| `dist/` | `cargo xtask dist`. |
| `out/` | `scripts/build-iso-online.sh` (ISO online y checksum). |
| `cache/` | Laboratorio F6, fixtures locales, logs de la matriz de release y caché de xpm. |
| `*.img`, `*.log` | Imágenes y trazas de pruebas. |
| Claves y secretos | Nunca se versionan; se mantienen fuera del repo. |

Regla práctica: si se puede regenerar con un comando del workspace o con una
sincronización, no va al repositorio. `repos/` y `libs/` se ignoran a propósito
aunque contengan un `.git`; no son submódulos.

## Modelo de composición

- El workspace Cargo tiene 14 miembros: 11 de los 13 repos de componentes,
  `libs/ext4-ro`, `libs/free-list-alloc` y `repos/kernel-libs/kma`.
- `repos/kernel-packaging` y `repos/kernel-tests` no tienen `Cargo.toml` y se
  excluyen. `repos/xpm`, `repos/xpkg` y `repos/xpm-aur` también, porque tienen
  su propio workspace Cargo.
- Los crates de los componentes se enlazan con `path = "../kernel-*"`. El layout
  `repos/<repo>` es un requisito del build; el workspace no copia el código de
  los componentes.
- `vendor/` sustituye crates.io para todos los builds de la raíz. `xpm`, `xpkg`
  y `xpm-aur` se compilan con `scripts/repo-cargo.sh` (que fija la toolchain
  pinneada desde `rust-toolchain.toml`) para no heredar esa sustitución.
  `mkxiso` es Bash independiente y `kernel-meta` es contexto privado.

## Dónde añadir

### Un repo de componente

1. Crea el repositorio en su propio historial, con `README.md`, `docs/` y sus
   archivos de licencia.
2. Añade una línea a `scripts/repos.list` con la ruta destino, la URL y la rama.
3. Si el repo es un crate, añádelo a `members` en `Cargo.toml`. Si no tiene
   manifiesto o tiene workspace propio, añádelo a `exclude`.
4. Actualiza la tabla de componentes de
   [`proposito-y-alcance.md`](proposito-y-alcance.md) y el árbol de este
   documento.
5. Clona con `./scripts/sync-repos.sh`; no copies el código al workspace.

### Un script

- Va en `scripts/` y calcula la raíz a partir de su propia ruta, para poder
  ejecutarse desde cualquier directorio.
- Debe ser ejecutable y estar documentado en
  [`../scripts/README.md`](../scripts/README.md).
- Si el script forma parte del flujo de build o de pruebas, enlázalo desde
  [`build-y-pruebas.md`](build-y-pruebas.md).

### Una página de documentación

- Va en `docs/` y usa enlaces relativos.
- Actualiza el inventario y el mapa de tareas de [`README.md`](README.md).
- Añádela al `README.md` raíz solo si es un punto de entrada principal.
- No dupliques el diseño de un componente: enlaza a su documentación técnica.

### Un fixture o una prueba

- Las pruebas de integración, los fixtures y los smokes pertenecen a
  `repos/kernel-tests`.
- Los fixtures locales de trabajo van en `cache/` y no se versionan.
- No se añaden binarios, imágenes ni logs a `docs/` ni a la raíz.

## Límites

- El workspace no contiene código de los componentes ni documentación duplicada
  de sus subsistemas.
- No se añaden submódulos ni se fuerza el versionado de `repos/` o `libs/`.
- No se versionan artefactos generados, imágenes, logs ni secretos.
- `vendor/` es un repo externo: no se edita a mano y se actualiza junto con `Cargo.lock`; el detalle está en `vendor/docs/actualizacion.md`.
- Los archivos de licencia de la raíz cubren el contenido propio del workspace;
  el código vendorizado y cada componente conservan los suyos.
- La documentación pública no incluye rutas absolutas locales, datos de entorno
  ni material de trabajo privado.
- `xpm`, `xpkg`, `xpm-aur`, `mkxiso` y `kernel-meta` viven en repos `kavrion`
  y se integran en el workspace con rama `dev`; los remotos `equislinux`
  quedan como referencia histórica y no se modifican desde aquí.
