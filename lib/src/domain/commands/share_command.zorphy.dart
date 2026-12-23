// dart format width=80
part of 'share_command.dart';

// ignore_for_file: type=lint
final class _ZorphyCopyWithSentinel {
  const _ZorphyCopyWithSentinel();
}

const Object _sentinel = _ZorphyCopyWithSentinel();
bool _zorphyCopyWithIdentical(Object? a, Object? b) {
  return identical(a, b);
}

String _boundaryDescribe(Object? value) {
  if (value == null) {
    return 'null';
  }
  final text = value.toString();
  final clipped = text.length > 60 ? '${text.substring(0, 60)}…' : text;
  return '${value.runtimeType} ("$clipped")';
}

T? _boundaryAs<T>(Object? value, String path, List<FieldViolation> violations) {
  if (value is T) {
    return value;
  }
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
  if (value is Map<String, Object?>) {
    return value;
  }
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
  if (value is List<Object?>) {
    return value;
  }
  if (value is List) {
    return List<Object?>.of(value);
  }
  violations.add(
    FieldViolation(
      path: path,
      expected: 'List<Object?>',
      actual: _boundaryDescribe(value),
    ),
  );
  return null;
}

/// Typed lenses over [ReceiveInitialShareCommand] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `ReceiveInitialShareCommand.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class ReceiveInitialShareCommandLenses {
  const ReceiveInitialShareCommandLenses();

  ZorphyLens<ReceiveInitialShareCommand, String> get commandId =>
      const ZorphyLens<ReceiveInitialShareCommand, String>(
        path: ReceiveInitialShareCommand.commandIdPointer,
        get: _getCommandId,
        set: _setCommandId,
      );

  static String _getCommandId(ReceiveInitialShareCommand root) =>
      root.commandId;

  static ReceiveInitialShareCommand _setCommandId(
    ReceiveInitialShareCommand root,
    String value,
  ) => root.copyWith(commandId: value);
}

/// Typed lenses over [ResetInitialShareCommand] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `ResetInitialShareCommand.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class ResetInitialShareCommandLenses {
  const ResetInitialShareCommandLenses();

  ZorphyLens<ResetInitialShareCommand, String> get commandId =>
      const ZorphyLens<ResetInitialShareCommand, String>(
        path: ResetInitialShareCommand.commandIdPointer,
        get: _getCommandId,
        set: _setCommandId,
      );

  static String _getCommandId(ResetInitialShareCommand root) => root.commandId;

  static ResetInitialShareCommand _setCommandId(
    ResetInitialShareCommand root,
    String value,
  ) => root.copyWith(commandId: value);
}

/// Typed lenses over [WatchSharesCommand] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `WatchSharesCommand.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class WatchSharesCommandLenses {
  const WatchSharesCommandLenses();

  ZorphyLens<WatchSharesCommand, String> get commandId =>
      const ZorphyLens<WatchSharesCommand, String>(
        path: WatchSharesCommand.commandIdPointer,
        get: _getCommandId,
        set: _setCommandId,
      );

  static String _getCommandId(WatchSharesCommand root) => root.commandId;

  static WatchSharesCommand _setCommandId(
    WatchSharesCommand root,
    String value,
  ) => root.copyWith(commandId: value);
}

