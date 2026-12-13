// dart format width=80
part of 'share_command.dart';

// ignore_for_file: UNNECESSARY_CAST
// ignore_for_file: type=lint
String _boundaryDescribe(Object? value) {
  if (value == null) return 'null';
  final text = value.toString();
  final clipped = text.length > 60 ? '${text.substring(0, 60)}…' : text;
  return '${value.runtimeType} ("$clipped")';
}

T? _boundaryAs<T>(Object? value, String path, List<FieldViolation> violations) {
  if (value is T) return value;
  violations.add(
    FieldViolation(
      path: path,
      expected: '$T',
      actual: _boundaryDescribe(value),
    ),
  );
  return null;
}

Map<String, Object?>? _boundaryObject(
  Object? value,
  String path,
  List<FieldViolation> violations,
) {
  if (value is Map<String, Object?>) return value;
  violations.add(
    FieldViolation(
      path: path,
      expected: 'Map<String, Object?>',
      actual: _boundaryDescribe(value),
    ),
  );
  return null;
}

List<Object?>? _boundaryList(
  Object? value,
  String path,
  List<FieldViolation> violations,
) {
  if (value is List<Object?>) return value;
  if (value is List) return List<Object?>.of(value);
  violations.add(
    FieldViolation(
      path: path,
      expected: 'List<Object?>',
      actual: _boundaryDescribe(value),
    ),
  );
  return null;
}

sealed class ShareCommand
    implements
        ZorphyIntentBase,
        ZorphyBoundedWireEncodable,
        ZorphyIntentDigestible {
  ShareCommand({required this.commandId});

  final String commandId;

  static const ZorphyIntentDescriptor<ShareCommand> descriptor =
      _ShareCommandDescriptor._();

  static ZorphyBoundaryResult<ShareCommand> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
    int depth = 0,
    int maxDepth = 64,
  }) {
    final Object? tag = raw['kind'];
    if (tag is String) {
      switch (tag) {
        case 'receive_initial_share_command':
          return ReceiveInitialShareCommand.fromWire(
            raw,
            mode: mode,
            depth: depth,
            maxDepth: maxDepth,
          ).fold<ZorphyBoundaryResult<ShareCommand>>(
            (value) => BoundaryOk<ShareCommand>(value),
            (error) => BoundaryErr<ShareCommand>(
              targetType: error.targetType,
              violations: error.violations,
            ),
          );
        case 'reset_initial_share_command':
          return ResetInitialShareCommand.fromWire(
            raw,
            mode: mode,
            depth: depth,
            maxDepth: maxDepth,
          ).fold<ZorphyBoundaryResult<ShareCommand>>(
            (value) => BoundaryOk<ShareCommand>(value),
            (error) => BoundaryErr<ShareCommand>(
              targetType: error.targetType,
              violations: error.violations,
            ),
          );
        case 'watch_shares_command':
          return WatchSharesCommand.fromWire(
            raw,
            mode: mode,
            depth: depth,
            maxDepth: maxDepth,
          ).fold<ZorphyBoundaryResult<ShareCommand>>(
            (value) => BoundaryOk<ShareCommand>(value),
            (error) => BoundaryErr<ShareCommand>(
              targetType: error.targetType,
              violations: error.violations,
            ),
          );
        case 'record_sent_message_command':
          return RecordSentMessageCommand.fromWire(
            raw,
            mode: mode,
            depth: depth,
            maxDepth: maxDepth,
          ).fold<ZorphyBoundaryResult<ShareCommand>>(
            (value) => BoundaryOk<ShareCommand>(value),
            (error) => BoundaryErr<ShareCommand>(
              targetType: error.targetType,
              violations: error.violations,
            ),
          );
        case 'share_text_command':
          return ShareTextCommand.fromWire(
            raw,
            mode: mode,
            depth: depth,
            maxDepth: maxDepth,
          ).fold<ZorphyBoundaryResult<ShareCommand>>(
            (value) => BoundaryOk<ShareCommand>(value),
            (error) => BoundaryErr<ShareCommand>(
              targetType: error.targetType,
              violations: error.violations,
            ),
          );
        case 'share_files_command':
          return ShareFilesCommand.fromWire(
            raw,
            mode: mode,
            depth: depth,
            maxDepth: maxDepth,
          ).fold<ZorphyBoundaryResult<ShareCommand>>(
            (value) => BoundaryOk<ShareCommand>(value),
            (error) => BoundaryErr<ShareCommand>(
              targetType: error.targetType,
              violations: error.violations,
            ),
          );
      }
    }
    return BoundaryErr<ShareCommand>(
      targetType: 'ShareCommand',
      violations: <FieldViolation>[
        FieldViolation(
          path: '/kind',
          expected: 'String (one of: receive_initial_share_command, reset_initial_share_command, watch_shares_command, record_sent_message_command, share_text_command, share_files_command)',
          actual: _boundaryDescribe(tag),
        ),
      ],
    );
  }

  String get intentName => r'ShareCommand';

  bool get replaySafe => true;

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding $intentName',
      );
    }
    return <String, Object?>{
      'kind': 'share_command',
      'commandId': this.commandId,
    };
  }

  String intentDigest() =>
      ZorphyIntentDigest.compute(intentName, {'commandId': this.commandId});
}

