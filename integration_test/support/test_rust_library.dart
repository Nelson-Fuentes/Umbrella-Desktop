import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart';
import 'package:umbrella_desktop/src/rust/frb_generated.dart';

Future<void> initTestRustLibrary() {
  const path = String.fromEnvironment('UMBRELLA_TEST_RUST_LIBRARY');
  if (path.isEmpty) {
    throw StateError(
      'Compila el puente con test-support y pasa la ruta absoluta de la '
      'biblioteca mediante --dart-define=UMBRELLA_TEST_RUST_LIBRARY.',
    );
  }
  return RustLib.init(externalLibrary: ExternalLibrary.open(path));
}