/// Typed lenses over [RecordSentMessageCommand] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `RecordSentMessageCommand.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class RecordSentMessageCommandLenses {
  const RecordSentMessageCommandLenses();

  ZorphyLens<RecordSentMessageCommand, String> get conversationIdentifier =>
      const ZorphyLens<RecordSentMessageCommand, String>(
        path: RecordSentMessageCommand.conversationIdentifierPointer,
        get: _getConversationIdentifier,
        set: _setConversationIdentifier,
      );

  static String _getConversationIdentifier(RecordSentMessageCommand root) =>
      root.conversationIdentifier;

  static RecordSentMessageCommand _setConversationIdentifier(
    RecordSentMessageCommand root,
    String value,
  ) => root.copyWith(conversationIdentifier: value);

  ZorphyLens<RecordSentMessageCommand, String> get conversationName =>
      const ZorphyLens<RecordSentMessageCommand, String>(
        path: RecordSentMessageCommand.conversationNamePointer,
        get: _getConversationName,
        set: _setConversationName,
      );

  static String _getConversationName(RecordSentMessageCommand root) =>
      root.conversationName;

  static RecordSentMessageCommand _setConversationName(
    RecordSentMessageCommand root,
    String value,
  ) => root.copyWith(conversationName: value);

  ZorphyLens<RecordSentMessageCommand, String?> get conversationImageFilePath =>
      const ZorphyLens<RecordSentMessageCommand, String?>(
        path: RecordSentMessageCommand.conversationImageFilePathPointer,
        get: _getConversationImageFilePath,
        set: _setConversationImageFilePath,
      );

  static String? _getConversationImageFilePath(RecordSentMessageCommand root) =>
      root.conversationImageFilePath;

  static RecordSentMessageCommand _setConversationImageFilePath(
    RecordSentMessageCommand root,
    String? value,
  ) => root.copyWith(conversationImageFilePath: value);

  ZorphyLens<RecordSentMessageCommand, String?> get serviceName =>
      const ZorphyLens<RecordSentMessageCommand, String?>(
        path: RecordSentMessageCommand.serviceNamePointer,
        get: _getServiceName,
        set: _setServiceName,
      );

  static String? _getServiceName(RecordSentMessageCommand root) =>
      root.serviceName;

  static RecordSentMessageCommand _setServiceName(
    RecordSentMessageCommand root,
    String? value,
  ) => root.copyWith(serviceName: value);

  ZorphyLens<RecordSentMessageCommand, String> get commandId =>
      const ZorphyLens<RecordSentMessageCommand, String>(
        path: RecordSentMessageCommand.commandIdPointer,
        get: _getCommandId,
        set: _setCommandId,
      );

  static String _getCommandId(RecordSentMessageCommand root) => root.commandId;

  static RecordSentMessageCommand _setCommandId(
    RecordSentMessageCommand root,
    String value,
  ) => root.copyWith(commandId: value);
}

/// Typed lenses over [ShareTextCommand] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `ShareTextCommand.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class ShareTextCommandLenses {
  const ShareTextCommandLenses();

  ZorphyLens<ShareTextCommand, String> get text =>
      const ZorphyLens<ShareTextCommand, String>(
        path: ShareTextCommand.textPointer,
        get: _getText,
        set: _setText,
      );

  static String _getText(ShareTextCommand root) => root.text;

  static ShareTextCommand _setText(ShareTextCommand root, String value) =>
      root.copyWith(text: value);

  ZorphyLens<ShareTextCommand, String?> get subject =>
      const ZorphyLens<ShareTextCommand, String?>(
        path: ShareTextCommand.subjectPointer,
        get: _getSubject,
        set: _setSubject,
      );

  static String? _getSubject(ShareTextCommand root) => root.subject;

  static ShareTextCommand _setSubject(ShareTextCommand root, String? value) =>
      root.copyWith(subject: value);

  ZorphyLens<ShareTextCommand, String> get commandId =>
      const ZorphyLens<ShareTextCommand, String>(
        path: ShareTextCommand.commandIdPointer,
        get: _getCommandId,
        set: _setCommandId,
      );

  static String _getCommandId(ShareTextCommand root) => root.commandId;

  static ShareTextCommand _setCommandId(ShareTextCommand root, String value) =>
      root.copyWith(commandId: value);
}

