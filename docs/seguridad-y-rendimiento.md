# Seguridad y rendimiento — protocolos y estado

Documento operativo de los bloques de extracción ABI, seguridad y optimización
del workspace. La evidencia de cada bloque debe registrarse en
`.local/kernel-meta/HANDOFF.md`; las métricas de rendimiento necesitan baseline
fresca del árbol actual antes de declarar mejoras.

## 1. Extracción Linux fuera de capas neutrales

Regla: `repos/abi-linux` es la única capa que conoce números de syscall,
estructuras wire, errno, flags y nombres de interfaz Linux. Las capas
`core`, `services`, `fs`, `net`, `gfx`, `drivers`, `abi-native` y `user`
exponen tipos semánticos neutrales y hooks; `kavrion-abi` es el contrato
neutral KNA-1, no una copia de Linux. Los códecs de protocolo/hardware/on-disk
(9P2000.L, ext4, SquashFS, ISO9660, vfat, btrfs, virtio/PCIe/USB/HID, IP)
están aceptados como contrato de formato o protocolo.

Estado de esta oleada (árbol de trabajo, sin commit/push):

- Neutralizados en services/abi-linux: `mmap`/`mprotect`/`munmap`/`mremap`
  (`Protection`/`MapFlags`/`RemapFlags`), ioctls loop/block con
  `LoopNodeConfig`/`LoopIoctlHook`, modelo de input sin tamaños evdev fijos
  (`input/model.rs`), fallback de inotify, límite epoll, `ping_group_range`,
  rutas/sysfs DRM, flags/props DRM semánticos, `PeerCredentials` neutral con
  `Ucred` wire en abi-linux, sysfs input/net neutral, `O_NOFOLLOW` real,
  políticas de magia `/proc/.../ns` y alias `/dev`/PTY mediante hooks.
- Criterio de auditoría: no debe quedar ninguna tabla/constante/layout Linux
  de syscall en producción neutral; los valores numéricos compartidos con
  Linux (capabilities, `OpenFlags`, `MountAttrs` de `kavrion-abi`, códigos
  hardware de input, señales POSIX) requieren decisión explícita de contrato
  KNA-1 o traducción en `abi-linux`. Cualquier nuevo resto se añade a la lista
  de pendientes y se corrige antes de cerrar el bloque.

## 2. Protocolo de seguridad

Amenazas prioritarias: userland no privilegiado, ficheros/imágenes/red
malformados, IOCTLs de dispositivo, concurrencia/COW, cadena de suministro y
claves. Reglas obligatorias:

1. **TCB y `unsafe`:** `unsafe` solo en `core`/arquitectura con `// SAFETY:`;
   prohibido añadir `unsafe` en services/fs/net/gfx/drivers. Las copias de
   usuario deben ser fault-tolerant y no mantener SMAP `AC` fijado; los fallos
   de puntero devuelven `EFAULT`, nunca paran la CPU.
2. **Entrada hostil:** validar longitudes, solapamientos, desbordamientos
   (`checked_*`/`saturating_*`), alineación y bits desconocidos en syscalls,
   ioctls, netlink, DHCP/TCP, ELF/cpio, ext4/SquashFS/ISO/vfat/9p, ACPI/PCI,
   firmware y KMA. Rechazar lo no soportado con errno tipado; sin pánicos.
3. **Autorización:** toda mutación de montaje requiere `CAP_SYS_ADMIN`;
   `mmap`/`mprotect` comprueban descriptor (no `O_PATH`, acceso R/W) y
   permisos del inodo; xattrs, timestamps, hardlinks, `execve`, `access`
   real/efectivo, `/proc` dumpable y loop ioctls respetan DAC/capabilities.
4. **Credenciales/exec:** planificar la transición de credenciales antes de
   construir el stack, publicar `AT_SECURE`/`AT_UID/EUID/GID/EGID` reales,
   mantener una sola resolución de inodo para bytes y metadatos, y no permitir
   elevación con `no_new_privs`/`nosuid`/file caps incoherentes.
5. **Recursos:** cuotas y asignación fallible en seccomp (presupuesto total
   de instrucciones), inotify, epoll, colas y filtros; sin `unwrap`/`expect`
   en producción.
6. **Cadena de suministro:** toolchain pinneada, `Cargo.lock`/vendor
   verificados, sin claves/secretos/rutas locales en repos, licencias
   GPL-3.0-or-later/comercial; release firmado y SBOM son decisión del
   propietario. No ejecutar CI remota ni acciones no fijadas por SHA.
