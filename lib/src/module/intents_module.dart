import 'package:flutter/services.dart';
import 'package:zuraffa_core/zuraffa_core.dart';

import '../application/intents_use_cases.dart';
import '../domain/intents/intents_port.dart';
import '../platform/zuraffa_intents_platform.dart';

/// The v8 module of the intents seam.
///
/// It is a composition unit, not a service locator: the port is injected
/// (the method-channel platform by default), and [start] exposes the use
/// cases built over it. Nothing reaches into a global to resolve a
/// dependency.
final class IntentsModule extends ZfaModule {
  IntentsModule({IntentsPort? port})
    : _port = port ?? MethodChannelZuraffaIntentsPlatform(),
      _ownsPort = port == null;

  /// The stable module id the bootstrap orders by.
  static const String moduleId = 'zuraffa_intents';

  IntentsPort _port;
  final bool _ownsPort;
  IntentsUseCases? _useCases;
  bool _started = false;

  /// The use cases this module exposes after [start], null before it.
  IntentsUseCases? get useCases => _useCases;

  /// The injected port.
  IntentsPort get port => _port;

  /// Whether [start] ran and [stop] did not.
  bool get isStarted => _started;

  @override
  String get id => moduleId;

  @override
  Set<String> get dependsOn => const <String>{};

  // The seam owns no `@ZorphyEntity` (SharedMedia is a value payload, not a
  // durable entity), so there is no descriptor to register in the store
  // registry. The override documents the decision instead of leaving it
  // implicit.
  @override
  void registerDescriptors(ZfaTypeRegistry registry) {}

  @override
  void configure(ZfaBootstrapBuilder builder) {
    builder.registerFailureClassifier(_classify);
  }

  static AppFailure? _classify(Object error, StackTrace? stackTrace) {
    if (error is MissingPluginException) {
      return IntentsFailure.unsupportedPlatform();
    }
    return null;
  }

  @override
  Future<Result<void, AppFailure>> start(ZfaContext context) async {
    final abort = context.abortFailure;
    if (abort != null) return Err<void, AppFailure>(abort);
    if (_started) return const Ok<void, AppFailure>(null);
    final port = _port;
    if (port is ZuraffaIntentsPlatform) {
      ZuraffaIntentsPlatform.instance = port;
    }
    _useCases = IntentsUseCases(port);
    _started = true;
    return const Ok<void, AppFailure>(null);
  }

  @override
  Future<void> stop() async {
    if (!_started) return;
    _started = false;
    _useCases = null;
    final port = _port;
    // Only a port the module minted is released through the registry: an
    // injected port belongs to its caller. `reset()` disposes the port it
    // forgets and mints a fresh replacement through the registry, so _port
    // is re-pointed at that same fresh instance: between stop() and start()
    // the two stay coherent and start() re-registers the identical object.
    if (_ownsPort &&
        port is ZuraffaIntentsPlatform &&
        identical(ZuraffaIntentsPlatform.instance, port)) {
      await ZuraffaIntentsPlatform.reset();
      _port = ZuraffaIntentsPlatform.instance;
    }
  }
}
