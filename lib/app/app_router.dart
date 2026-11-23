import 'package:go_router/go_router.dart';

import 'store_entry_screen.dart';

final appRouter = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const StoreEntryScreen()),
  ],
);