/// Typed lenses over [ShareFilesCommand] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `ShareFilesCommand.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class ShareFilesCommandLenses {
  const ShareFilesCommandLenses();

  ZorphyLens<ShareFilesCommand, List<String>> get files =>
      const ZorphyLens<ShareFilesCommand, List<String>>(
        path: ShareFilesCommand.filesPointer,
        get: _getFiles,
        set: _setFiles,
      );

  static List<String> _getFiles(ShareFilesCommand root) => root.files;

  static ShareFilesCommand _setFiles(
    ShareFilesCommand root,
    List<String> value,
  ) => root.copyWith(files: value);

  ZorphyLens<ShareFilesCommand, Map<String, String>> get mimeHints =>
      const ZorphyLens<ShareFilesCommand, Map<String, String>>(
        path: ShareFilesCommand.mimeHintsPointer,
        get: _getMimeHints,
        set: _setMimeHints,
      );

  static Map<String, String> _getMimeHints(ShareFilesCommand root) =>
      root.mimeHints;

  static ShareFilesCommand _setMimeHints(
    ShareFilesCommand root,
    Map<String, String> value,
  ) => root.copyWith(mimeHints: value);

  ZorphyLens<ShareFilesCommand, String?> get subject =>
      const ZorphyLens<ShareFilesCommand, String?>(
        path: ShareFilesCommand.subjectPointer,
        get: _getSubject,
        set: _setSubject,
      );

  static String? _getSubject(ShareFilesCommand root) => root.subject;

  static ShareFilesCommand _setSubject(ShareFilesCommand root, String? value) =>
      root.copyWith(subject: value);

  ZorphyLens<ShareFilesCommand, String> get commandId =>
      const ZorphyLens<ShareFilesCommand, String>(
        path: ShareFilesCommand.commandIdPointer,
        get: _getCommandId,
        set: _setCommandId,
      );

  static String _getCommandId(ShareFilesCommand root) => root.commandId;

  static ShareFilesCommand _setCommandId(
    ShareFilesCommand root,
    String value,
  ) => root.copyWith(commandId: value);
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

  static const String commandIdPointer = '/commandId';

  static const String conversationIdentifierPointer = '/conversationIdentifier';

  static const String conversationNamePointer = '/conversationName';

  static const String conversationImageFilePathPointer =
      '/conversationImageFilePath';

  static const String serviceNamePointer = '/serviceName';

  static const String textPointer = '/text';

  static const String subjectPointer = '/subject';

  static const String filesPointer = '/files';

  static const String mimeHintsPointer = '/mimeHints';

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

  /// Resolves a JSON Pointer into a [ZorphyLens] over [ShareCommand].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<ShareCommand, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      commandIdPointer => ZorphyLens<ShareCommand, Object?>(
        path: commandIdPointer,
        get: (root) => root.commandId,
        set: (root, value) => switch (root) {
          ReceiveInitialShareCommand _node => _node.copyWith(
            commandId: value as String,
          ),
          ResetInitialShareCommand _node => _node.copyWith(
            commandId: value as String,
          ),
          WatchSharesCommand _node => _node.copyWith(
            commandId: value as String,
          ),
          RecordSentMessageCommand _node => _node.copyWith(
            commandId: value as String,
          ),
          ShareTextCommand _node => _node.copyWith(commandId: value as String),
          ShareFilesCommand _node => _node.copyWith(commandId: value as String),
        },
      ),
      conversationIdentifierPointer => ZorphyLens<ShareCommand, Object?>(
        path: conversationIdentifierPointer,
        get: (root) => switch (root) {
          RecordSentMessageCommand _node => _node.conversationIdentifier,
          _ => null,
        },
        set: (root, value) => switch (root) {
          RecordSentMessageCommand _node => _node.copyWith(
            conversationIdentifier: value as String,
          ),
          _ => root,
        },
      ),
      conversationNamePointer => ZorphyLens<ShareCommand, Object?>(
        path: conversationNamePointer,
        get: (root) => switch (root) {
          RecordSentMessageCommand _node => _node.conversationName,
          _ => null,
        },
        set: (root, value) => switch (root) {
          RecordSentMessageCommand _node => _node.copyWith(
            conversationName: value as String,
          ),
          _ => root,
        },
      ),
      conversationImageFilePathPointer => ZorphyLens<ShareCommand, Object?>(
        path: conversationImageFilePathPointer,
        get: (root) => switch (root) {
          RecordSentMessageCommand _node => _node.conversationImageFilePath,
          _ => null,
        },
        set: (root, value) => switch (root) {
          RecordSentMessageCommand _node => _node.copyWith(
            conversationImageFilePath: value as String?,
          ),
          _ => root,
        },
      ),
      serviceNamePointer => ZorphyLens<ShareCommand, Object?>(
        path: serviceNamePointer,
        get: (root) => switch (root) {
          RecordSentMessageCommand _node => _node.serviceName,
          _ => null,
        },
        set: (root, value) => switch (root) {
          RecordSentMessageCommand _node => _node.copyWith(
            serviceName: value as String?,
          ),
          _ => root,
        },
      ),
      textPointer => ZorphyLens<ShareCommand, Object?>(
        path: textPointer,
        get: (root) => switch (root) {
          ShareTextCommand _node => _node.text,
          _ => null,
        },
        set: (root, value) => switch (root) {
          ShareTextCommand _node => _node.copyWith(text: value as String),
          _ => root,
        },
      ),
      subjectPointer => ZorphyLens<ShareCommand, Object?>(
        path: subjectPointer,
        get: (root) => switch (root) {
          ShareTextCommand _node => _node.subject,
          ShareFilesCommand _node => _node.subject,
          _ => null,
        },
        set: (root, value) => switch (root) {
          ShareTextCommand _node => _node.copyWith(subject: value as String?),
          ShareFilesCommand _node => _node.copyWith(subject: value as String?),
          _ => root,
        },
      ),
      filesPointer => ZorphyLens<ShareCommand, Object?>(
        path: filesPointer,
        get: (root) => switch (root) {
          ShareFilesCommand _node => _node.files,
          _ => null,
        },
        set: (root, value) => switch (root) {
          ShareFilesCommand _node => _node.copyWith(
            files: value as List<String>,
          ),
          _ => root,
        },
      ),
      mimeHintsPointer => ZorphyLens<ShareCommand, Object?>(
        path: mimeHintsPointer,
        get: (root) => switch (root) {
          ShareFilesCommand _node => _node.mimeHints,
          _ => null,
        },
        set: (root, value) => switch (root) {
          ShareFilesCommand _node => _node.copyWith(
            mimeHints: value as Map<String, String>,
          ),
          _ => root,
        },
      ),
      _ => null,
    };
  }
}

