---
title: Diseño original del P30i
owner: TBD
sources:
  - project.yml
verified: 45c4887
status: stale
---

# P30i Control — Design

**Fecha:** 2026-07-25
**Estado:** implementación en curso (protocolo validado, conexión Bluetooth pendiente de prueba con hardware real)

## Propósito

Una app nativa de macOS para controlar unos audífonos Soundcore P30i (Anker) sin
depender de la app oficial de Soundcore, que solo existe para móviles. En macOS
los P30i se conectan como audífonos Bluetooth normales, pero sin forma de cambiar
el modo de cancelación de ruido ni ver el nivel de batería.

## Alcance del v1

Dentro del alcance:

- Ver nivel de batería de ambos audífonos (y si están cargando)
- Cambiar el modo ambiente: Normal / Transparencia / Cancelación de ruido
- Dentro de cancelación de ruido: modo Manual (nivel 1-5), Adaptativo, o
  Multi-escena (Transporte / Exterior / Interior)
- Un widget de Notification Center con batería y modo actual
- Distribución como `.dmg` instalable de forma normal en macOS

Fuera del alcance (posible v2):

- Ecualizador (EQ)
- Personalización de gestos táctiles
- Modo de juego / baja latencia
- "Encontrar mis audífonos"
- Multipunto / conexión dual
- Publicación en el Mac App Store

## Decisiones clave

### Stack: Swift/SwiftUI nativo

El widget de Notification Center requiere WidgetKit, que no tiene soporte desde
Flutter u otros frameworks multiplataforma. Como el widget es un requisito
explícito, el stack nativo es forzado — y además da acceso directo a IOBluetooth.

### Transporte: Bluetooth clásico (RFCOMM/SPP), no BLE

El P30i habla su protocolo propietario sobre RFCOMM, no sobre BLE GATT. Esto se
confirmó leyendo el código de OpenSCQ30, que usa `bluer` con la feature `rfcomm`
para hablar con estos dispositivos.

Consecuencia: hay que usar `IOBluetooth` (el framework de Bluetooth clásico de
macOS), no `CoreBluetooth` (que es solo BLE).

### Protocolo: reimplementado en Swift, con OpenSCQ30 como referencia

