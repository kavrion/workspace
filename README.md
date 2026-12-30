# Kavrion kernel workspace

Workspace de build del kernel de X (Kavrion). Compone 16 repos de
componentes en `repos/` (con el contrato neutral `repos/abi`, las
personalidades `repos/abi-linux` y `repos/abi-native` y los servicios
neutrales `repos/services`), librerías en `libs/`,
el repositorio privado `kavrion/meta` en `.local/kernel-meta` y las
herramientas de empaquetado/ISO `xpm`, `xpkg`, `xpm-aur` (en `repos/`) y
`mkxiso` (en `mkxiso/`); la raíz aporta el workspace Cargo, la toolchain
pinneada, los scripts y la documentación; `vendor/` se clona desde
`kavrion/vendor` para compilar offline. No es un monorepo y no usa submódulos:
cada repo conserva su historial y se clona con `scripts/sync-repos.sh`.

## Inicio rápido

Requisitos: `git`, `bash` y `rustup`. QEMU/OVMF y las herramientas de
laboratorio se detallan en [`docs/entorno-y-toolchain.md`](docs/entorno-y-toolchain.md).

```bash
git clone https://github.com/kavrion/workspace.git
cd workspace
./scripts/sync-repos.sh
source scripts/env.sh
cargo test --workspace
```

`sync-repos.sh` clona los repos que falten según `scripts/repos.list` y deja la
rama `dev` en todos ellos; `kavrion/meta` es privado y se omite con
aviso si no hay credenciales. Rustup instala la toolchain 1.100.0 si no está
disponible en la máquina.

## Documentación

| Documento | Contenido |
|---|---|
| [`docs/README.md`](docs/README.md) | Portal, mapa de tareas e inventario de documentos. |
| [`docs/proposito-y-alcance.md`](docs/proposito-y-alcance.md) | Qué es el workspace, componentes y checkouts de integración. |
| [`docs/estructura.md`](docs/estructura.md) | Árbol, artefactos, límites y dónde añadir repos, scripts o docs. |
| [`docs/entorno-y-toolchain.md`](docs/entorno-y-toolchain.md) | Rust 1.100.0, targets, `vendor/` y requisitos de host. |
| [`docs/build-y-pruebas.md`](docs/build-y-pruebas.md) | Build host y UEFI, `xtask`, QEMU, smokes, `xpm`/`xpkg`/`xpm-aur` y `mkxiso`. |
| [`docs/estado-y-roadmap.md`](docs/estado-y-roadmap.md) | Estado actual, ramas y pendientes. |
| [`docs/tecnica.md`](docs/tecnica.md) | Índice de la documentación técnica por componente. |
| [`docs/seguridad-y-rendimiento.md`](docs/seguridad-y-rendimiento.md) | Protocolos y estado de extracción ABI, seguridad y optimización. |
| [`docs/licencia.md`](docs/licencia.md) | Doble licencia y archivos legales. |
| [`scripts/README.md`](scripts/README.md) | Utilidades de toolchain, sincronización, `repo-cargo`, construcción de ISO online y matriz de release. |
| [`mkxiso/README.md`](mkxiso/README.md) | Generador oficial de ISO (`profile/` online, `profile-full/` Hyprland): opciones, perfil, reproducibilidad y tests. |

## Licencia

Doble licencia: GPL-3.0-or-later o comercial Kavrion - X - Xscriptor
(Copyright 2026). Consulta [LICENSE](LICENSE),
[LICENSE-GPL-3.0](LICENSE-GPL-3.0), [COMMERCIAL.md](COMMERCIAL.md),
[NOTICE](NOTICE) y [docs/licencia.md](docs/licencia.md).
