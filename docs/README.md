# kernel workspace — documentación

Portal de documentación del workspace de build del kernel de X (Kavrion).
El [README raíz](../README.md) explica qué es y cómo empezar; estas páginas
desarrollan el detalle operativo y de mantenimiento.

Estado de referencia (2026-12-20): F0-F6 cerrados en VM (Mesa llvmpipe/Wayland
genérico, sandbox, TPM2, KMA-M3 y Secure Boot/QEMU incluidos); el kernel arranca
con el initramfs oficial, KBI y systemd-boot hasta `Multi-User System` en ~28 s
de pared (~25 s de usuarios; la caché de directorios ext4 redujo el arranque
anterior de ~41 s). La marca visible es X + Kavrion: `os-release` con
`NAME/PRETTY_NAME="X"`, `ID=x`, `ID_LIKE=arch`, hostname `x` y `/etc/issue`
`X (Kavrion)`; el sistema instalado expone `/proc/version`
`Kavrion version 0.1.0-kavrion (Kavrion) #1 Kavrion 0.1.0` y mantiene
`uname -s` `Linux` por ABI. Red validada (netlink `ROUTE`/`NETLINK_GENERIC`,
`lo`/`eth0` en sysfs/uevent con `IFINDEX`, NetworkManager habilitado por
defecto y DHCP del kernel `10.0.2.15/24`).

El configurador de `xinstall` adapta las opciones de equislinux (disco
excluyendo el medio live, wipe/dualboot con comprobación de espacio, ESP
auto/manual, idioma/locale, teclado, zona horaria, hostname por defecto `x`,
usuario/contraseña, perfil full/core, escritorio
none/sway/hyprland/niri/kde/gnome, extras, virtualización y NetworkManager),
cancela/aborta de forma segura ante cancel/EOF, registra en
`/tmp/kavrion-install.log`, soporta autoinstalación `cidata` y deja shell
autologueada con `xpm`/`xpm-aur` al salir. El generador y los perfiles ISO
oficiales viven en `mkxiso` (`profile/` online y `profile-full/` Hyprland);
`repos/kernel-packaging/iso` es legado. El ISO final
`out/kavrion-online/kavrion-2026.12.20-x86_64.iso` (SHA-256
`82243b58d2250a49b7fc25ee6b1905a849e3af086358465d6a7964bdd640b8a0`,
`SOURCE_DATE_EPOCH=1797724800`) es reproducible bit a bit y está validado en
QEMU/OVMF con autoinstalación `core`, E2E interactivo full/Hyprland y arranque
del sistema instalado. El live sigue usando el kernel de compatibilidad Arch
`linux` + `mkinitcpio-archiso`, oculto con `quiet`; el próximo hito es el live
Kavrion completo (ISO9660/SquashFS/loop, initramfs live y soporte KBI UEFI).
Validación local: `mkxiso` 785/785, `kernel-packaging` 252 checks y matriz de
release 16 PASS / 0 FAIL / 7 SKIP. El detalle, las limitaciones y los
pendientes obligatorios del propietario están en
[`estado-y-roadmap.md`](estado-y-roadmap.md). Sin CI remoto: la validación es
local (workspace en verde, `cargo fmt --check`, clippy host + UEFI y tests de
`kernel-packaging`).

## Necesitas / empieza por

