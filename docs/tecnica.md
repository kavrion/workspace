# Documentación técnica

El README raíz ya no contiene el detalle técnico del kernel. Cada componente
mantiene su propio `docs/tecnica.md` y `docs/estructura.md`; esta página es el
índice para llegar a esas fuentes sin duplicarlas.

Los enlaces a `repos/`, `libs/`, `vendor/` y `mkxiso/` resuelven después de
ejecutar `./scripts/sync-repos.sh`. `xpm`, `xpkg`, `xpm-aur`, `mkxiso` y el
contexto privado `kernel-meta` (`kavrion/kernel-meta`) se clonan con el mismo
script.

## Documentos de este workspace

| Tema | Documento |
|---|---|
| Propósito, componentes y terminología | [`proposito-y-alcance.md`](proposito-y-alcance.md) |
| Árbol, artefactos y límites | [`estructura.md`](estructura.md) |
| Toolchain, targets y `vendor/` | [`entorno-y-toolchain.md`](entorno-y-toolchain.md) |
| Build, `xtask`, QEMU y smokes | [`build-y-pruebas.md`](build-y-pruebas.md) |
| Estado, ramas y pendientes | [`estado-y-roadmap.md`](estado-y-roadmap.md) |
| Licencia | [`licencia.md`](licencia.md) |

## Por componente

| Componente | Índice técnico | Estructura |
|---|---|---|
| `kernel` | [`repos/kernel/docs/tecnica.md`](../repos/kernel/docs/tecnica.md) | [`repos/kernel/docs/estructura.md`](../repos/kernel/docs/estructura.md) |
| `kernel-abi` | [`repos/kernel-abi/docs/tecnica.md`](../repos/kernel-abi/docs/tecnica.md) | [`repos/kernel-abi/docs/estructura.md`](../repos/kernel-abi/docs/estructura.md) |
| `kernel-boot` | [`repos/kernel-boot/docs/tecnica.md`](../repos/kernel-boot/docs/tecnica.md) | [`repos/kernel-boot/docs/estructura.md`](../repos/kernel-boot/docs/estructura.md) |
| `kernel-core` | [`repos/kernel-core/docs/tecnica.md`](../repos/kernel-core/docs/tecnica.md) | [`repos/kernel-core/docs/estructura.md`](../repos/kernel-core/docs/estructura.md) |
| `kernel-drivers` | [`repos/kernel-drivers/docs/tecnica.md`](../repos/kernel-drivers/docs/tecnica.md) | [`repos/kernel-drivers/docs/estructura.md`](../repos/kernel-drivers/docs/estructura.md) |
| `kernel-fs` | [`repos/kernel-fs/docs/tecnica.md`](../repos/kernel-fs/docs/tecnica.md) | [`repos/kernel-fs/docs/estructura.md`](../repos/kernel-fs/docs/estructura.md) |
| `kernel-gfx` | [`repos/kernel-gfx/docs/tecnica.md`](../repos/kernel-gfx/docs/tecnica.md) | [`repos/kernel-gfx/docs/estructura.md`](../repos/kernel-gfx/docs/estructura.md) |
| `kernel-libs` | [`repos/kernel-libs/docs/tecnica.md`](../repos/kernel-libs/docs/tecnica.md) | [`repos/kernel-libs/docs/estructura.md`](../repos/kernel-libs/docs/estructura.md) |
| `kernel-net` | [`repos/kernel-net/docs/tecnica.md`](../repos/kernel-net/docs/tecnica.md) | [`repos/kernel-net/docs/estructura.md`](../repos/kernel-net/docs/estructura.md) |
| `kernel-packaging` | [`repos/kernel-packaging/docs/tecnica.md`](../repos/kernel-packaging/docs/tecnica.md) | [`repos/kernel-packaging/docs/estructura.md`](../repos/kernel-packaging/docs/estructura.md) |
| `kernel-tests` | [`repos/kernel-tests/docs/tecnica.md`](../repos/kernel-tests/docs/tecnica.md) | [`repos/kernel-tests/docs/estructura.md`](../repos/kernel-tests/docs/estructura.md) |
| `kernel-tools` | [`repos/kernel-tools/docs/tecnica.md`](../repos/kernel-tools/docs/tecnica.md) | [`repos/kernel-tools/docs/estructura.md`](../repos/kernel-tools/docs/estructura.md) |
| `kernel-user` | [`repos/kernel-user/docs/tecnica.md`](../repos/kernel-user/docs/tecnica.md) | [`repos/kernel-user/docs/estructura.md`](../repos/kernel-user/docs/estructura.md) |