final class ReceiveInitialShareCommand
    implements
        ZorphyIntentBase,
        ZorphyBoundedWireEncodable,
        ZorphyIntentDigestible,
        ShareCommand {
  ReceiveInitialShareCommand({required this.commandId});

  final String commandId;

  static const ZorphyIntentDescriptor<ReceiveInitialShareCommand> descriptor =
      _ReceiveInitialShareCommandDescriptor._();

  static const ReceiveInitialShareCommandLenses lenses =
      ReceiveInitialShareCommandLenses();

  static const String commandIdPointer = '/commandId';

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
    final Object? tag = rawMap['kind'];
    if (tag != 'receive_initial_share_command') {
      violations.add(
        FieldViolation(
          path: '/kind',
          expected: 'receive_initial_share_command',
          actual: _boundaryDescribe(tag),
        ),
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

  ReceiveInitialShareCommandCopyWith get copyWith =>
      _ReceiveInitialShareCommandCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (_zorphyIntentIdentical(this, other)) return true;
    return other is ReceiveInitialShareCommand &&
        this.commandId == other.commandId;
  }

  @override
  int get hashCode => Object.hashAll([commandId]);

  /// Resolves a JSON Pointer into a [ZorphyLens] over [ReceiveInitialShareCommand].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<ReceiveInitialShareCommand, Object?>? resolvePath(
    String pointer,
  ) {
    return switch (pointer) {
      commandIdPointer => ZorphyLens<ReceiveInitialShareCommand, Object?>(
        path: commandIdPointer,
        get: (root) => root.commandId,
        set: (root, value) => root.copyWith(commandId: value as String),
      ),
      _ => null,
    };
  }
}

abstract interface class ReceiveInitialShareCommandCopyWith {
  ReceiveInitialShareCommand call({String? commandId});
}

final class _ReceiveInitialShareCommandCopyWith
    implements ReceiveInitialShareCommandCopyWith {
  const _ReceiveInitialShareCommandCopyWith(this._value);

  final ReceiveInitialShareCommand _value;

  @override
  ReceiveInitialShareCommand call({Object? commandId}) {
    _value;
    return ReceiveInitialShareCommand(
      commandId: commandId == null ? _value.commandId : commandId as String,
    );
  }
}

