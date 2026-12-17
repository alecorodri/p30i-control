# Soundcore Mac Control

App de barra de menú para macOS que controla unos audífonos **Soundcore P30i**
(Anker): cambiar el modo de cancelación de ruido y ver el nivel de batería, sin
depender de la app oficial de Soundcore (que solo existe para móviles).

Incluye un widget de Notification Center con la batería y el modo actual. Es un proyecto independiente, no afiliado a Anker ni a Soundcore.

**Compatibilidad:** solo P30i (A3959) por ahora. El protocolo tiene tests automatizados; la conexión y los controles completos siguen pendientes de validación física.

Consultá la [arquitectura y guía de contribución](docs/README.md) y el [plan para otros audífonos y bocinas](docs/compatibilidad.md).

## Requisitos

- macOS 14 o superior
- Xcode
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) — `brew install xcodegen`

El proyecto `.xcodeproj` se genera desde `project.yml`, así que **no lo edites a
mano**: los cambios se pierden al regenerar.

## Compilar

### Opción 1 — Crear un `.dmg` instalable

```bash
./scripts/build-dmg.sh
```

Genera `build/soundcore_mac_control.dmg`. Ábrelo y arrastra la app a Applications, como
cualquier otra app de macOS.

### Opción 2 — Desarrollo en Xcode

```bash
xcodegen generate
open soundcore_mac_control.xcodeproj
```

Luego dale a Run (⌘R). La app no aparece en el Dock — busca su ícono en la barra
de menú, arriba a la derecha.

### Opción 3 — Compilar desde la terminal

```bash
xcodegen generate
xcodebuild -project soundcore_mac_control.xcodeproj -scheme soundcore_mac_control \
    -configuration Release -destination 'platform=macOS' build
```

### Correr los tests del protocolo

```bash
cd Packages/P30iShared && swift test
```

## Uso

1. Empareja los P30i en Ajustes del Sistema → Bluetooth
2. Abre la app — aparece un ícono en la barra de menú
3. Click en el ícono para ver batería y cambiar el modo de ANC

Para agregar el widget: click derecho en el escritorio → "Editar widgets", o
ábrelo desde el Notification Center.

**Nota sobre el widget:** solo muestra el último estado que la app principal
guardó. WidgetKit no permite mantener una conexión Bluetooth en segundo plano,
así que si la app no está corriendo, el widget queda desactualizado.

## Estructura

```
Sources/P30iControl/          App de barra de menú (SwiftUI + IOBluetooth)
Sources/P30iControlWidget/    Extensión de WidgetKit
Packages/P30iShared/          Protocolo Soundcore y estado compartido
scripts/build-dmg.sh          Empaquetado para distribución
project.yml                   Definición del proyecto (XcodeGen)
```

## Créditos

El protocolo binario de Soundcore fue reverseado originalmente por el proyecto
[OpenSCQ30](https://github.com/Oppzippy/OpenSCQ30). Este proyecto reimplementa
el protocolo en Swift usando ese trabajo como documentación de referencia —
OpenSCQ30 no tiene backend de conexión para macOS.

## Licencia

El código propio se distribuye bajo la [licencia MIT](LICENSE).