class ReceiveInitialShareCommand
    implements
        ZorphyIntentBase,
        ZorphyBoundedWireEncodable,
        ZorphyIntentDigestible,
        ShareCommand {
  ReceiveInitialShareCommand({required this.commandId});

  final String commandId;

  static const ZorphyIntentDescriptor<ReceiveInitialShareCommand> descriptor =
      _ReceiveInitialShareCommandDescriptor._();

  static ZorphyBoundaryResult<ReceiveInitialShareCommand> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
    int depth = 0,
    int maxDepth = 64,
  }) {
    final violations = <FieldViolation>[];
    var rawMap = raw;
    final persistedVersion = rawMap['schemaVersion'] ?? 1;
    if (persistedVersion is! int) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion > 1) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int <= 1',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion < 1) {
      rawMap = rawMap;
    }
    if (rawMap.containsKey('schemaVersion')) {
      rawMap = Map<String, Object?>.of(rawMap)..remove('schemaVersion');
    }
    if (depth > maxDepth) {
      return BoundaryErr<ReceiveInitialShareCommand>(
        targetType: 'ReceiveInitialShareCommand',
        violations: <FieldViolation>[
          FieldViolation(
            path: '',
            expected: 'depth <= $maxDepth',
            actual: 'depth $depth',
            code: 'max_depth_exceeded',
          ),
        ],
      );
    }
    if (mode == ZorphyWireMode.strict) {
      for (final key in rawMap.keys) {
        if (!<String>{'commandId', 'kind'}.contains(key)) {
          violations.add(
            FieldViolation(
              path: '/${ZorphyPatchWire.pointerToken(key)}',
              expected: 'a declared field',
              actual: 'unknown key',
              code: 'unknown_field',
            ),
          );
        }
      }
    }
    final Object? raw_commandId = rawMap['commandId'];
    final String? _commandId = _boundaryAs<String>(
      raw_commandId,
      '/commandId',
      violations,
    );
    if (violations.isNotEmpty) {
      return BoundaryErr<ReceiveInitialShareCommand>(
        targetType: 'ReceiveInitialShareCommand',
        violations: violations,
      );
    }
    return BoundaryOk<ReceiveInitialShareCommand>(
      ReceiveInitialShareCommand(commandId: _commandId!),
    );
  }

  String get intentName => r'ReceiveInitialShareCommand';

  bool get replaySafe => true;

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding $intentName',
      );
    }
    return <String, Object?>{
      'kind': 'receive_initial_share_command',
      'commandId': this.commandId,
    };
  }

  String intentDigest() =>
      ZorphyIntentDigest.compute(intentName, {'commandId': this.commandId});
}

class ResetInitialShareCommand
    implements
        ZorphyIntentBase,
        ZorphyBoundedWireEncodable,
        ZorphyIntentDigestible,
        ShareCommand {
  ResetInitialShareCommand({required this.commandId});

  final String commandId;

  static const ZorphyIntentDescriptor<ResetInitialShareCommand> descriptor =
      _ResetInitialShareCommandDescriptor._();

  static ZorphyBoundaryResult<ResetInitialShareCommand> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
    int depth = 0,
    int maxDepth = 64,
  }) {
    final violations = <FieldViolation>[];
    var rawMap = raw;
    final persistedVersion = rawMap['schemaVersion'] ?? 1;
    if (persistedVersion is! int) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion > 1) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int <= 1',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion < 1) {
      rawMap = rawMap;
    }
    if (rawMap.containsKey('schemaVersion')) {
      rawMap = Map<String, Object?>.of(rawMap)..remove('schemaVersion');
    }
    if (depth > maxDepth) {
      return BoundaryErr<ResetInitialShareCommand>(
        targetType: 'ResetInitialShareCommand',
        violations: <FieldViolation>[
          FieldViolation(
            path: '',
            expected: 'depth <= $maxDepth',
            actual: 'depth $depth',
            code: 'max_depth_exceeded',
          ),
        ],
      );
    }
    if (mode == ZorphyWireMode.strict) {
      for (final key in rawMap.keys) {
        if (!<String>{'commandId', 'kind'}.contains(key)) {
          violations.add(
            FieldViolation(
              path: '/${ZorphyPatchWire.pointerToken(key)}',
              expected: 'a declared field',
              actual: 'unknown key',
              code: 'unknown_field',
            ),
          );
        }
      }
    }
    final Object? raw_commandId = rawMap['commandId'];
    final String? _commandId = _boundaryAs<String>(
      raw_commandId,
      '/commandId',
      violations,
    );
    if (violations.isNotEmpty) {
      return BoundaryErr<ResetInitialShareCommand>(
        targetType: 'ResetInitialShareCommand',
        violations: violations,
      );
    }
    return BoundaryOk<ResetInitialShareCommand>(
      ResetInitialShareCommand(commandId: _commandId!),
    );
  }

  String get intentName => r'ResetInitialShareCommand';

  bool get replaySafe => true;

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding $intentName',
      );
    }
    return <String, Object?>{
      'kind': 'reset_initial_share_command',
      'commandId': this.commandId,
    };
  }

  String intentDigest() =>
      ZorphyIntentDigest.compute(intentName, {'commandId': this.commandId});
}