7. **Pruebas obligatorias:** cada corrección de seguridad añade test de
   regresión negativa (EACCES/EPERM/EFAULT/EINVAL), y el bloque cierra con
   `fmt`, tests host, clippy host/bare-metal/UEFI, arquitectura y smokes
   aplicables. No se declara verde sin log.

Aplicado en esta oleada: `AT_SECURE`/IDs reales y plan de credenciales en
exec, autorización de `mmap`/`mprotect` (O_PATH/O_RDONLY shared write),
`move_mount` con `CAP_SYS_ADMIN`, DAC de xattrs y `l*` sin seguir symlink,
timestamps con ownership/write, hardlinks protegidos, cuotas/permisos de
inotify, `CAP_SYS_ADMIN` en loop, `O_NOFOLLOW` y permiso de ejecución en
execve, `access` real/efectivo, `/proc` dumpable, presupuesto de filtros
seccomp, y eliminación de locks globales en entrada de syscall, contabilidad
y seccomp sin filtros.

Pendiente estructural de seguridad (no ocultar): recuperación de fallos de
copia usuario/kernel y SMAP (H7), `unsafe` fuera del TCB en services (H8),
entropía de arranque/`AT_RANDOM` sin RNG hardware (M2), IOMMU/DMA estricto,
KASLR/ASLR, fuzzing/LTP/syzkaller, claves de producción y release firmado.

## 3. Protocolo de optimización

Objetivo: latencia y throughput medibles sin sacrificar seguridad, correctitud
ni branding. Cada bloque:

1. **Baseline fresca:** construir ISO release del árbol actual y registrar
   hash SHA-256, `build.json`, estado exacto del árbol, perfil, KVM/TCG, RAM y
   vCPU; workdir bajo `.local/tmp/`. Repetir 3–5 veces y reportar mediana,
   mínimo, máximo y dispersión. Los datos de `final69/final70` son históricos.
2. **Métricas:** arranque (firmware, KBI, kernel, initramfs, systemd,
   `systemd-analyze`/`critical-chain`), syscalls (`getpid`, `read`, `open`,
   `stat`, `poll/epoll`, `mmap`, page fault, `fork+exec`), VFS/page-cache/ext4,
   inotify con y sin watches, extracción XPM/autoinstall, SquashFS/overlay,
   memoria/RSS/heap UEFI y smokes SMP 12/16.
3. **Compuertas:** `cargo fmt --check`, tests host,
   clippy host/bare-metal/UEFI, packaging/mkxiso/xpm afectados, smokes y
   libvirt `live`/`auto`/`installed` cuando aplique; sin regresión de login,
   instalación, SMP, memoria, seguridad ni cadenas visibles prohibidas.
4. **Aceptación:** mejora fuera de la dispersión de baseline y confirmada en
   repetición con el mismo entorno; una optimización por medición, sin
   compensar regresiones entre métricas. Registrar comando, evidencia y
   comparación antes/después.

Aplicado en esta oleada (mejora estática/estructural; sin ISO nueva):

- Entrada/salida de syscall sin `SpinLock` global: layout empaquetado atómico
  con seqlock de publicación.
- Contabilidad de tiempo de sistema por slot con atómicas y drenaje diferido
  en `/proc`/`getrusage`, sin lock global de `PROCESSES` por syscall.
- Seccomp: fast path sin filtros antes de leer IP/frame; presupuesto acotado
  de 32768 instrucciones por camino y reserva fallible.
- Inotify: registro global de instancias vivas por `InodeKey`, watches por
  clave, fast path sin recorrer tablas de fd ni resolver rutas sin match.
- Ext4/VFS/page-cache: hook de modificación con fast path sin lock, filtro de
  presencia y caché vacía sin adquirir `PAGE_CACHE` global, invalidación con
  epoch para evitar publicar páginas obsoletas.
- Eliminada la doble instalación del encoder de resultados en init.

Pendiente de rendimiento (siguientes bloques medidos): validación de usuario
en doble recorrido de tablas, scheduler/runqueue y timers O(n), VFS/fd/límites
y tabla de descriptores, SquashFS/overlay sin caché de bloques y `readdir`
lineal, sysfs/DRM/input snapshots con allocaciones, red/DHCP polling y
arranque/UEFI/allocator.
