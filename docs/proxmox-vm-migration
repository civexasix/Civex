# Migración de Máquinas Virtuales en Proxmox

## 1. Objetivo

Este procedimiento describe cómo migrar una máquina virtual (VM) desde un nodo Proxmox de origen hacia otro nodo Proxmox independiente (fuera de clúster), utilizando una copia de seguridad y su posterior transferencia a través de la red.

El proceso se divide en cuatro fases:

1. Generación de la copia de seguridad en el nodo de origen.
2. Transferencia del archivo de respaldo al nodo de destino.
3. Restauración de la máquina virtual en el nuevo nodo.
4. Verificación del funcionamiento tras la migración.

---

## 2. Generación de la copia de seguridad (Nodo de origen)

El primer paso consiste en generar una copia de seguridad que incluya la configuración y los discos de la máquina virtual.

### Opción A: Mediante interfaz web

1. Acceder al panel web de **Proxmox de origen**.
2. Seleccionar la máquina virtual que se desea migrar.
3. Acceder a la sección **Copia de seguridad**.
4. Pulsar **Copia de seguridad ahora**.
5. Configurar los siguientes parámetros:
   - **Almacenamiento:** `local`.
   - **Modo:** `Stop` (detiene temporalmente la VM para realizar la copia).
   - **Compresión:** `ZSTD`.
6. Iniciar el proceso y esperar a que finalice correctamente. El resultado debe mostrar `TASK OK`.

### Opción B: Mediante consola (SSH)

Ejecutar el siguiente comando, sustituyendo `<VMID>` por el identificador de la máquina virtual:

```bash
vzdump <VMID> --mode stop --compress zstd --dumpdir /var/lib/vz/dump/
```

El archivo generado se almacenará en:

```text
/var/lib/vz/dump/
```

Su nombre seguirá el formato:

```text
vzdump-qemu-<VMID>-<FECHA>.vma.zst
```

> **Nota:** El modo `stop` apaga temporalmente la máquina virtual durante la generación del respaldo. Es recomendable planificar la intervención para evitar interrupciones del servicio.

---

## 3. Transferencia del archivo al servidor de destino

Una vez generada la copia de seguridad, se debe transferir el archivo `.vma.zst` desde el nodo de origen hasta el directorio de respaldos del nodo de destino.

Desde la consola del **servidor de origen**, ejecutar:

```bash
rsync -avh --progress --partial /var/lib/vz/dump/vzdump-qemu-<VMID>-*.vma.zst root@<IP_DESTINO>:/var/lib/vz/dump/
```

### Descripción de los parámetros

| Parámetro | Descripción |
|---|---|
| `-a` | Modo archivo: conserva permisos, fechas y estructura. |
| `-v` | Muestra información detallada de la transferencia. |
| `-h` | Presenta los tamaños en formato legible. |
| `--progress` | Muestra el progreso de la transferencia. |
| `--partial` | Conserva los archivos parcialmente transferidos. |

### Alternativas

También es posible realizar la transferencia mediante:

- `scp`.
- SFTP.
- WinSCP (cliente gráfico).

### Comprobación de la transferencia

En el nodo de destino, comprobar que el archivo se encuentra en:

```text
/var/lib/vz/dump/
```

Se recomienda verificar que el tamaño del archivo coincide con el original antes de continuar.

---

## 4. Restauración de la máquina virtual (Nodo de destino)

Una vez transferido el respaldo, se puede proceder a restaurar la máquina virtual en el nodo Proxmox de destino.

### Criterios para asignar el VM ID

El identificador de la nueva máquina virtual debe cumplir los siguientes requisitos:

- Ser un número entero mayor o igual a `100`.
- No estar siendo utilizado por otra máquina virtual o contenedor del nodo de destino.
- Puede reutilizarse el identificador original si está disponible.

### Opción A: Mediante interfaz web

1. Acceder al panel web del **Proxmox de destino**.
2. Seleccionar el almacenamiento `local`.
3. Acceder a **Backups** o **Contenido**.
4. Seleccionar el archivo `.vma.zst` transferido.
5. Pulsar **Restaurar**.
6. Introducir el nuevo identificador de la máquina virtual.
7. Seleccionar el almacenamiento donde se alojarán los discos.
8. Confirmar la restauración y esperar a que finalice correctamente.

### Opción B: Mediante consola (SSH)

Ejecutar el siguiente comando:

```bash
qmrestore /var/lib/vz/dump/vzdump-qemu-<VMID>-<FECHA>.vma.zst <NUEVO_VMID>
```

Por ejemplo:

```bash
qmrestore /var/lib/vz/dump/vzdump-qemu-100-2026_12_10-18_30_00.vma.zst 105
```

En este ejemplo, la máquina virtual se restaurará con el identificador `105`.

> **Nota:** Es posible especificar un almacenamiento de destino mediante el parámetro `--storage <ALMACENAMIENTO>`.

---

## 5. Verificación posterior a la migración

Una vez completada la restauración, es necesario comprobar que la máquina virtual funciona correctamente en el nuevo nodo.

### 5.1. Comprobación del arranque

- Iniciar la máquina virtual.
- Comprobar que el sistema operativo carga correctamente.
- Verificar que no aparecen errores durante el arranque.
- Comprobar que los servicios necesarios están funcionando.

### 5.2. Comprobación de la configuración de red

Revisar la configuración de las interfaces de red virtuales de Proxmox.

Comprobar especialmente:

- Bridge asignado a cada interfaz.
- Modelo de tarjeta de red virtual.
- VLAN, si corresponde.
- Dirección MAC, si es necesario conservarla.
- Configuración de red interna del sistema operativo.

Las interfaces deben estar conectadas a los bridges correspondientes del nuevo servidor (por ejemplo, `vmbr0`).

### 5.3. Comprobación de conectividad

Dentro de la máquina virtual, verificar:

- Dirección IP.
- Máscara de red.
- Puerta de enlace predeterminada.
- Servidores DNS.
- Conectividad con otros equipos.
- Acceso a Internet, si corresponde.

Si el nodo de destino utiliza una subred diferente, será necesario adaptar la configuración de red de la máquina virtual.

### 5.4. Limpieza de archivos temporales

Una vez comprobado que la máquina virtual funciona correctamente, se pueden eliminar los archivos de respaldo utilizados durante la migración para liberar espacio en disco.

Revisar los archivos de ambos nodos antes de eliminarlos.

---

## 6. Consideraciones importantes

- Comprobar que el nodo de destino dispone de suficiente espacio para restaurar los discos.
- Verificar que el almacenamiento de destino es compatible con los discos de la máquina virtual.
- Mantener una copia de seguridad original hasta confirmar que la migración ha finalizado correctamente.
- Comprobar que no existen conflictos de direcciones IP o MAC con otras máquinas de la infraestructura.
- Revisar la configuración de los bridges y VLAN del nodo de destino.
- No eliminar la VM original hasta validar completamente la nueva instalación.

---

## 7. Resultado esperado

Al finalizar el procedimiento, la máquina virtual estará restaurada y operativa en el nodo Proxmox de destino, sin necesidad de que ambos servidores pertenezcan al mismo clúster.

La migración se habrá realizado mediante un proceso de respaldo, transferencia y restauración, conservando la configuración y los discos de la máquina virtual.

---

**Tecnología:** Proxmox VE  
**Método:** Backup y restauración mediante `vzdump`, `rsync` y `qmrestore`  
**Formato de respaldo:** `.vma.zst`