final class ResetInitialShareCommand
    implements
        ZorphyIntentBase,
        ZorphyBoundedWireEncodable,
        ZorphyIntentDigestible,
        ShareCommand {
  ResetInitialShareCommand({required this.commandId});

  final String commandId;

  static const ZorphyIntentDescriptor<ResetInitialShareCommand> descriptor =
      _ResetInitialShareCommandDescriptor._();

  static const ResetInitialShareCommandLenses lenses =
      ResetInitialShareCommandLenses();

  static const String commandIdPointer = '/commandId';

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
    final Object? tag = rawMap['kind'];
    if (tag != 'reset_initial_share_command') {
      violations.add(
        FieldViolation(
          path: '/kind',
          expected: 'reset_initial_share_command',
          actual: _boundaryDescribe(tag),
        ),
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

  ResetInitialShareCommandCopyWith get copyWith =>
      _ResetInitialShareCommandCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (_zorphyIntentIdentical(this, other)) return true;
    return other is ResetInitialShareCommand &&
        this.commandId == other.commandId;
  }

  @override
  int get hashCode => Object.hashAll([commandId]);

  /// Resolves a JSON Pointer into a [ZorphyLens] over [ResetInitialShareCommand].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<ResetInitialShareCommand, Object?>? resolvePath(
    String pointer,
  ) {
    return switch (pointer) {
      commandIdPointer => ZorphyLens<ResetInitialShareCommand, Object?>(
        path: commandIdPointer,
        get: (root) => root.commandId,
        set: (root, value) => root.copyWith(commandId: value as String),
      ),
      _ => null,
    };
  }
}

abstract interface class ResetInitialShareCommandCopyWith {
  ResetInitialShareCommand call({String? commandId});
}

final class _ResetInitialShareCommandCopyWith
    implements ResetInitialShareCommandCopyWith {
  const _ResetInitialShareCommandCopyWith(this._value);

  final ResetInitialShareCommand _value;

  @override
  ResetInitialShareCommand call({Object? commandId}) {
    _value;
    return ResetInitialShareCommand(
      commandId: commandId == null ? _value.commandId : commandId as String,
    );
  }
}

final class WatchSharesCommand
    implements
        ZorphyIntentBase,
        ZorphyBoundedWireEncodable,
        ZorphyIntentDigestible,
        ShareCommand {
  WatchSharesCommand({required this.commandId});

  final String commandId;

  static const ZorphyIntentDescriptor<WatchSharesCommand> descriptor =
      _WatchSharesCommandDescriptor._();

  static const WatchSharesCommandLenses lenses = WatchSharesCommandLenses();

  static const String commandIdPointer = '/commandId';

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
    final Object? tag = rawMap['kind'];
    if (tag != 'watch_shares_command') {
      violations.add(
        FieldViolation(
          path: '/kind',
          expected: 'watch_shares_command',
          actual: _boundaryDescribe(tag),
        ),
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

  WatchSharesCommandCopyWith get copyWith => _WatchSharesCommandCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (_zorphyIntentIdentical(this, other)) return true;
    return other is WatchSharesCommand && this.commandId == other.commandId;
  }

  @override
  int get hashCode => Object.hashAll([commandId]);

  /// Resolves a JSON Pointer into a [ZorphyLens] over [WatchSharesCommand].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<WatchSharesCommand, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      commandIdPointer => ZorphyLens<WatchSharesCommand, Object?>(
        path: commandIdPointer,
        get: (root) => root.commandId,
        set: (root, value) => root.copyWith(commandId: value as String),
      ),
      _ => null,
    };
  }
}

abstract interface class WatchSharesCommandCopyWith {
  WatchSharesCommand call({String? commandId});
}

final class _WatchSharesCommandCopyWith implements WatchSharesCommandCopyWith {
  const _WatchSharesCommandCopyWith(this._value);

  final WatchSharesCommand _value;

  @override
  WatchSharesCommand call({Object? commandId}) {
    _value;
    return WatchSharesCommand(
      commandId: commandId == null ? _value.commandId : commandId as String,
    );
  }
}