| Necesitas | Empieza por | Después |
|---|---|---|
| Entender qué compone el workspace | [`proposito-y-alcance.md`](proposito-y-alcance.md) | [`estructura.md`](estructura.md) |
| Clonar o actualizar los repos | [`../scripts/README.md`](../scripts/README.md) | [`build-y-pruebas.md`](build-y-pruebas.md) |
| Preparar toolchain y compilación offline | [`entorno-y-toolchain.md`](entorno-y-toolchain.md) | [`build-y-pruebas.md`](build-y-pruebas.md) |
| Compilar, testear y arrancar en QEMU | [`build-y-pruebas.md`](build-y-pruebas.md) | [`../repos/kernel-tests/qemu/README.md`](../repos/kernel-tests/qemu/README.md) |
| Ver estado y pendientes | [`estado-y-roadmap.md`](estado-y-roadmap.md) | [`tecnica.md`](tecnica.md) |
| Integrar `xpm` o `xpkg` | [`build-y-pruebas.md`](build-y-pruebas.md) | [`../repos/xpm/docs/README.md`](../repos/xpm/docs/README.md) |
| Empaquetar, instalar o construir ISO | [`build-y-pruebas.md`](build-y-pruebas.md) y [`../mkxiso/README.md`](../mkxiso/README.md) | [`../repos/kernel-packaging/docs/instalador-y-iso.md`](../repos/kernel-packaging/docs/instalador-y-iso.md) (perfil `iso/` legado) y [`../repos/kernel-packaging/docs/build-e-instalacion.md`](../repos/kernel-packaging/docs/build-e-instalacion.md) |
| Actualizar dependencias externas | [`../vendor/docs/actualizacion.md`](../vendor/docs/actualizacion.md) | [`../vendor/docs/README.md`](../vendor/docs/README.md) |
| Distribuir o revisar la licencia | [`licencia.md`](licencia.md) | [`../LICENSE`](../LICENSE) |

## Inventario de documentos

| Documento | Contenido | Cuándo usarlo |
|---|---|---|
| [`../README.md`](../README.md) | Presentación del workspace e inicio rápido. | Primera lectura. |
| [`proposito-y-alcance.md`](proposito-y-alcance.md) | Qué es y qué no es, componentes, librerías, checkouts de integración y terminología. | Antes de asumir que el workspace es un monorepo. |
| [`estructura.md`](estructura.md) | Árbol, responsabilidad de cada ruta, qué se versiona, dónde añadir repos, scripts y docs, y límites. | Antes de crear o mover algo en la raíz. |
| [`entorno-y-toolchain.md`](entorno-y-toolchain.md) | Rust 1.100.0, targets, `vendor/`, requisitos de host y directorios generados. | Al preparar una máquina nueva. |
| [`build-y-pruebas.md`](build-y-pruebas.md) | Sincronización, `cargo` host y UEFI, `xtask`, smokes, laboratorio F6, `xpm`/`xpkg`, ISO online y validación local. | Para compilar y verificar un cambio. |
| [`../mkxiso/README.md`](../mkxiso/README.md) | Generador oficial de ISO (`profile/` online, `profile-full/` Hyprland): opciones, perfil, reproducibilidad, tests y límites. | Para construir o revisar la ISO. |
| [`../vendor/docs/README.md`](../vendor/docs/README.md) | Repo `kavrion/vendor`: propósito, estructura, actualización y licencias. | Al revisar o actualizar dependencias externas. |
| [`estado-y-roadmap.md`](estado-y-roadmap.md) | Estado por fases, ramas, pendientes y matriz de release local. | Para planificar o revisar deuda. |
| [`licencia.md`](licencia.md) | Doble licencia, archivos y contacto comercial. | Antes de distribuir. |
| [`tecnica.md`](tecnica.md) | Índice de la documentación técnica de cada componente. | Para localizar el diseño de un subsistema. |
| [`../scripts/README.md`](../scripts/README.md) | Utilidades de toolchain, sincronización, `repo-cargo`, ISO online y matriz de release para `xpm`/`xpkg`/`xpm-aur`. | Al ejecutar scripts del workspace. |

Los enlaces a `repos/`, `libs/`, `vendor/` y `mkxiso/` resuelven después de
ejecutar `./scripts/sync-repos.sh`. `kernel-meta` es un repo privado
(`kavrion/kernel-meta`) y puede omitirse con aviso si no hay credenciales.

## Convenciones

- Documentación en español; identificadores, comandos y rutas de código en
  inglés.
- Enlaces relativos dentro del repo. No se usan rutas absolutas locales,
  secretos ni datos de entorno.
- La documentación de diseño de cada componente vive en su repo. El workspace
  enlaza esa documentación y no la duplica.
- Si añades, renombras o eliminas una página, actualiza el inventario y el mapa
  de tareas en el mismo cambio.