class WatchSharesCommand
    implements
        ZorphyIntentBase,
        ZorphyBoundedWireEncodable,
        ZorphyIntentDigestible,
        ShareCommand {
  WatchSharesCommand({required this.commandId});

  final String commandId;

  static const ZorphyIntentDescriptor<WatchSharesCommand> descriptor =
      _WatchSharesCommandDescriptor._();

  static ZorphyBoundaryResult<WatchSharesCommand> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
    int depth = 0,
    int maxDepth = 64,
  }) {
    final violations = <FieldViolation>[];
    var rawMap = raw;
    final persistedVersion = rawMap['schemaVersion'] ?? 1;
    if (persistedVersion is! int) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion > 1) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int <= 1',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion < 1) {
      rawMap = rawMap;
    }
    if (rawMap.containsKey('schemaVersion')) {
      rawMap = Map<String, Object?>.of(rawMap)..remove('schemaVersion');
    }
    if (depth > maxDepth) {
      return BoundaryErr<WatchSharesCommand>(
        targetType: 'WatchSharesCommand',
        violations: <FieldViolation>[
          FieldViolation(
            path: '',
            expected: 'depth <= $maxDepth',
            actual: 'depth $depth',
            code: 'max_depth_exceeded',
          ),
        ],
      );
    }
    if (mode == ZorphyWireMode.strict) {
      for (final key in rawMap.keys) {
        if (!<String>{'commandId', 'kind'}.contains(key)) {
          violations.add(
            FieldViolation(
              path: '/${ZorphyPatchWire.pointerToken(key)}',
              expected: 'a declared field',
              actual: 'unknown key',
              code: 'unknown_field',
            ),
          );
        }
      }
    }
    final Object? raw_commandId = rawMap['commandId'];
    final String? _commandId = _boundaryAs<String>(
      raw_commandId,
      '/commandId',
      violations,
    );
    if (violations.isNotEmpty) {
      return BoundaryErr<WatchSharesCommand>(
        targetType: 'WatchSharesCommand',
        violations: violations,
      );
    }
    return BoundaryOk<WatchSharesCommand>(
      WatchSharesCommand(commandId: _commandId!),
    );
  }

  String get intentName => r'WatchSharesCommand';

  bool get replaySafe => true;

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding $intentName',
      );
    }
    return <String, Object?>{
      'kind': 'watch_shares_command',
      'commandId': this.commandId,
    };
  }

  String intentDigest() =>
      ZorphyIntentDigest.compute(intentName, {'commandId': this.commandId});
}

class RecordSentMessageCommand
    implements
        ZorphyIntentBase,
        ZorphyBoundedWireEncodable,
        ZorphyIntentDigestible,
        ShareCommand {
  RecordSentMessageCommand({
    required this.conversationIdentifier,
    required this.conversationName,
    this.conversationImageFilePath,
    this.serviceName,
    required this.commandId,
  });

  final String conversationIdentifier;

  final String conversationName;

  final String? conversationImageFilePath;

  final String? serviceName;

  final String commandId;

  static const ZorphyIntentDescriptor<RecordSentMessageCommand> descriptor =
      _RecordSentMessageCommandDescriptor._();

  static ZorphyBoundaryResult<RecordSentMessageCommand> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
    int depth = 0,
    int maxDepth = 64,
  }) {
    final violations = <FieldViolation>[];
    var rawMap = raw;
    final persistedVersion = rawMap['schemaVersion'] ?? 1;
    if (persistedVersion is! int) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion > 1) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int <= 1',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion < 1) {
      rawMap = rawMap;
    }
    if (rawMap.containsKey('schemaVersion')) {
      rawMap = Map<String, Object?>.of(rawMap)..remove('schemaVersion');
    }
    if (depth > maxDepth) {
      return BoundaryErr<RecordSentMessageCommand>(
        targetType: 'RecordSentMessageCommand',
        violations: <FieldViolation>[
          FieldViolation(
            path: '',
            expected: 'depth <= $maxDepth',
            actual: 'depth $depth',
            code: 'max_depth_exceeded',
          ),
        ],
      );
    }
    if (mode == ZorphyWireMode.strict) {
      for (final key in rawMap.keys) {
        if (!<String>{
          'conversationIdentifier',
          'conversationName',
          'conversationImageFilePath',
          'serviceName',
          'commandId',
          'kind',
        }.contains(key)) {
          violations.add(
            FieldViolation(
              path: '/${ZorphyPatchWire.pointerToken(key)}',
              expected: 'a declared field',
              actual: 'unknown key',
              code: 'unknown_field',
            ),
          );
        }
      }
    }
    final Object? raw_conversationIdentifier = rawMap['conversationIdentifier'];
    final String? _conversationIdentifier = _boundaryAs<String>(
      raw_conversationIdentifier,
      '/conversationIdentifier',
      violations,
    );
    final Object? raw_conversationName = rawMap['conversationName'];
    final String? _conversationName = _boundaryAs<String>(
      raw_conversationName,
      '/conversationName',
      violations,
    );
    final Object? raw_conversationImageFilePath =
        rawMap['conversationImageFilePath'];
    String? _conversationImageFilePath;
    if (raw_conversationImageFilePath != null) {
      _conversationImageFilePath = _boundaryAs<String>(
        raw_conversationImageFilePath,
        '/conversationImageFilePath',
        violations,
      );
    }
    final Object? raw_serviceName = rawMap['serviceName'];
    String? _serviceName;
    if (raw_serviceName != null) {
      _serviceName = _boundaryAs<String>(
        raw_serviceName,
        '/serviceName',
        violations,
      );
    }
    final Object? raw_commandId = rawMap['commandId'];
    final String? _commandId = _boundaryAs<String>(
      raw_commandId,
      '/commandId',
      violations,
    );
    if (violations.isNotEmpty) {
      return BoundaryErr<RecordSentMessageCommand>(
        targetType: 'RecordSentMessageCommand',
        violations: violations,
      );
    }
    return BoundaryOk<RecordSentMessageCommand>(
      RecordSentMessageCommand(
        conversationIdentifier: _conversationIdentifier!,
        conversationName: _conversationName!,
        conversationImageFilePath: _conversationImageFilePath,
        serviceName: _serviceName,
        commandId: _commandId!,
      ),
    );
  }

  String get intentName => r'RecordSentMessageCommand';

  bool get replaySafe => false;

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding $intentName',
      );
    }
    return <String, Object?>{
      'kind': 'record_sent_message_command',
      'conversationIdentifier': this.conversationIdentifier,
      'conversationName': this.conversationName,
      'conversationImageFilePath': (() {
        final _conversationImageFilePath = this.conversationImageFilePath;
        return _conversationImageFilePath == null
            ? null
            : _conversationImageFilePath;
      })(),
      'serviceName': (() {
        final _serviceName = this.serviceName;
        return _serviceName == null ? null : _serviceName;
      })(),
      'commandId': this.commandId,
    };
  }

  String intentDigest() => ZorphyIntentDigest.compute(intentName, {
    'conversationIdentifier': this.conversationIdentifier,
    'conversationName': this.conversationName,
    'conversationImageFilePath': (() {
      final _conversationImageFilePath = this.conversationImageFilePath;
      return _conversationImageFilePath == null
          ? null
          : _conversationImageFilePath;
    })(),
    'serviceName': (() {
      final _serviceName = this.serviceName;
      return _serviceName == null ? null : _serviceName;
    })(),
    'commandId': this.commandId,
  });
}