final class RecordSentMessageCommand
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

  static const RecordSentMessageCommandLenses lenses =
      RecordSentMessageCommandLenses();

  static const String conversationIdentifierPointer = '/conversationIdentifier';

  static const String conversationNamePointer = '/conversationName';

  static const String conversationImageFilePathPointer =
      '/conversationImageFilePath';

  static const String serviceNamePointer = '/serviceName';

  static const String commandIdPointer = '/commandId';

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
    final Object? tag = rawMap['kind'];
    if (tag != 'record_sent_message_command') {
      violations.add(
        FieldViolation(
          path: '/kind',
          expected: 'record_sent_message_command',
          actual: _boundaryDescribe(tag),
        ),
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

  RecordSentMessageCommandCopyWith get copyWith =>
      _RecordSentMessageCommandCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (_zorphyIntentIdentical(this, other)) return true;
    return other is RecordSentMessageCommand &&
        this.conversationIdentifier == other.conversationIdentifier &&
        this.conversationName == other.conversationName &&
        this.conversationImageFilePath == other.conversationImageFilePath &&
        this.serviceName == other.serviceName &&
        this.commandId == other.commandId;
  }

  @override
  int get hashCode => Object.hashAll([
    conversationIdentifier,
    conversationName,
    conversationImageFilePath,
    serviceName,
    commandId,
  ]);

  /// Resolves a JSON Pointer into a [ZorphyLens] over [RecordSentMessageCommand].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<RecordSentMessageCommand, Object?>? resolvePath(
    String pointer,
  ) {
    return switch (pointer) {
      conversationIdentifierPointer =>
        ZorphyLens<RecordSentMessageCommand, Object?>(
          path: conversationIdentifierPointer,
          get: (root) => root.conversationIdentifier,
          set: (root, value) =>
              root.copyWith(conversationIdentifier: value as String),
        ),
      conversationNamePointer => ZorphyLens<RecordSentMessageCommand, Object?>(
        path: conversationNamePointer,
        get: (root) => root.conversationName,
        set: (root, value) => root.copyWith(conversationName: value as String),
      ),
      conversationImageFilePathPointer =>
        ZorphyLens<RecordSentMessageCommand, Object?>(
          path: conversationImageFilePathPointer,
          get: (root) => root.conversationImageFilePath,
          set: (root, value) =>
              root.copyWith(conversationImageFilePath: value as String?),
        ),
      serviceNamePointer => ZorphyLens<RecordSentMessageCommand, Object?>(
        path: serviceNamePointer,
        get: (root) => root.serviceName,
        set: (root, value) => root.copyWith(serviceName: value as String?),
      ),
      commandIdPointer => ZorphyLens<RecordSentMessageCommand, Object?>(
        path: commandIdPointer,
        get: (root) => root.commandId,
        set: (root, value) => root.copyWith(commandId: value as String),
      ),
      _ => null,
    };
  }
}

abstract interface class RecordSentMessageCommandCopyWith {
  RecordSentMessageCommand call({
    String? conversationIdentifier,
    String? conversationName,
    String? conversationImageFilePath,
    String? serviceName,
    String? commandId,
  });
}

final class _RecordSentMessageCommandCopyWith
    implements RecordSentMessageCommandCopyWith {
  const _RecordSentMessageCommandCopyWith(this._value);

  final RecordSentMessageCommand _value;

  @override
  RecordSentMessageCommand call({
    Object? conversationIdentifier,
    Object? conversationName,
    Object? conversationImageFilePath = _sentinel,
    Object? serviceName = _sentinel,
    Object? commandId,
  }) {
    _value;
    return RecordSentMessageCommand(
      conversationIdentifier: conversationIdentifier == null
          ? _value.conversationIdentifier
          : conversationIdentifier as String,
      conversationName: conversationName == null
          ? _value.conversationName
          : conversationName as String,
      conversationImageFilePath:
          _zorphyCopyWithIdentical(conversationImageFilePath, _sentinel)
          ? _value.conversationImageFilePath
          : conversationImageFilePath as String?,
      serviceName: _zorphyCopyWithIdentical(serviceName, _sentinel)
          ? _value.serviceName
          : serviceName as String?,
      commandId: commandId == null ? _value.commandId : commandId as String,
    );
  }
}