Subcrate KMA:
[`repos/kernel-libs/kma/docs/README.md`](../repos/kernel-libs/kma/docs/README.md).

Librerías en incubación:

| Librería | Documento |
|---|---|
| `libs/` | [`libs/README.md`](../libs/README.md) |
| `libs/ext4-ro` | [`libs/ext4-ro/README.md`](../libs/ext4-ro/README.md) |
| `libs/free-list-alloc` | [`libs/free-list-alloc/README.md`](../libs/free-list-alloc/README.md) |

## Referencias operativas

| Tema | Documento |
|---|---|
| Catálogo de smokes, requisitos y variables | [`repos/kernel-tests/qemu/README.md`](../repos/kernel-tests/qemu/README.md) |
| Comandos de `xtask` | [`repos/kernel-tools/docs/comandos.md`](../repos/kernel-tools/docs/comandos.md) |
| Empaquetado y release | [`repos/kernel-packaging/docs/README.md`](../repos/kernel-packaging/docs/README.md) |
| Instalador e ISO | [`repos/kernel-packaging/docs/instalador-y-iso.md`](../repos/kernel-packaging/docs/instalador-y-iso.md) (perfil legado) y [`repos/kernel-packaging/docs/build-e-instalacion.md`](../repos/kernel-packaging/docs/build-e-instalacion.md) |
| Validación local y matriz de release | [`repos/kernel-tests/ci/README.md`](../repos/kernel-tests/ci/README.md) |
| Dependencias vendorizadas | [`vendor/docs/README.md`](../vendor/docs/README.md) |
| `xpm`, `xpkg` y `xpm-aur` | [`repos/xpm/docs/README.md`](../repos/xpm/docs/README.md), [`repos/xpkg/docs/README.md`](../repos/xpkg/docs/README.md) y [`repos/xpm-aur/README.md`](../repos/xpm-aur/README.md) |
| `mkxiso` (generador de ISO) | [`mkxiso/README.md`](../mkxiso/README.md) |

## Validación

No hay CI remota: la referencia es la validación local del 2026-12-23 (`cargo
test --workspace --offline -- --test-threads=1` 2825 tests, `cargo fmt
--check`, clippy host + UEFI sin avisos, `kernel-packaging` 252 checks,
`mkxiso/tests/test.sh` 786/786, `xpm` 564, `xpkg` 335, `xpm-aur` 83, y
validación libvirt real fases `live`, `auto` e `installed` con
`repos/kernel-tests/qemu/libvirt-live-smoke.py`). La ISO final vigente
`out/kavrion-live-final57/kavrion-2026.12.20-x86_64.iso` (SHA-256
`b45af54df3224c6f91a8db6efaa905f4fb70f16352c02eb149217815c4d06c94`) está
duplicada byte a byte en `out/kavrion-live-final58/`. El ciclo interactivo
full/Hyprland completó paquetes/AUR y el disco instalado arranca, pero el login
gráfico Hyprland vía SDDM queda pendiente por el fallo del bus de usuario
`dbus-broker` (`launcher_add_listener ... Invalid argument`). El estado y los
pendientes vigentes están en [`estado-y-roadmap.md`](estado-y-roadmap.md).

## Regla de mantenimiento

Si un cambio altera un mecanismo del kernel, actualiza la página del componente
correspondiente. Si altera el layout, la toolchain o los comandos del workspace,
actualiza las páginas de `docs/` y este índice en el mismo cambio.