class ShareTextCommand
    implements
        ZorphyIntentBase,
        ZorphyBoundedWireEncodable,
        ZorphyIntentDigestible,
        ShareCommand {
  ShareTextCommand({required this.text, this.subject, required this.commandId});

  final String text;

  final String? subject;

  final String commandId;

  static const ZorphyIntentDescriptor<ShareTextCommand> descriptor =
      _ShareTextCommandDescriptor._();

  static ZorphyBoundaryResult<ShareTextCommand> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
    int depth = 0,
    int maxDepth = 64,
  }) {
    final violations = <FieldViolation>[];
    var rawMap = raw;
    final persistedVersion = rawMap['schemaVersion'] ?? 1;
    if (persistedVersion is! int) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion > 1) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int <= 1',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion < 1) {
      rawMap = rawMap;
    }
    if (rawMap.containsKey('schemaVersion')) {
      rawMap = Map<String, Object?>.of(rawMap)..remove('schemaVersion');
    }
    if (depth > maxDepth) {
      return BoundaryErr<ShareTextCommand>(
        targetType: 'ShareTextCommand',
        violations: <FieldViolation>[
          FieldViolation(
            path: '',
            expected: 'depth <= $maxDepth',
            actual: 'depth $depth',
            code: 'max_depth_exceeded',
          ),
        ],
      );
    }
    if (mode == ZorphyWireMode.strict) {
      for (final key in rawMap.keys) {
        if (!<String>{'text', 'subject', 'commandId', 'kind'}.contains(key)) {
          violations.add(
            FieldViolation(
              path: '/${ZorphyPatchWire.pointerToken(key)}',
              expected: 'a declared field',
              actual: 'unknown key',
              code: 'unknown_field',
            ),
          );
        }
      }
    }
    final Object? raw_text = rawMap['text'];
    final String? _text = _boundaryAs<String>(raw_text, '/text', violations);
    final Object? raw_subject = rawMap['subject'];
    String? _subject;
    if (raw_subject != null) {
      _subject = _boundaryAs<String>(raw_subject, '/subject', violations);
    }
    final Object? raw_commandId = rawMap['commandId'];
    final String? _commandId = _boundaryAs<String>(
      raw_commandId,
      '/commandId',
      violations,
    );
    if (violations.isNotEmpty) {
      return BoundaryErr<ShareTextCommand>(
        targetType: 'ShareTextCommand',
        violations: violations,
      );
    }
    return BoundaryOk<ShareTextCommand>(
      ShareTextCommand(text: _text!, subject: _subject, commandId: _commandId!),
    );
  }

  String get intentName => r'ShareTextCommand';

  bool get replaySafe => false;

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding $intentName',
      );
    }
    return <String, Object?>{
      'kind': 'share_text_command',
      'text': this.text,
      'subject': (() {
        final _subject = this.subject;
        return _subject == null ? null : _subject;
      })(),
      'commandId': this.commandId,
    };
  }

  String intentDigest() => ZorphyIntentDigest.compute(intentName, {
    'text': this.text,
    'subject': (() {
      final _subject = this.subject;
      return _subject == null ? null : _subject;
    })(),
    'commandId': this.commandId,
  });
}