[OpenSCQ30](https://github.com/Oppzippy/OpenSCQ30) es un proyecto open-source en
Rust que ya reverseó el protocolo de muchos audífonos Soundcore, incluyendo el
A3959 (el código de modelo del P30i / R50i NC). Sin embargo:

- **No tiene backend de conexión para macOS** — solo Linux, Windows y Android.
  Su `connection_backend/` no incluye una implementación para Darwin.
- **Es GPLv3**, así que portar su código directamente obligaría a licenciar este
  proyecto bajo GPLv3 también.

Por eso la decisión es reimplementar el protocolo en Swift desde cero, usando su
código solo como documentación del formato de bytes. La corrección se verifica
con tests contra capturas reales del dispositivo tomadas de su suite de tests.

### App de barra de menú, sin ícono en el Dock

`LSUIElement = YES`. Un `MenuBarExtra` de SwiftUI con estilo `.window` abre un
panel con el estado y los controles. Es el patrón estándar para utilidades de
acceso rápido y encaja con el propósito de la app.

### Distribución fuera del Mac App Store

Firmada localmente y empaquetada en un `.dmg`. Evita el sandboxing obligatorio
(que complica el acceso a IOBluetooth) y el proceso de review de Apple.

## Arquitectura

```
P30iControl.app  (LSUIElement, sin Dock)
├── P30iControlApp        — punto de entrada, MenuBarExtra
├── ContentView           — panel SwiftUI con batería y controles ANC
├── DeviceStateStore      — @MainActor, estado observable de la UI
├── BluetoothManager      — IOBluetooth: descubrimiento, RFCOMM, reconexión
└── PlugIns/
    └── P30iControlWidgetExtension.appex
        └── TimelineProvider — lee el último estado conocido

Packages/P30iShared  (compartido entre app y widget)
├── DeviceState          — modelo serializable del estado del dispositivo
├── SoundModes           — modos ANC + su codificación de 7 bytes
├── SoundcorePacket      — framing, checksum, extracción de frames
├── A3959StateUpdate     — parseo del cuerpo de RequestState
└── SharedStore          — persistencia en App Group + recarga del widget
```

### Flujo de datos

**Lectura (dispositivo → UI):** `BluetoothManager` corre un loop que envía un
paquete `RequestState` cada 20 segundos (cada 5 si está desconectado, para
reintentar). Las respuestas llegan por el delegate de RFCOMM, se acumulan en un
buffer, y se extraen frames completos y verificados por checksum. Cada
`A3959StateUpdate` parseado actualiza `DeviceStateStore`, que escribe a
`SharedStore` y dispara una recarga del widget.

**Escritura (UI → dispositivo):** cada control de `ContentView` construye un
`SoundModes` modificado y llama a `DeviceStateStore.setSoundModes`. Este
actualiza el estado local de inmediato (para que la UI se sienta responsiva) y
envía un paquete `SetSoundModes` al dispositivo. El siguiente `RequestState`
confirma el cambio real.

### El widget no tiene su propia conexión

WidgetKit no permite mantener una conexión Bluetooth viva en segundo plano. El
widget siempre muestra el **último estado conocido** que la app principal
escribió al App Group. Si la app no está corriendo, el widget queda
desactualizado. Es el mismo comportamiento que los widgets de batería de AirPods
de terceros, y es una limitación aceptada del diseño, no un bug.

## Protocolo

### Framing de paquetes

```
[ header 5 bytes ][ comando 2 bytes ][ longitud 2 bytes LE ][ cuerpo ][ checksum 1 byte ]
```

- Header saliente (app → audífonos): `08 EE 00 00 00`
- Header entrante (audífonos → app): `09 FF 00 00 01`
- Longitud: total del paquete completo, incluyendo header, comando, los dos
  bytes de longitud, el cuerpo y el checksum
- Checksum: suma de todos los bytes anteriores, con wrapping a 8 bits

Comandos usados:

| Comando  | Significado                          |
|----------|--------------------------------------|
| `01 01`  | RequestState (y su respuesta)        |
| `06 81`  | SetSoundModes                        |

### Cuerpo de SetSoundModes (7 bytes, específico del A3959)

| Byte | Contenido                                                    |
|------|--------------------------------------------------------------|
| 0    | Modo ambiente (0=ANC, 1=Transparencia, 2=Normal)             |
| 1    | Nibble alto = nivel manual (1-5), nibble bajo = adaptativo    |
| 2    | Modo ambiente otra vez (duplicado en el protocolo)           |
| 3    | Automatización ANC (0=Manual, 1=Adaptativo, 2=Multi-escena)  |
| 4    | Bit 0 = supresión de viento, bit 1 = viento detectado        |
| 5    | Nivel de sensibilidad adaptativa                             |
| 6    | Escena multi-escena (0=Transporte, 1=Exterior, 2=Interior)   |

### Respuesta de RequestState

El cuerpo tiene ~91 bytes. Los campos que nos interesan:

| Offset  | Contenido                          |
|---------|------------------------------------|
| 2       | Batería izquierda (0-10)           |
| 3       | Batería derecha (0-10)             |
| 4       | Cargando izquierdo (0/1)           |
| 5       | Cargando derecho (0/1)             |
| 64-70   | Bloque de modos ANC (7 bytes)      |

Los offsets se derivaron del parser secuencial de OpenSCQ30 y se confirmaron
contra dos capturas reales independientes del dispositivo.

### Descubrimiento de la conexión RFCOMM

El P30i no anuncia un UUID de servicio RFCOMM fijo y conocido. La estrategia es:
buscar el dispositivo emparejado por nombre, hacer una SDP query, y luego probar
cada servicio RFCOMM que anuncia — abriendo el canal y enviando un
`RequestState`. El primero que responda con un frame válido es el correcto, y se
reutiliza hasta que la conexión se caiga.

## Manejo de errores

- **Audífonos no emparejados o apagados:** `findPairedDevice` devuelve `nil`, la
  UI muestra "No conectado", y el loop reintenta cada 5 segundos.
- **Canal RFCOMM que no responde:** timeout de 3 segundos en `RequestState` y de
  5 en la apertura del canal. Si un servicio candidato falla, se prueba el
  siguiente.
- **Frames corruptos:** el checksum se verifica antes de parsear. Un frame que no
  valida se descarta.
- **Desconexión:** el delegate `rfcommChannelClosed` limpia el canal y marca la
  UI como desconectada; el loop reintenta.

## Testing

El protocolo — la parte con riesgo real de estar mal — se prueba con tests
unitarios contra datos reales:

- Codificación de `RequestState` comparada byte a byte con una captura conocida
- Checksum, incluyendo el caso de wrapping
- Round-trip de frames entrantes, rechazo de checksum inválido, y espera cuando
  el frame llega incompleto
- Codificación de `SoundModes` comparada contra dos paquetes reales distintos
- Parseo del cuerpo completo de un `RequestState` de un P30i real, verificando
  batería y todos los campos de ANC

La capa de IOBluetooth no se testea automáticamente: depende de hardware real y
de un framework que no se puede simular razonablemente. Se valida a mano.

## Riesgos conocidos

- **La conexión RFCOMM no se ha probado con hardware real.** Es la parte con más
  probabilidad de necesitar ajustes: puede que el P30i requiera un UUID de
  servicio específico, o que rechace conexiones mientras está activo como
  dispositivo de audio.
- **Los offsets del state update podrían variar entre versiones de firmware.** Las
  capturas de referencia son de firmware 01.64 y 01.65. El parser rechaza cuerpos
  más cortos de lo esperado en vez de leer basura.
