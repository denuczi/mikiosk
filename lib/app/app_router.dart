import 'package:flutter/widgets.dart' show Widget;
import 'package:go_router/go_router.dart';

import 'store_entry_screen.dart';

GoRouter createAppRouter({Widget? home}) => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => home ?? const StoreEntryScreen(),
    ),
  ],
);