class ShareFilesCommand
    implements
        ZorphyIntentBase,
        ZorphyBoundedWireEncodable,
        ZorphyIntentDigestible,
        ShareCommand {
  ShareFilesCommand({
    required this.files,
    required this.mimeHints,
    this.subject,
    required this.commandId,
  });

  final List<String> files;

  final Map<String, String> mimeHints;

  final String? subject;

  final String commandId;

  static const ZorphyIntentDescriptor<ShareFilesCommand> descriptor =
      _ShareFilesCommandDescriptor._();

  static ZorphyBoundaryResult<ShareFilesCommand> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
    int depth = 0,
    int maxDepth = 64,
  }) {
    final violations = <FieldViolation>[];
    var rawMap = raw;
    final persistedVersion = rawMap['schemaVersion'] ?? 1;
    if (persistedVersion is! int) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion > 1) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int <= 1',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion < 1) {
      rawMap = rawMap;
    }
    if (rawMap.containsKey('schemaVersion')) {
      rawMap = Map<String, Object?>.of(rawMap)..remove('schemaVersion');
    }
    if (depth > maxDepth) {
      return BoundaryErr<ShareFilesCommand>(
        targetType: 'ShareFilesCommand',
        violations: <FieldViolation>[
          FieldViolation(
            path: '',
            expected: 'depth <= $maxDepth',
            actual: 'depth $depth',
            code: 'max_depth_exceeded',
          ),
        ],
      );
    }
    if (mode == ZorphyWireMode.strict) {
      for (final key in rawMap.keys) {
        if (!<String>{
          'files',
          'mimeHints',
          'subject',
          'commandId',
          'kind',
        }.contains(key)) {
          violations.add(
            FieldViolation(
              path: '/${ZorphyPatchWire.pointerToken(key)}',
              expected: 'a declared field',
              actual: 'unknown key',
              code: 'unknown_field',
            ),
          );
        }
      }
    }
    final Object? raw_files = rawMap['files'];
    List<String>? _files;
    final list_files = _boundaryList(raw_files, '/files', violations);
    if (list_files != null) {
      final decoded_files = <String>[];
      for (var i = 0; i < list_files.length; i++) {
        final path_files = '/files' + '[$i]';
        final element_files = _boundaryAs<String>(
          list_files[i],
          path_files,
          violations,
        );
        if (element_files != null) {
          decoded_files.add(element_files);
        }
      }
      _files = decoded_files;
    }
    final Object? raw_mimeHints = rawMap['mimeHints'];
    Map<String, String>? _mimeHints;
    final map_mimeHints = _boundaryObject(
      raw_mimeHints,
      '/mimeHints',
      violations,
    );
    if (map_mimeHints != null) {
      final decoded_mimeHints = <String, String>{};
      for (final entry in map_mimeHints.entries) {
        final path_mimeHints =
            '/mimeHints' + '/' + ZorphyPatchWire.pointerToken(entry.key);
        final element_mimeHints = _boundaryAs<String>(
          map_mimeHints[entry.key],
          path_mimeHints,
          violations,
        );
        if (element_mimeHints != null) {
          decoded_mimeHints[entry.key] = element_mimeHints;
        }
      }
      _mimeHints = decoded_mimeHints;
    }
    final Object? raw_subject = rawMap['subject'];
    String? _subject;
    if (raw_subject != null) {
      _subject = _boundaryAs<String>(raw_subject, '/subject', violations);
    }
    final Object? raw_commandId = rawMap['commandId'];
    final String? _commandId = _boundaryAs<String>(
      raw_commandId,
      '/commandId',
      violations,
    );
    if (violations.isNotEmpty) {
      return BoundaryErr<ShareFilesCommand>(
        targetType: 'ShareFilesCommand',
        violations: violations,
      );
    }
    return BoundaryOk<ShareFilesCommand>(
      ShareFilesCommand(
        files: _files!,
        mimeHints: _mimeHints!,
        subject: _subject,
        commandId: _commandId!,
      ),
    );
  }

  String get intentName => r'ShareFilesCommand';

  bool get replaySafe => false;

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding $intentName',
      );
    }
    return <String, Object?>{
      'kind': 'share_files_command',
      'files': this.files,
      'mimeHints': this.mimeHints,
      'subject': (() {
        final _subject = this.subject;
        return _subject == null ? null : _subject;
      })(),
      'commandId': this.commandId,
    };
  }

  String intentDigest() => ZorphyIntentDigest.compute(intentName, {
    'files': this.files,
    'mimeHints': this.mimeHints,
    'subject': (() {
      final _subject = this.subject;
      return _subject == null ? null : _subject;
    })(),
    'commandId': this.commandId,
  });
}

class _ShareCommandDescriptor implements ZorphyIntentDescriptor<ShareCommand> {
  const _ShareCommandDescriptor._();

  String get intentName => r'ShareCommand';

  bool get replaySafe => true;

  String get discriminator => r'kind';

  ZorphyBoundaryResult<ShareCommand> fromWire(Map<String, Object?> raw) {
    return fromWireWith(raw, const <Type, Object? Function(Object?)>{});
  }

  ZorphyBoundaryResult<ShareCommand> fromWireWith(
    Map<String, Object?> raw,
    Map<Type, Object? Function(Object?)> decoders,
  ) {
    final Object? tag = raw['kind'];
    return ShareCommand.fromWire(raw);
  }
}

