---
title: Documentación de Soundcore Mac Control
owner: TBD
sources:
  - project.yml
  - Sources/P30iControl/*.swift
  - Sources/P30iControlWidget/*.swift
  - Packages/P30iShared/Sources/P30iShared/*.swift
verified: 769aa55
status: current
---

# Arquitectura y contribución

La app de barra de menú controla el dispositivo emparejado. El widget solo muestra el último estado que la app pudo guardar; nunca abre una conexión por su cuenta.

```mermaid
flowchart LR
  User[Persona] -->|Abre el panel| App[App SwiftUI]
  App -->|Solicita estado y cambia ANC| Bluetooth[IOBluetooth / RFCOMM]
  Bluetooth <-->|Intercambia tramas| P30i[Soundcore P30i]
  App -->|Guarda el último estado| Group[App Group]
  Widget[WidgetKit] -->|Lee el último estado| Group
```

| Pieza | Responsabilidad y código |
| --- | --- |
| App | [`P30iControlApp`](../Sources/P30iControl/P30iControlApp.swift) abre el menú. [`DeviceStateStore`](../Sources/P30iControl/DeviceStateStore.swift) refleja el estado en la UI y envía cambios ANC. |
| Transporte | [`BluetoothManager`](../Sources/P30iControl/BluetoothManager.swift) busca P30i emparejados, descubre el canal RFCOMM, recibe tramas y reintenta la conexión. |
| Protocolo | [`SoundcorePacket`](../Packages/P30iShared/Sources/P30iShared/SoundcorePacket.swift) se ocupa del framing; [`A3959StateUpdate`](../Packages/P30iShared/Sources/P30iShared/A3959StateUpdate.swift) interpreta la respuesta del modelo. |
| Widget | [`SharedStore`](../Packages/P30iShared/Sources/P30iShared/SharedStore.swift) guarda el estado por App Group; la [extensión](../Sources/P30iControlWidget/P30iControlWidget.swift) lo lee al refrescar su timeline. |

## Para contribuir

- Seguí la [guía de compilación](../README.md) y corré `swift test --package-path Packages/P30iShared`.
- Editá `project.yml` y regenerá el proyecto con XcodeGen en vez de editar el `.xcodeproj` a mano. El arte original del ícono se regenera con `swift scripts/generate-app-icon.swift`.
- Para cambios Bluetooth, indicá en el PR qué cubren los tests y qué verificaste con un dispositivo real.
- Para sumar un dispositivo, seguí el [plan de compatibilidad](compatibilidad.md).
- La [especificación inicial del P30i](superpowers/specs/2026-07-25-p30i-control-design.md) es histórica: conserva los nombres anteriores y no describe la distribución actual.

## Antes de hacer público el repositorio

La implementación Swift usa [OpenSCQ30](https://github.com/Oppzippy/OpenSCQ30) como referencia del protocolo. Parte de las pruebas existentes cita capturas de su suite. Antes de cambiar la visibilidad, revisá procedencia y permisos de esos fixtures y del historial; si no se puede confirmar que un fixture se puede redistribuir, usá capturas propias o datos sintéticos y revisá qué quedaría expuesto en el historial. La licencia MIT no cambia la licencia de materiales de terceros.
