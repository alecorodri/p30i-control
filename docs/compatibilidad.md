---
title: Plan de compatibilidad Soundcore
owner: TBD
sources:
  - Sources/P30iControl/BluetoothManager.swift
  - Sources/P30iControl/DeviceStateStore.swift
  - Packages/P30iShared/Sources/P30iShared/*.swift
  - Packages/P30iShared/Tests/P30iSharedTests/*.swift
verified: 45c4887
status: draft
---

# Cómo sumar un modelo de Soundcore

El único perfil implementado es **P30i (A3959)**. Las pruebas cubren el protocolo; falta validar en hardware la conexión completa desde macOS. Que otro producto se anuncie como «Soundcore» no significa que use el mismo transporte ni que acepte los mismos comandos.

| Candidato | Estado | Próxima evidencia |
| --- | --- | --- |
| P30i (A3959) | Implementado; validación física pendiente | Registrar firmware y verificar conexión, batería, ANC y reconexión en macOS. |
| Otro auricular Soundcore | Sin soporte | Un colaborador aporta código de modelo, firmware, transporte y un dispositivo de prueba. |
| Una bocina Soundcore | Sin soporte | Empezar por lectura de estado; validar su transporte y batería de forma independiente. |

## Etapas

1. **Congelar la referencia A3959.** Cubrir tramas fragmentadas o inválidas, el estado y los comandos actuales. Registrar la prueba física de arranque en frío, reconexión y confirmación de ANC por lectura posterior.
2. **Separar el transporte del perfil.** Extraer el RFCOMM de [`BluetoothManager`](../Sources/P30iControl/BluetoothManager.swift) y aislar los comandos y offsets que hoy viven en [`A3959StateUpdate`](../Packages/P30iShared/Sources/P30iShared/A3959StateUpdate.swift). Introducir BLE solo cuando un dispositivo verificado lo requiera; que pueda reproducir audio por Bluetooth no prueba que su canal de control sea RFCOMM.
3. **Detectar el modelo y declarar capacidades.** No seleccionar por nombre comercial solamente. Combinar el código de modelo o evidencia de servicio con una consulta de identidad de lectura; sin identificación inequívoca, no enviar escrituras. Modelar batería única/doble, ANC y otros controles como capacidades opcionales; UI y widget deben ocultar las que el perfil no declara.
4. **Hacer dos pilotos en PR separados.** Primero un auricular, después una bocina. Empezar en solo lectura, sumar escrituras únicamente por capacidad verificada y documentar firmware, transporte, resultados y regresiones del P30i. Si no se consigue hardware, dejar el perfil experimental o sin soporte.
5. **Mantener una matriz pública.** Actualizarla solo con pruebas reproducibles y mantener separado «implementado», «verificado en hardware» y «sin soporte». Adjuntar reportes sanitizados, no direcciones Bluetooth, números de serie, nombres de dispositivos personales ni capturas que incluyan datos de terceros.

## Criterio para marcar un modelo como verificado

- Pruebas del codec con datos propios o de procedencia documentada; cubrir truncamiento y rechazo de respuestas que no correspondan al modelo.
- Prueba física en macOS: identificación, lectura, pérdida de conexión y reconexión. Para cada escritura habilitada, verificar el efecto en el dispositivo con una lectura posterior.
- Un modelo desconocido no recibe escrituras. El P30i conserva lo ya comprobado, incluso si hay varios dispositivos emparejados.
- Documentar modelo, firmware, versión de macOS, capacidades y limitaciones comprobadas.