class _ReceiveInitialShareCommandDescriptor
    implements ZorphyIntentDescriptor<ReceiveInitialShareCommand> {
  const _ReceiveInitialShareCommandDescriptor._();

  String get intentName => r'ReceiveInitialShareCommand';

  bool get replaySafe => true;

  String get discriminator => r'kind';

  ZorphyBoundaryResult<ReceiveInitialShareCommand> fromWire(
    Map<String, Object?> raw,
  ) {
    return fromWireWith(raw, const <Type, Object? Function(Object?)>{});
  }

  ZorphyBoundaryResult<ReceiveInitialShareCommand> fromWireWith(
    Map<String, Object?> raw,
    Map<Type, Object? Function(Object?)> decoders,
  ) {
    return ReceiveInitialShareCommand.fromWire(raw);
  }
}

class _ResetInitialShareCommandDescriptor
    implements ZorphyIntentDescriptor<ResetInitialShareCommand> {
  const _ResetInitialShareCommandDescriptor._();

  String get intentName => r'ResetInitialShareCommand';

  bool get replaySafe => true;

  String get discriminator => r'kind';

  ZorphyBoundaryResult<ResetInitialShareCommand> fromWire(
    Map<String, Object?> raw,
  ) {
    return fromWireWith(raw, const <Type, Object? Function(Object?)>{});
  }

  ZorphyBoundaryResult<ResetInitialShareCommand> fromWireWith(
    Map<String, Object?> raw,
    Map<Type, Object? Function(Object?)> decoders,
  ) {
    return ResetInitialShareCommand.fromWire(raw);
  }
}

class _WatchSharesCommandDescriptor
    implements ZorphyIntentDescriptor<WatchSharesCommand> {
  const _WatchSharesCommandDescriptor._();

  String get intentName => r'WatchSharesCommand';

  bool get replaySafe => true;

  String get discriminator => r'kind';

  ZorphyBoundaryResult<WatchSharesCommand> fromWire(Map<String, Object?> raw) {
    return fromWireWith(raw, const <Type, Object? Function(Object?)>{});
  }

  ZorphyBoundaryResult<WatchSharesCommand> fromWireWith(
    Map<String, Object?> raw,
    Map<Type, Object? Function(Object?)> decoders,
  ) {
    return WatchSharesCommand.fromWire(raw);
  }
}

class _RecordSentMessageCommandDescriptor
    implements ZorphyIntentDescriptor<RecordSentMessageCommand> {
  const _RecordSentMessageCommandDescriptor._();

  String get intentName => r'RecordSentMessageCommand';

  bool get replaySafe => false;

  String get discriminator => r'kind';

  ZorphyBoundaryResult<RecordSentMessageCommand> fromWire(
    Map<String, Object?> raw,
  ) {
    return fromWireWith(raw, const <Type, Object? Function(Object?)>{});
  }

  ZorphyBoundaryResult<RecordSentMessageCommand> fromWireWith(
    Map<String, Object?> raw,
    Map<Type, Object? Function(Object?)> decoders,
  ) {
    return RecordSentMessageCommand.fromWire(raw);
  }
}

class _ShareTextCommandDescriptor
    implements ZorphyIntentDescriptor<ShareTextCommand> {
  const _ShareTextCommandDescriptor._();

  String get intentName => r'ShareTextCommand';

  bool get replaySafe => false;

  String get discriminator => r'kind';

  ZorphyBoundaryResult<ShareTextCommand> fromWire(Map<String, Object?> raw) {
    return fromWireWith(raw, const <Type, Object? Function(Object?)>{});
  }

  ZorphyBoundaryResult<ShareTextCommand> fromWireWith(
    Map<String, Object?> raw,
    Map<Type, Object? Function(Object?)> decoders,
  ) {
    return ShareTextCommand.fromWire(raw);
  }
}

class _ShareFilesCommandDescriptor
    implements ZorphyIntentDescriptor<ShareFilesCommand> {
  const _ShareFilesCommandDescriptor._();

  String get intentName => r'ShareFilesCommand';

  bool get replaySafe => false;

  String get discriminator => r'kind';

  ZorphyBoundaryResult<ShareFilesCommand> fromWire(Map<String, Object?> raw) {
    return fromWireWith(raw, const <Type, Object? Function(Object?)>{});
  }

  ZorphyBoundaryResult<ShareFilesCommand> fromWireWith(
    Map<String, Object?> raw,
    Map<Type, Object? Function(Object?)> decoders,
  ) {
    return ShareFilesCommand.fromWire(raw);
  }
}

class ShareCommandMockData {
  ShareCommandMockData._();

  static ShareCommand single({int seed = 0, int depth = 0}) {
    return switch (seed % 6) {
      0 => ReceiveInitialShareCommandMockData.single(seed: seed, depth: depth),
      1 => ResetInitialShareCommandMockData.single(seed: seed, depth: depth),
      2 => WatchSharesCommandMockData.single(seed: seed, depth: depth),
      3 => RecordSentMessageCommandMockData.single(seed: seed, depth: depth),
      4 => ShareTextCommandMockData.single(seed: seed, depth: depth),
      5 => ShareFilesCommandMockData.single(seed: seed, depth: depth),
      _ => throw StateError('seed outside the rotation'),
    };
  }

