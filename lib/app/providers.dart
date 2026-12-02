import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router.dart';

final routerProvider = Provider((ref) {
  final router = createRouter();
  ref.onDispose(router.dispose);
  return router;
});
