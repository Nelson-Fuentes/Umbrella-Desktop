# Umbrella Projects Desktop

Cliente Flutter para Linux, Windows y macOS. El puente Rust en `rust/` depende de `../../Umbrella-Core`; inicializa ambos submódulos en el repositorio raíz antes de compilar.

Usa Flutter con soporte de escritorio para tu sistema, Rust estable y `flutter_rust_bridge_codegen` 2.13.0. Linux requiere GTK 3, Clang, CMake, Ninja y pkg-config. Para probar con GitHub en Linux, usa una sesión con Secret Service activo. En macOS, el adaptador nativo usa el llavero de inicio de sesión.

Ejecuta desde `Umbrella-Desktop/`. Sustituye `linux` por `windows` o `macos` según tu plataforma.

```bash
flutter pub get
flutter build linux
flutter run -d linux
```

Las pruebas de integración usan un proveedor simulado y datos locales mediante una biblioteca Rust compilada con `test-support`. El modo real usa el Client ID público incluido. Puedes usar otra OAuth App con Device Flow habilitado mediante `--dart-define=UMBRELLA_GITHUB_CLIENT_ID=…` o la variable de entorno del mismo nombre.

Regenera el puente cuando cambie la API en `rust/src/api/`.

```bash
cargo install flutter_rust_bridge_codegen --version 2.13.0 --locked
flutter_rust_bridge_codegen generate
```

Verifica el análisis y las pruebas de widgets.

```bash
flutter analyze
flutter test --exclude-tags golden
```

En Linux, compila y selecciona la biblioteca nativa de prueba.

```bash
cargo build --manifest-path rust/Cargo.toml --target-dir rust/target --features test-support
umbrella_test_library="$PWD/rust/target/debug/librust_lib_umbrella_desktop.so"
for umbrella_test_case in us1_login_test us2_workspace_test us3_project_test; do
  flutter test "integration_test/${umbrella_test_case}.dart" -d linux \
    --dart-define=UMBRELLA_PROVIDER_MODE=fake \
    --dart-define="UMBRELLA_TEST_RUST_LIBRARY=$umbrella_test_library" || break
done
```

En macOS, usa la biblioteca `.dylib` y el dispositivo `macos`. En Windows, usa la biblioteca `rust_lib_umbrella_desktop.dll` y el dispositivo `windows`. Para verificar el workspace vacío, repite `us2_workspace_test.dart` con `--dart-define=UMBRELLA_MOCK_PROJECTS=empty`.

Genera las tres referencias PNG en un entorno con Flutter operativo y revisa las capturas a 1440 × 900 antes de usarlas como línea base.

```bash
flutter test --update-goldens test/goldens
flutter test test/goldens
```