  static ShareCommand? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<ShareCommand> list({int count = 10}) {
    return List<ShareCommand>.generate(count, (index) => single(seed: index));
  }
}

class ShareCommandWireFixtures {
  ShareCommandWireFixtures._();

  static Map<String, Object?> validMap({int seed = 0}) {
    return ShareCommandMockData.single(seed: seed).toWire();
  }

  static List<Map<String, Object?>> corruptMaps() {
    final base = validMap();
    final maps = <Map<String, Object?>>[];
    maps.add(
      Map<String, Object?>.of(base)..remove('kind'),
    ); // missing discriminator
    maps.add(
      Map<String, Object?>.of(base)..['kind'] = '__unknown_discriminator__',
    ); // unknown discriminator
    maps.add(Map<String, Object?>.of(base)..remove('commandId'));
    maps.add(Map<String, Object?>.of(base)..['commandId'] = 12345);
    final base1 = validMap(seed: 1);
    maps.add(Map<String, Object?>.of(base1)..remove('commandId'));
    maps.add(Map<String, Object?>.of(base1)..['commandId'] = 12345);
    final base2 = validMap(seed: 2);
    maps.add(Map<String, Object?>.of(base2)..remove('commandId'));
    maps.add(Map<String, Object?>.of(base2)..['commandId'] = 12345);
    final base3 = validMap(seed: 3);
    maps.add(Map<String, Object?>.of(base3)..remove('conversationIdentifier'));
    maps.add(
      Map<String, Object?>.of(base3)..['conversationIdentifier'] = 12345,
    );
    maps.add(Map<String, Object?>.of(base3)..remove('conversationName'));
    maps.add(Map<String, Object?>.of(base3)..['conversationName'] = 12345);
    maps.add(
      Map<String, Object?>.of(base3)..['conversationImageFilePath'] = 12345,
    );
    maps.add(Map<String, Object?>.of(base3)..['serviceName'] = 12345);
    maps.add(Map<String, Object?>.of(base3)..remove('commandId'));
    maps.add(Map<String, Object?>.of(base3)..['commandId'] = 12345);
    final base4 = validMap(seed: 4);
    maps.add(Map<String, Object?>.of(base4)..remove('text'));
    maps.add(Map<String, Object?>.of(base4)..['text'] = 12345);
    maps.add(Map<String, Object?>.of(base4)..['subject'] = 12345);
    maps.add(Map<String, Object?>.of(base4)..remove('commandId'));
    maps.add(Map<String, Object?>.of(base4)..['commandId'] = 12345);
    final base5 = validMap(seed: 5);
    maps.add(Map<String, Object?>.of(base5)..remove('files'));
    maps.add(Map<String, Object?>.of(base5)..['files'] = 'not-a-list');
    maps.add(Map<String, Object?>.of(base5)..remove('mimeHints'));
    maps.add(Map<String, Object?>.of(base5)..['mimeHints'] = 'not-a-map');
    maps.add(Map<String, Object?>.of(base5)..['subject'] = 12345);
    maps.add(Map<String, Object?>.of(base5)..remove('commandId'));
    maps.add(Map<String, Object?>.of(base5)..['commandId'] = 12345);
    return maps;
  }
}

class ReceiveInitialShareCommandMockData {
  ReceiveInitialShareCommandMockData._();

  static ReceiveInitialShareCommand single({int seed = 0, int depth = 0}) {
    return ReceiveInitialShareCommand(commandId: 'commandid-${seed}');
  }

  static ReceiveInitialShareCommand? maybeSingle({
    int seed = 0,
    int depth = 0,
  }) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<ReceiveInitialShareCommand> list({int count = 10}) {
    return List<ReceiveInitialShareCommand>.generate(
      count,
      (index) => single(seed: index),
    );
  }
}

class ReceiveInitialShareCommandWireFixtures {
  ReceiveInitialShareCommandWireFixtures._();

  static Map<String, Object?> validMap({int seed = 0}) {
    return ReceiveInitialShareCommandMockData.single(seed: seed).toWire();
  }

  static List<Map<String, Object?>> corruptMaps() {
    final base = validMap();
    final maps = <Map<String, Object?>>[];
    maps.add(Map<String, Object?>.of(base)..remove('commandId'));
    maps.add(Map<String, Object?>.of(base)..['commandId'] = 12345);
    return maps;
  }
}

class ResetInitialShareCommandMockData {
  ResetInitialShareCommandMockData._();

  static ResetInitialShareCommand single({int seed = 0, int depth = 0}) {
    return ResetInitialShareCommand(commandId: 'commandid-${seed}');
  }

  static ResetInitialShareCommand? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<ResetInitialShareCommand> list({int count = 10}) {
    return List<ResetInitialShareCommand>.generate(
      count,
      (index) => single(seed: index),
    );
  }
}

class ResetInitialShareCommandWireFixtures {
  ResetInitialShareCommandWireFixtures._();

  static Map<String, Object?> validMap({int seed = 0}) {
    return ResetInitialShareCommandMockData.single(seed: seed).toWire();
  }

  static List<Map<String, Object?>> corruptMaps() {
    final base = validMap();
    final maps = <Map<String, Object?>>[];
    maps.add(Map<String, Object?>.of(base)..remove('commandId'));
    maps.add(Map<String, Object?>.of(base)..['commandId'] = 12345);
    return maps;
  }
}

