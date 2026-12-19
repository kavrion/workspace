# kernel workspace — documentación

Portal de documentación del workspace de build del kernel de Kavrion/X Linux.
El [README raíz](../README.md) explica qué es y cómo empezar; estas páginas
desarrollan el detalle operativo y de mantenimiento.

Estado de referencia (2026-12-17): F0-F6 cerrados en VM (Mesa llvmpipe/Wayland
genérico, sandbox, TPM2, KMA-M3 y Secure Boot/QEMU incluidos); el kernel arranca
con el initramfs oficial, KBI y systemd-boot hasta `Multi-User System` en ~28 s
de pared (~25 s de usuarios; la caché de directorios ext4 redujo el arranque
anterior de ~41 s), con identidad Kavrion (`uname` 0.1.0-kavrion, hostnamectl
OS Kavrion) manteniendo sysname `Linux`, red validada (netlink `ROUTE`/
`NETLINK_GENERIC`, `lo`/`eth0` en sysfs/uevent con `IFINDEX`, NetworkManager
habilitado por defecto y DHCP del kernel `10.0.2.15/24`) y branding Kavrion con
login `x`/`kavrion` en tty1 y zsh. El empaquetado con `xpkg`/`xpm`, el instalador
`xinstall` (con validación post-instalación y autoinstalación `cidata`) y el
perfil ISO están en `repos/kernel-packaging`. Sin CI remoto: la validación es
local (workspace en verde, `cargo fmt --check`, clippy host + UEFI y tests de
`kernel-packaging`). El detalle, las limitaciones y los pendientes obligatorios
del propietario están en [`estado-y-roadmap.md`](estado-y-roadmap.md).

## Necesitas / empieza por

| Necesitas | Empieza por | Después |
|---|---|---|
| Entender qué compone el workspace | [`proposito-y-alcance.md`](proposito-y-alcance.md) | [`estructura.md`](estructura.md) |
| Clonar o actualizar los repos | [`../scripts/README.md`](../scripts/README.md) | [`build-y-pruebas.md`](build-y-pruebas.md) |
| Preparar toolchain y compilación offline | [`entorno-y-toolchain.md`](entorno-y-toolchain.md) | [`build-y-pruebas.md`](build-y-pruebas.md) |
| Compilar, testear y arrancar en QEMU | [`build-y-pruebas.md`](build-y-pruebas.md) | [`../repos/kernel-tests/qemu/README.md`](../repos/kernel-tests/qemu/README.md) |
| Ver estado y pendientes | [`estado-y-roadmap.md`](estado-y-roadmap.md) | [`tecnica.md`](tecnica.md) |
| Integrar `xpm` o `xpkg` | [`build-y-pruebas.md`](build-y-pruebas.md) | [`../repos/xpm/docs/README.md`](../repos/xpm/docs/README.md) |
| Empaquetar, instalar o construir ISO | [`../repos/kernel-packaging/docs/instalador-y-iso.md`](../repos/kernel-packaging/docs/instalador-y-iso.md) | [`../repos/kernel-packaging/docs/build-e-instalacion.md`](../repos/kernel-packaging/docs/build-e-instalacion.md) |
| Actualizar dependencias externas | [`../vendor/docs/actualizacion.md`](../vendor/docs/actualizacion.md) | [`../vendor/docs/README.md`](../vendor/docs/README.md) |
| Distribuir o revisar la licencia | [`licencia.md`](licencia.md) | [`../LICENSE`](../LICENSE) |

## Inventario de documentos

| Documento | Contenido | Cuándo usarlo |
|---|---|---|
| [`../README.md`](../README.md) | Presentación del workspace e inicio rápido. | Primera lectura. |
| [`proposito-y-alcance.md`](proposito-y-alcance.md) | Qué es y qué no es, componentes, librerías, checkouts de integración y terminología. | Antes de asumir que el workspace es un monorepo. |
| [`estructura.md`](estructura.md) | Árbol, responsabilidad de cada ruta, qué se versiona, dónde añadir repos, scripts y docs, y límites. | Antes de crear o mover algo en la raíz. |
| [`entorno-y-toolchain.md`](entorno-y-toolchain.md) | Rust 1.100.0, targets, `vendor/`, requisitos de host y directorios generados. | Al preparar una máquina nueva. |
| [`build-y-pruebas.md`](build-y-pruebas.md) | Sincronización, `cargo` host y UEFI, `xtask`, smokes, laboratorio F6 y `xpm`/`xpkg`. | Para compilar y verificar un cambio. |
| [`../vendor/docs/README.md`](../vendor/docs/README.md) | Repo `kavrion/vendor`: propósito, estructura, actualización y licencias. | Al revisar o actualizar dependencias externas. |
| [`estado-y-roadmap.md`](estado-y-roadmap.md) | Estado por fases, ramas y pendientes. | Para planificar o revisar deuda. |
| [`licencia.md`](licencia.md) | Doble licencia, archivos y contacto comercial. | Antes de distribuir. |
| [`tecnica.md`](tecnica.md) | Índice de la documentación técnica de cada componente. | Para localizar el diseño de un subsistema. |
| [`../scripts/README.md`](../scripts/README.md) | Utilidades de toolchain, sincronización y `cargo` para `xpm`/`xpkg`/`xpm-aur`. | Al ejecutar scripts del workspace. |

Los enlaces a `repos/`, `libs/`, `vendor/`, `mkxiso/` y `.local/kernel-meta/`
resuelven después de ejecutar `./scripts/sync-repos.sh`. `kernel-meta` es un
repo privado y puede omitirse con aviso si no hay credenciales.

## Convenciones

- Documentación en español; identificadores, comandos y rutas de código en
  inglés.
- Enlaces relativos dentro del repo. No se usan rutas absolutas locales,
  secretos ni datos de entorno.
- La documentación de diseño de cada componente vive en su repo. El workspace
  enlaza esa documentación y no la duplica.
- Si añades, renombras o eliminas una página, actualiza el inventario y el mapa
  de tareas en el mismo cambio.