final class ShareTextCommand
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

  static const ShareTextCommandLenses lenses = ShareTextCommandLenses();

  static const String textPointer = '/text';

  static const String subjectPointer = '/subject';

  static const String commandIdPointer = '/commandId';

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
    final Object? tag = rawMap['kind'];
    if (tag != 'share_text_command') {
      violations.add(
        FieldViolation(
          path: '/kind',
          expected: 'share_text_command',
          actual: _boundaryDescribe(tag),
        ),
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

  ShareTextCommandCopyWith get copyWith => _ShareTextCommandCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (_zorphyIntentIdentical(this, other)) return true;
    return other is ShareTextCommand &&
        this.text == other.text &&
        this.subject == other.subject &&
        this.commandId == other.commandId;
  }

  @override
  int get hashCode => Object.hashAll([text, subject, commandId]);

  /// Resolves a JSON Pointer into a [ZorphyLens] over [ShareTextCommand].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<ShareTextCommand, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      textPointer => ZorphyLens<ShareTextCommand, Object?>(
        path: textPointer,
        get: (root) => root.text,
        set: (root, value) => root.copyWith(text: value as String),
      ),
      subjectPointer => ZorphyLens<ShareTextCommand, Object?>(
        path: subjectPointer,
        get: (root) => root.subject,
        set: (root, value) => root.copyWith(subject: value as String?),
      ),
      commandIdPointer => ZorphyLens<ShareTextCommand, Object?>(
        path: commandIdPointer,
        get: (root) => root.commandId,
        set: (root, value) => root.copyWith(commandId: value as String),
      ),
      _ => null,
    };
  }
}

abstract interface class ShareTextCommandCopyWith {
  ShareTextCommand call({String? text, String? subject, String? commandId});
}

final class _ShareTextCommandCopyWith implements ShareTextCommandCopyWith {
  const _ShareTextCommandCopyWith(this._value);

  final ShareTextCommand _value;

  @override
  ShareTextCommand call({
    Object? text,
    Object? subject = _sentinel,
    Object? commandId,
  }) {
    _value;
    return ShareTextCommand(
      text: text == null ? _value.text : text as String,
      subject: _zorphyCopyWithIdentical(subject, _sentinel)
          ? _value.subject
          : subject as String?,
      commandId: commandId == null ? _value.commandId : commandId as String,
    );
  }
}

final class ShareFilesCommand
    implements
        ZorphyIntentBase,
        ZorphyBoundedWireEncodable,
        ZorphyIntentDigestible,
        ShareCommand {
  ShareFilesCommand({
    required List<String> files,
    required Map<String, String> mimeHints,
    this.subject,
    required this.commandId,
  }) : files = List<String>.unmodifiable(files),
       mimeHints = Map<String, String>.unmodifiable(mimeHints);

  final List<String> files;

  final Map<String, String> mimeHints;

  final String? subject;

  final String commandId;

  static const ZorphyIntentDescriptor<ShareFilesCommand> descriptor =
      _ShareFilesCommandDescriptor._();

  static const ShareFilesCommandLenses lenses = ShareFilesCommandLenses();

  static const String filesPointer = '/files';

  static const String mimeHintsPointer = '/mimeHints';

  static const String subjectPointer = '/subject';

  static const String commandIdPointer = '/commandId';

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
    final Object? tag = rawMap['kind'];
    if (tag != 'share_files_command') {
      violations.add(
        FieldViolation(
          path: '/kind',
          expected: 'share_files_command',
          actual: _boundaryDescribe(tag),
        ),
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

  ShareFilesCommandCopyWith get copyWith => _ShareFilesCommandCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (_zorphyIntentIdentical(this, other)) return true;
    return other is ShareFilesCommand &&
        ZorphyCollections.equals(this.files, other.files) &&
        ZorphyCollections.equals(this.mimeHints, other.mimeHints) &&
        this.subject == other.subject &&
        this.commandId == other.commandId;
  }

  @override
  int get hashCode => Object.hashAll([
    ZorphyCollections.hash(files),
    ZorphyCollections.hash(mimeHints),
    subject,
    commandId,
  ]);

  /// Resolves a JSON Pointer into a [ZorphyLens] over [ShareFilesCommand].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<ShareFilesCommand, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      filesPointer => ZorphyLens<ShareFilesCommand, Object?>(
        path: filesPointer,
        get: (root) => root.files,
        set: (root, value) => root.copyWith(files: value as List<String>),
      ),
      mimeHintsPointer => ZorphyLens<ShareFilesCommand, Object?>(
        path: mimeHintsPointer,
        get: (root) => root.mimeHints,
        set: (root, value) =>
            root.copyWith(mimeHints: value as Map<String, String>),
      ),
      subjectPointer => ZorphyLens<ShareFilesCommand, Object?>(
        path: subjectPointer,
        get: (root) => root.subject,
        set: (root, value) => root.copyWith(subject: value as String?),
      ),
      commandIdPointer => ZorphyLens<ShareFilesCommand, Object?>(
        path: commandIdPointer,
        get: (root) => root.commandId,
        set: (root, value) => root.copyWith(commandId: value as String),
      ),
      _ => null,
    };
  }
}