class WatchSharesCommandMockData {
  WatchSharesCommandMockData._();

  static WatchSharesCommand single({int seed = 0, int depth = 0}) {
    return WatchSharesCommand(commandId: 'commandid-${seed}');
  }

  static WatchSharesCommand? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<WatchSharesCommand> list({int count = 10}) {
    return List<WatchSharesCommand>.generate(
      count,
      (index) => single(seed: index),
    );
  }
}

class WatchSharesCommandWireFixtures {
  WatchSharesCommandWireFixtures._();

  static Map<String, Object?> validMap({int seed = 0}) {
    return WatchSharesCommandMockData.single(seed: seed).toWire();
  }

  static List<Map<String, Object?>> corruptMaps() {
    final base = validMap();
    final maps = <Map<String, Object?>>[];
    maps.add(Map<String, Object?>.of(base)..remove('commandId'));
    maps.add(Map<String, Object?>.of(base)..['commandId'] = 12345);
    return maps;
  }
}

class RecordSentMessageCommandMockData {
  RecordSentMessageCommandMockData._();

  static RecordSentMessageCommand single({int seed = 0, int depth = 0}) {
    return RecordSentMessageCommand(
      conversationIdentifier: 'conversationidentifier-${seed}',
      conversationName: 'conversationname-${seed}',
      conversationImageFilePath: 'conversationimagefilepath-${seed}',
      serviceName: 'servicename-${seed}',
      commandId: 'commandid-${seed}',
    );
  }

  static RecordSentMessageCommand? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<RecordSentMessageCommand> list({int count = 10}) {
    return List<RecordSentMessageCommand>.generate(
      count,
      (index) => single(seed: index),
    );
  }
}

class RecordSentMessageCommandWireFixtures {
  RecordSentMessageCommandWireFixtures._();

  static Map<String, Object?> validMap({int seed = 0}) {
    return RecordSentMessageCommandMockData.single(seed: seed).toWire();
  }

  static List<Map<String, Object?>> corruptMaps() {
    final base = validMap();
    final maps = <Map<String, Object?>>[];
    maps.add(Map<String, Object?>.of(base)..remove('conversationIdentifier'));
    maps.add(Map<String, Object?>.of(base)..['conversationIdentifier'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('conversationName'));
    maps.add(Map<String, Object?>.of(base)..['conversationName'] = 12345);
    maps.add(
      Map<String, Object?>.of(base)..['conversationImageFilePath'] = 12345,
    );
    maps.add(Map<String, Object?>.of(base)..['serviceName'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('commandId'));
    maps.add(Map<String, Object?>.of(base)..['commandId'] = 12345);
    return maps;
  }
}

class ShareTextCommandMockData {
  ShareTextCommandMockData._();

  static ShareTextCommand single({int seed = 0, int depth = 0}) {
    return ShareTextCommand(
      text: 'text-${seed}',
      subject: 'subject-${seed}',
      commandId: 'commandid-${seed}',
    );
  }

  static ShareTextCommand? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<ShareTextCommand> list({int count = 10}) {
    return List<ShareTextCommand>.generate(
      count,
      (index) => single(seed: index),
    );
  }
}

class ShareTextCommandWireFixtures {
  ShareTextCommandWireFixtures._();

  static Map<String, Object?> validMap({int seed = 0}) {
    return ShareTextCommandMockData.single(seed: seed).toWire();
  }

  static List<Map<String, Object?>> corruptMaps() {
    final base = validMap();
    final maps = <Map<String, Object?>>[];
    maps.add(Map<String, Object?>.of(base)..remove('text'));
    maps.add(Map<String, Object?>.of(base)..['text'] = 12345);
    maps.add(Map<String, Object?>.of(base)..['subject'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('commandId'));
    maps.add(Map<String, Object?>.of(base)..['commandId'] = 12345);
    return maps;
  }
}

class ShareFilesCommandMockData {
  ShareFilesCommandMockData._();

  static ShareFilesCommand single({int seed = 0, int depth = 0}) {
    return ShareFilesCommand(
      files: ['files-${seed}'],
      mimeHints: {'mimehints-${seed}': 'mimehints-${seed}'},
      subject: 'subject-${seed}',
      commandId: 'commandid-${seed}',
    );
  }

  static ShareFilesCommand? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<ShareFilesCommand> list({int count = 10}) {
    return List<ShareFilesCommand>.generate(
      count,
      (index) => single(seed: index),
    );
  }
}

class ShareFilesCommandWireFixtures {
  ShareFilesCommandWireFixtures._();

  static Map<String, Object?> validMap({int seed = 0}) {
    return ShareFilesCommandMockData.single(seed: seed).toWire();
  }

  static List<Map<String, Object?>> corruptMaps() {
    final base = validMap();
    final maps = <Map<String, Object?>>[];
    maps.add(Map<String, Object?>.of(base)..remove('files'));
    maps.add(Map<String, Object?>.of(base)..['files'] = 'not-a-list');
    maps.add(Map<String, Object?>.of(base)..remove('mimeHints'));
    maps.add(Map<String, Object?>.of(base)..['mimeHints'] = 'not-a-map');
    maps.add(Map<String, Object?>.of(base)..['subject'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('commandId'));
    maps.add(Map<String, Object?>.of(base)..['commandId'] = 12345);
    return maps;
  }
}
