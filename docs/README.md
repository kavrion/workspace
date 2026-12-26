# kernel workspace — documentación

Portal de documentación del workspace de build del kernel de X (Kavrion).
El [README raíz](../README.md) explica qué es y cómo empezar; estas páginas
desarrollan el detalle operativo y de mantenimiento.

Estado de referencia (2026-12-25): F0-F6 cerrados en VM (Mesa llvmpipe/Wayland
genérico, sandbox, TPM2, KMA-M3 y Secure Boot/QEMU incluidos); el kernel arranca
con el initramfs oficial, KBI y systemd-boot hasta `Multi-User System` en ~28 s
de pared (~25 s de usuarios; la caché de directorios ext4 redujo el arranque
anterior de ~41 s). La marca visible es X + Kavrion: `os-release` con
`NAME/PRETTY_NAME="X"`, `ID=x`, `ID_LIKE=arch`, hostname `x` y `/etc/issue`
`X (Kavrion)`; el sistema instalado expone `/proc/version`
`Kavrion version 0.1.0-kavrion (Kavrion) #1 Kavrion 0.1.0` y mantiene
`uname -s` `Linux` por ABI. Red validada (netlink `ROUTE`/`NETLINK_GENERIC`,
`lo`/`eth0` en sysfs/uevent con `IFINDEX`, NetworkManager habilitado por
defecto y DHCP del kernel `10.0.2.15/24`). El live completo arranca con el
kernel Kavrion real (KBI UEFI, initramfs live, ISO9660 + SquashFS + loop +
overlay, systemd-boot UEFI, sin kernel Arch ni `quiet`) y `Startup finished`
quedó en ~2,3-3,6 s en la última validación libvirt.

El configurador de `xinstall` adapta las opciones de equislinux (disco
excluyendo el medio live, wipe/dualboot con comprobación de espacio, ESP
auto/manual, idioma/locale, teclado, zona horaria, hostname por defecto `x`,
usuario/contraseña, perfil full/core, escritorio
none/sway/hyprland/niri/kde/gnome, extras, virtualización y NetworkManager),
cancela/aborta de forma segura ante cancel/EOF, registra en
`/tmp/kavrion-install.log`, soporta autoinstalación `cidata` y deja shell
autologueada con `xpm`/`xpm-aur` al salir. El generador y los perfiles ISO
oficiales viven en `mkxiso` (`profile/` online y `profile-full/` Hyprland);
`repos/kernel-packaging/iso` es legado. La ISO final vigente es
`out/kavrion-live-final69/kavrion-2026.12.20-x86_64.iso` (871.362.560 bytes,
SHA-256
`bb7c9166efcc76690623df12dda4ddad0a54dc50f8584d3664b7c623cb87e038`,
`SOURCE_DATE_EPOCH=1797724800`), reproducible bit a bit con un segundo build
independiente en `out/kavrion-live-final70/` con el mismo SHA-256; incluye systemd 263-1 y las correcciones del 2026-12-24/25 (teclado PS/2/VGA, SMP >8 vCPU, O_NONBLOCK de consola para systemd 263, branding systemd sin punto de versión y consola GOP monocroma a pantalla completa con ANSI/cursor/UTF-8, sin franjas de color). El live arranca
con el kernel Kavrion real (ISO9660 + SquashFS + loop + overlay, UEFI
systemd-boot, sin kernel Arch ni `quiet`), muestra el branding X + Kavrion y
está validado en libvirt fases `live`, `auto` (core) e `installed` mediante
`repos/kernel-tests/qemu/libvirt-live-smoke.py`; el ciclo completo `--phase all`
tardó ~13 min 25 s en la VM de 14 GiB/4 vCPU, frente a ~23 min 55 s de la
referencia anterior, tras amortiguar la extracción regular de `xpm` con
`BufWriter` de 1 MiB, subir `parallel_downloads` a 32 en el instalador y
sustituir la lista libre lineal del heap del kernel (`free-list-alloc`) por bins
por tamaño con enlaces dobles O(1).
Validación local (2026-12-25): workspace 2833 tests (1 ignorado), `mkxiso` 786/786,
`kernel-packaging` 252 checks, `xpm` 564, `xpkg` 335, `xpm-aur` 83, `cargo fmt
--check` y clippy host + UEFI sin avisos. La validación interactiva full/Hyprland histórica con
`final65` instaló 623 paquetes oficiales, 6 bases AUR (incluidos
`quickshell-git` y `swayosd-git` con Ninja/`ppoll`) y `xfetch`/`xtop`; el
wrapper de 3 h agotó el tiempo en el último paso de `x setup --user` y la
finalización (`x setup --user`, `x kernel sync`, sellos `.updated`) se completó
manualmente sobre el disco. El sistema instalado arranca con KBI/systemd-boot y
SDDM; el login gráfico con contraseña inicia Hyprland 0.57.2 + Quickshell
(validado por teclado VNC y `hyprctl version`; el autologin de SDDM también
inicia la sesión). La limitación del bus de usuario `dbus-broker` quedó
resuelta en el kernel: `SCM_RIGHTS` comparte referencias `FdObject` sin slots
ocultos ni dependencia de `RLIMIT_NOFILE` del emisor, se respeta el límite del
receptor con `MSG_CTRUNC`, `inotify` responde `FIONREAD`, y
`bind`/`listen`/`rename` de sockets Unix actualizan correctamente el registro
(necesario para Qt `QLocalServer`, SDDM y Weston); la configuración SDDM ya no
usa `QT_WAYLAND_SHELL_INTEGRATION=layer-shell`. Solo
`power-profiles-daemon.service` queda como unidad fallida. El detalle y los
pendientes (release firmado y hardware físico) están en
[`estado-y-roadmap.md`](estado-y-roadmap.md). Sin CI remoto: la validación es
local.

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
