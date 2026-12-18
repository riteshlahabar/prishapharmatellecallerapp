import 'dart:async';

import 'package:flutter/widgets.dart'
    show AppLifecycleListener, AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/state/providers.dart';
import '../../auth/state/auth_controller.dart';
import '../data/client_feed.dart';
import '../data/client_syncer.dart';

/// The sync for whoever is signed in, or null on the login screen. A new
/// session gets a new one, so nothing carries over between accounts.
final clientSyncerProvider = Provider<ClientSyncer?>((ref) {
  final userId = ref.watch(sessionUserIdProvider);
  if (userId == null) return null;

  final tokens = ref.watch(tokenStoreProvider);
  final token = tokens.token;

  return ClientSyncer(
    userId: userId,
    feed: ClientFeed(ref.watch(apiClientProvider)),
    store: ref.watch(clientStoreProvider),
    isSignedIn: () => tokens.hasToken && tokens.token == token,
  );
});

/// How often an open app asks whether the client list changed.
const clientCheckEvery = Duration(seconds: 30);

/// Follows the server while the app is on screen: a check as soon as it
/// opens or comes back, then one every [clientCheckEvery]. In the background
/// it does nothing at all.
///
/// Watched by `App`. Failures are dropped on purpose — the list on the phone
/// stays as it is and the next check tries again.
final clientAutoSyncProvider = Provider<void>((ref) {
  final syncer = ref.watch(clientSyncerProvider);
  if (syncer == null) return;

  Timer? timer;

  void start() {
    // Already on: coming back from `inactive` (the notification shade, a
    // permission dialog) is not a return to the app.
    if (timer != null) return;

    syncer.request().ignore();
    timer = Timer.periodic(
      clientCheckEvery,
      (_) => syncer.request(scheduled: true).ignore(),
    );
  }

  void stop() {
    timer?.cancel();
    timer = null;
  }

  void follow(AppLifecycleState state) => switch (state) {
    AppLifecycleState.resumed => start(),
    AppLifecycleState.inactive => null,
    AppLifecycleState.hidden ||
    AppLifecycleState.paused ||
    AppLifecycleState.detached => stop(),
  };

  final listener = AppLifecycleListener(onStateChange: follow);
  ref.onDispose(() {
    stop();
    listener.dispose();
  });

  // Null until the platform first reports a state, which is at launch.
  follow(WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed);
});