abstract interface class ShareFilesCommandCopyWith {
  ShareFilesCommand call({
    List<String>? files,
    Map<String, String>? mimeHints,
    String? subject,
    String? commandId,
  });
}

final class _ShareFilesCommandCopyWith implements ShareFilesCommandCopyWith {
  const _ShareFilesCommandCopyWith(this._value);

  final ShareFilesCommand _value;

  @override
  ShareFilesCommand call({
    Object? files,
    Object? mimeHints,
    Object? subject = _sentinel,
    Object? commandId,
  }) {
    _value;
    return ShareFilesCommand(
      files: files == null ? _value.files : files as List<String>,
      mimeHints: mimeHints == null
          ? _value.mimeHints
          : mimeHints as Map<String, String>,
      subject: _zorphyCopyWithIdentical(subject, _sentinel)
          ? _value.subject
          : subject as String?,
      commandId: commandId == null ? _value.commandId : commandId as String,
    );
  }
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

bool _zorphyIntentIdentical(Object? a, Object? b) {
  return identical(a, b);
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

final class ShareCommandWireCodecs {
  ShareCommandWireCodecs._();

  static final ZorphyWireCodecTable<ShareCommand> table =
      ZorphyWireCodecTable<ShareCommand>(<ZorphyWireCodecEntry<ShareCommand>>[
        ZorphyWireCodecEntry<ShareCommand>(
          typeName: 'receive_initial_share_command',
          matches: (Object? value) => value is ReceiveInitialShareCommand,
          encode: (ShareCommand value) => value.toWire(),
          decode: (Map<String, Object?> wire) =>
              ReceiveInitialShareCommand.fromWire(wire).valueOrNull,
        ),
        ZorphyWireCodecEntry<ShareCommand>(
          typeName: 'reset_initial_share_command',
          matches: (Object? value) => value is ResetInitialShareCommand,
          encode: (ShareCommand value) => value.toWire(),
          decode: (Map<String, Object?> wire) =>
              ResetInitialShareCommand.fromWire(wire).valueOrNull,
        ),
        ZorphyWireCodecEntry<ShareCommand>(
          typeName: 'watch_shares_command',
          matches: (Object? value) => value is WatchSharesCommand,
          encode: (ShareCommand value) => value.toWire(),
          decode: (Map<String, Object?> wire) =>
              WatchSharesCommand.fromWire(wire).valueOrNull,
        ),
        ZorphyWireCodecEntry<ShareCommand>(
          typeName: 'record_sent_message_command',
          matches: (Object? value) => value is RecordSentMessageCommand,
          encode: (ShareCommand value) => value.toWire(),
          decode: (Map<String, Object?> wire) =>
              RecordSentMessageCommand.fromWire(wire).valueOrNull,
        ),
        ZorphyWireCodecEntry<ShareCommand>(
          typeName: 'share_text_command',
          matches: (Object? value) => value is ShareTextCommand,
          encode: (ShareCommand value) => value.toWire(),
          decode: (Map<String, Object?> wire) =>
              ShareTextCommand.fromWire(wire).valueOrNull,
        ),
        ZorphyWireCodecEntry<ShareCommand>(
          typeName: 'share_files_command',
          matches: (Object? value) => value is ShareFilesCommand,
          encode: (ShareCommand value) => value.toWire(),
          decode: (Map<String, Object?> wire) =>
              ShareFilesCommand.fromWire(wire).valueOrNull,
        ),
      ]);
}
