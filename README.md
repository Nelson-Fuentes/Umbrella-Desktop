# Umbrella Projects Desktop

Cliente Flutter para Linux, Windows y macOS. El puente Rust en `rust/` depende de `../../Umbrella-Core`; inicializa ambos submódulos en el repositorio raíz antes de compilar.

Usa Flutter con soporte de escritorio para tu sistema, Rust estable y `flutter_rust_bridge_codegen` 2.13.0. Linux requiere GTK 3, Clang, CMake, Ninja y pkg-config. Para probar con GitHub en Linux, usa una sesión con Secret Service activo. En macOS, el adaptador nativo usa el llavero de inicio de sesión.

Ejecuta desde `Umbrella-Desktop/`. Sustituye `linux` por `windows` o `macos` según tu plataforma.

```bash
flutter pub get
flutter build linux
flutter run -d linux
```

Para probar el flujo con un proveedor simulado y datos locales:

```bash
flutter run -d linux --dart-define=UMBRELLA_PROVIDER_MODE=fake
```

Pulsa **Continuar con GitHub** y luego **Simular autorización**. Añade `--dart-define=UMBRELLA_MOCK_PROJECTS=empty` para probar el workspace vacío. El modo real usa el Client ID público incluido. Puedes usar otra OAuth App con Device Flow habilitado mediante `--dart-define=UMBRELLA_GITHUB_CLIENT_ID=…` o la variable de entorno del mismo nombre.

Regenera el puente cuando cambie la API en `rust/src/api/`.

```bash
cargo install flutter_rust_bridge_codegen --version 2.13.0 --locked
flutter_rust_bridge_codegen generate
```

Verifica el análisis, las pruebas de widgets y el recorrido del proyecto.

```bash
flutter analyze
flutter test --exclude-tags golden
flutter test integration_test/us3_project_test.dart -d linux --dart-define=UMBRELLA_PROVIDER_MODE=fake
```

Genera las tres referencias PNG en un entorno con Flutter operativo y revisa las capturas a 1440 × 900 antes de usarlas como línea base.

```bash
flutter test --update-goldens test/goldens
flutter test test/goldens
```
