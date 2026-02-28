# auto-shutdown

Aplicación macOS (SwiftUI) para programar un apagado diario usando `pmset`.

![Captura de Auto Shutdown](assets/screenshot.png)

## Requisitos

- macOS
- Xcode 15+ (recomendado)

## Ejecutar en local

1. Abre `auto-shutdown.xcodeproj` en Xcode.
2. Selecciona el esquema `auto-shutdown`.
3. Ejecuta en tu Mac.

## Build Release

```bash
xcodebuild \
  -project auto-shutdown.xcodeproj \
  -scheme auto-shutdown \
  -configuration Release \
  -derivedDataPath build
```

El binario se genera en:

`build/Build/Products/Release/auto-shutdown.app`
