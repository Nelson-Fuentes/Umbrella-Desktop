# Guía de Umbrella Desktop

- Cada módulo de `lib/modules` se divide en `domain`, `application` e `infrastructure`. `lib/app` conecta los módulos mediante rutas y proveedores. Evita importaciones entre módulos. `lib/shared` no importa módulos.
- `domain` y `application` no importan `lib/app` ni `lib/shared/widgets`. Pueden usar contratos y utilidades compartidas sin UI.
- Reutiliza un solo widget de `lib/shared/widgets` por componente repetido. Usa `IconAction` con tooltip para acciones secundarias sueltas. Los diálogos pueden usar botones de texto.
- Presenta los errores al usuario mediante `userMessage`.
- Edita archivos con las herramientas nativas del agente. Regenera los goldens solo ante cambios visuales intencionales con `flutter test --update-goldens`. Regenera el puente FRB con `flutter_rust_bridge_codegen generate`.
