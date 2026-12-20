// dart format width=80
part of 'share_ui_projection.dart';

// ignore_for_file: type=lint
final class ShareUiProjection
    implements ZorphyValueBase, ZorphyBoundedWireEncodable {
  ShareUiProjection.fromTrusted({
    required this.source,
    required this.attachmentCount,
    required List<String> attachmentKinds,
    required this.hasText,
    required this.hasSubject,
    required this.hasRecipients,
  }) : attachmentKinds = List<String>.unmodifiable(attachmentKinds);

  final String source;

  final int attachmentCount;

  final List<String> attachmentKinds;

  final bool hasText;

  final bool hasSubject;

  final bool hasRecipients;

  static const ShareUiProjectionLenses lenses = ShareUiProjectionLenses();

  static const ZorphyValueDescriptor<ShareUiProjection> descriptor =
      _ShareUiProjectionDescriptor._();

  static const String sourcePointer = '/source';

  static const String attachmentCountPointer = '/attachmentCount';

  static const String attachmentKindsPointer = '/attachmentKinds';

  static const String hasTextPointer = '/hasText';

  static const String hasSubjectPointer = '/hasSubject';

  static const String hasRecipientsPointer = '/hasRecipients';

  ShareUiProjectionCopyWith get copyWith => _ShareUiProjectionCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ShareUiProjection &&
        this.source == other.source &&
        this.attachmentCount == other.attachmentCount &&
        ZorphyCollections.equals(this.attachmentKinds, other.attachmentKinds) &&
        this.hasText == other.hasText &&
        this.hasSubject == other.hasSubject &&
        this.hasRecipients == other.hasRecipients;
  }

  @override
  int get hashCode => Object.hashAll([
    source,
    attachmentCount,
    ZorphyCollections.hash(attachmentKinds),
    hasText,
    hasSubject,
    hasRecipients,
  ]);

  @override
  String toString() =>
      'ShareUiProjection(source: ${source}, attachmentCount: ${attachmentCount}, attachmentKinds: ${attachmentKinds}, hasText: ${hasText}, hasSubject: ${hasSubject}, hasRecipients: ${hasRecipients})';

  static ZorphyBoundaryResult<ShareUiProjection> fromWire(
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
      return BoundaryErr<ShareUiProjection>(
        targetType: 'ShareUiProjection',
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
          'source',
          'attachmentCount',
          'attachmentKinds',
          'hasText',
          'hasSubject',
          'hasRecipients',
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
    final Object? raw_source = rawMap['source'];
    final String? _source = _boundaryAs<String>(
      raw_source,
      sourcePointer,
      violations,
    );
    final Object? raw_attachmentCount = rawMap['attachmentCount'];
    final int? _attachmentCount = _boundaryAs<int>(
      raw_attachmentCount,
      attachmentCountPointer,
      violations,
    );
    final Object? raw_attachmentKinds = rawMap['attachmentKinds'];
    List<String>? _attachmentKinds;
    final list_attachmentKinds = _boundaryList(
      raw_attachmentKinds,
      attachmentKindsPointer,
      violations,
    );
    if (list_attachmentKinds != null) {
      final decoded_attachmentKinds = <String>[];
      for (var i = 0; i < list_attachmentKinds.length; i++) {
        final path_attachmentKinds = attachmentKindsPointer + '[$i]';
        final element_attachmentKinds = _boundaryAs<String>(
          list_attachmentKinds[i],
          path_attachmentKinds,
          violations,
        );
        if (element_attachmentKinds != null) {
          decoded_attachmentKinds.add(element_attachmentKinds);
        }
      }
      _attachmentKinds = decoded_attachmentKinds;
    }
    final Object? raw_hasText = rawMap['hasText'];
    final bool? _hasText = _boundaryAs<bool>(
      raw_hasText,
      hasTextPointer,
      violations,
    );
    final Object? raw_hasSubject = rawMap['hasSubject'];
    final bool? _hasSubject = _boundaryAs<bool>(
      raw_hasSubject,
      hasSubjectPointer,
      violations,
    );
    final Object? raw_hasRecipients = rawMap['hasRecipients'];
    final bool? _hasRecipients = _boundaryAs<bool>(
      raw_hasRecipients,
      hasRecipientsPointer,
      violations,
    );
    if (violations.isNotEmpty) {
      return BoundaryErr<ShareUiProjection>(
        targetType: 'ShareUiProjection',
        violations: violations,
      );
    }
    return BoundaryOk<ShareUiProjection>(
      ShareUiProjection.fromTrusted(
        source: _source!,
        attachmentCount: _attachmentCount!,
        attachmentKinds: _attachmentKinds!,
        hasText: _hasText!,
        hasSubject: _hasSubject!,
        hasRecipients: _hasRecipients!,
      ),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding ShareUiProjection',
      );
    }
    final map = <String, Object?>{};
    map['source'] = this.source;
    map['attachmentCount'] = this.attachmentCount;
    map['attachmentKinds'] = this.attachmentKinds;
    map['hasText'] = this.hasText;
    map['hasSubject'] = this.hasSubject;
    map['hasRecipients'] = this.hasRecipients;
    return map;
  }

  static ZorphyBoundaryResult<ShareUiProjection> fromJson(
    Map<String, dynamic> json,
  ) {
    return ShareUiProjection.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [ShareUiProjection].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<ShareUiProjection, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      sourcePointer => ZorphyLens<ShareUiProjection, Object?>(
        path: sourcePointer,
        get: (root) => root.source,
        set: (root, value) => root.copyWith(source: value as String),
      ),
      attachmentCountPointer => ZorphyLens<ShareUiProjection, Object?>(
        path: attachmentCountPointer,
        get: (root) => root.attachmentCount,
        set: (root, value) => root.copyWith(attachmentCount: value as int),
      ),
      attachmentKindsPointer => ZorphyLens<ShareUiProjection, Object?>(
        path: attachmentKindsPointer,
        get: (root) => root.attachmentKinds,
        set: (root, value) =>
            root.copyWith(attachmentKinds: value as List<String>),
      ),
      hasTextPointer => ZorphyLens<ShareUiProjection, Object?>(
        path: hasTextPointer,
        get: (root) => root.hasText,
        set: (root, value) => root.copyWith(hasText: value as bool),
      ),
      hasSubjectPointer => ZorphyLens<ShareUiProjection, Object?>(
        path: hasSubjectPointer,
        get: (root) => root.hasSubject,
        set: (root, value) => root.copyWith(hasSubject: value as bool),
      ),
      hasRecipientsPointer => ZorphyLens<ShareUiProjection, Object?>(
        path: hasRecipientsPointer,
        get: (root) => root.hasRecipients,
        set: (root, value) => root.copyWith(hasRecipients: value as bool),
      ),
      _ => null,
    };
  }
}

abstract interface class ShareUiProjectionCopyWith {
  ShareUiProjection call({
    String? source,
    int? attachmentCount,
    List<String>? attachmentKinds,
    bool? hasText,
    bool? hasSubject,
    bool? hasRecipients,
  });
}

final class _ShareUiProjectionCopyWith implements ShareUiProjectionCopyWith {
  const _ShareUiProjectionCopyWith(this._value);

  final ShareUiProjection _value;

  @override
  ShareUiProjection call({
    Object? source,
    Object? attachmentCount,
    Object? attachmentKinds,
    Object? hasText,
    Object? hasSubject,
    Object? hasRecipients,
  }) {
    _value;
    return ShareUiProjection.fromTrusted(
      source: source == null ? _value.source : source as String,
      attachmentCount: attachmentCount == null
          ? _value.attachmentCount
          : attachmentCount as int,
      attachmentKinds: attachmentKinds == null
          ? _value.attachmentKinds
          : attachmentKinds as List<String>,
      hasText: hasText == null ? _value.hasText : hasText as bool,
      hasSubject: hasSubject == null ? _value.hasSubject : hasSubject as bool,
      hasRecipients: hasRecipients == null
          ? _value.hasRecipients
          : hasRecipients as bool,
    );
  }
}

class ShareUiProjectionMockData {
  ShareUiProjectionMockData._();

  static ShareUiProjection single({int seed = 0, int depth = 0}) {
    return ShareUiProjection.fromTrusted(
      source: 'source-${seed}',
      attachmentCount: seed % 97 + 36,
      attachmentKinds: ['attachmentkinds-${seed}'],
      hasText: (seed + 727) % 2 == 0,
      hasSubject: seed.isEven,
      hasRecipients: seed.isEven,
    );
  }

  static ShareUiProjection? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<ShareUiProjection> list({int count = 10}) {
    return List<ShareUiProjection>.generate(
      count,
      (index) => single(seed: index),
    );
  }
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

/// Typed lenses over [ShareUiProjection] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `ShareUiProjection.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class ShareUiProjectionLenses {
  const ShareUiProjectionLenses();

  ZorphyLens<ShareUiProjection, String> get source =>
      const ZorphyLens<ShareUiProjection, String>(
        path: ShareUiProjection.sourcePointer,
        get: _getSource,
        set: _setSource,
      );

  static String _getSource(ShareUiProjection root) => root.source;

  static ShareUiProjection _setSource(ShareUiProjection root, String value) =>
      root.copyWith(source: value);

  ZorphyLens<ShareUiProjection, int> get attachmentCount =>
      const ZorphyLens<ShareUiProjection, int>(
        path: ShareUiProjection.attachmentCountPointer,
        get: _getAttachmentCount,
        set: _setAttachmentCount,
      );

  static int _getAttachmentCount(ShareUiProjection root) =>
      root.attachmentCount;

  static ShareUiProjection _setAttachmentCount(
    ShareUiProjection root,
    int value,
  ) => root.copyWith(attachmentCount: value);

  ZorphyLens<ShareUiProjection, List<String>> get attachmentKinds =>
      const ZorphyLens<ShareUiProjection, List<String>>(
        path: ShareUiProjection.attachmentKindsPointer,
        get: _getAttachmentKinds,
        set: _setAttachmentKinds,
      );

  static List<String> _getAttachmentKinds(ShareUiProjection root) =>
      root.attachmentKinds;

  static ShareUiProjection _setAttachmentKinds(
    ShareUiProjection root,
    List<String> value,
  ) => root.copyWith(attachmentKinds: value);

  ZorphyLens<ShareUiProjection, bool> get hasText =>
      const ZorphyLens<ShareUiProjection, bool>(
        path: ShareUiProjection.hasTextPointer,
        get: _getHasText,
        set: _setHasText,
      );

  static bool _getHasText(ShareUiProjection root) => root.hasText;

  static ShareUiProjection _setHasText(ShareUiProjection root, bool value) =>
      root.copyWith(hasText: value);

  ZorphyLens<ShareUiProjection, bool> get hasSubject =>
      const ZorphyLens<ShareUiProjection, bool>(
        path: ShareUiProjection.hasSubjectPointer,
        get: _getHasSubject,
        set: _setHasSubject,
      );

  static bool _getHasSubject(ShareUiProjection root) => root.hasSubject;

  static ShareUiProjection _setHasSubject(ShareUiProjection root, bool value) =>
      root.copyWith(hasSubject: value);

  ZorphyLens<ShareUiProjection, bool> get hasRecipients =>
      const ZorphyLens<ShareUiProjection, bool>(
        path: ShareUiProjection.hasRecipientsPointer,
        get: _getHasRecipients,
        set: _setHasRecipients,
      );

  static bool _getHasRecipients(ShareUiProjection root) => root.hasRecipients;

  static ShareUiProjection _setHasRecipients(
    ShareUiProjection root,
    bool value,
  ) => root.copyWith(hasRecipients: value);
}

/// Typed field descriptors over [ShareUiProjection] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `ShareUiProjectionFields.all`.
abstract final class ShareUiProjectionFields {
  static const ZorphyField<ShareUiProjection, String> source =
      ZorphyField<ShareUiProjection, String>(
        name: 'source',
        jsonKey: 'source',
        pointer: ShareUiProjection.sourcePointer,
        get: _getSource,
        set: _setSource,
      );

  static const ZorphyField<ShareUiProjection, int> attachmentCount =
      ZorphyField<ShareUiProjection, int>(
        name: 'attachmentCount',
        jsonKey: 'attachmentCount',
        pointer: ShareUiProjection.attachmentCountPointer,
        get: _getAttachmentCount,
        set: _setAttachmentCount,
      );

  static const ZorphyField<ShareUiProjection, List<String>> attachmentKinds =
      ZorphyField<ShareUiProjection, List<String>>(
        name: 'attachmentKinds',
        jsonKey: 'attachmentKinds',
        pointer: ShareUiProjection.attachmentKindsPointer,
        get: _getAttachmentKinds,
        set: _setAttachmentKinds,
      );

  static const ZorphyField<ShareUiProjection, bool> hasText =
      ZorphyField<ShareUiProjection, bool>(
        name: 'hasText',
        jsonKey: 'hasText',
        pointer: ShareUiProjection.hasTextPointer,
        get: _getHasText,
        set: _setHasText,
      );

  static const ZorphyField<ShareUiProjection, bool> hasSubject =
      ZorphyField<ShareUiProjection, bool>(
        name: 'hasSubject',
        jsonKey: 'hasSubject',
        pointer: ShareUiProjection.hasSubjectPointer,
        get: _getHasSubject,
        set: _setHasSubject,
      );

  static const ZorphyField<ShareUiProjection, bool> hasRecipients =
      ZorphyField<ShareUiProjection, bool>(
        name: 'hasRecipients',
        jsonKey: 'hasRecipients',
        pointer: ShareUiProjection.hasRecipientsPointer,
        get: _getHasRecipients,
        set: _setHasRecipients,
      );

  static final List<ZorphyField<ShareUiProjection, Object?>> all =
      List.unmodifiable([
        source.asObject,
        attachmentCount.asObject,
        attachmentKinds.asObject,
        hasText.asObject,
        hasSubject.asObject,
        hasRecipients.asObject,
      ]);

  static String _getSource(ShareUiProjection root) => root.source;

  static ShareUiProjection _setSource(ShareUiProjection root, String value) =>
      root.copyWith(source: value);

  static int _getAttachmentCount(ShareUiProjection root) =>
      root.attachmentCount;

  static ShareUiProjection _setAttachmentCount(
    ShareUiProjection root,
    int value,
  ) => root.copyWith(attachmentCount: value);

  static List<String> _getAttachmentKinds(ShareUiProjection root) =>
      root.attachmentKinds;

  static ShareUiProjection _setAttachmentKinds(
    ShareUiProjection root,
    List<String> value,
  ) => root.copyWith(attachmentKinds: value);

  static bool _getHasText(ShareUiProjection root) => root.hasText;

  static ShareUiProjection _setHasText(ShareUiProjection root, bool value) =>
      root.copyWith(hasText: value);

  static bool _getHasSubject(ShareUiProjection root) => root.hasSubject;

  static ShareUiProjection _setHasSubject(ShareUiProjection root, bool value) =>
      root.copyWith(hasSubject: value);

  static bool _getHasRecipients(ShareUiProjection root) => root.hasRecipients;

  static ShareUiProjection _setHasRecipients(
    ShareUiProjection root,
    bool value,
  ) => root.copyWith(hasRecipients: value);
}

/// The reflection-free value descriptor for [ShareUiProjection] (arrrrny/zorphy#1167).
final class _ShareUiProjectionDescriptor
    implements ZorphyValueDescriptor<ShareUiProjection> {
  const _ShareUiProjectionDescriptor._();

  String get typeName {
    return 'ShareUiProjection';
  }

  List<Field<ShareUiProjection, Object?>> get fields {
    return [
      Field<ShareUiProjection, Object?>(
        'source',
        (entity) => entity.source,
        (entity, value) => entity.copyWith(source: value as String),
      ),
      Field<ShareUiProjection, Object?>(
        'attachmentCount',
        (entity) => entity.attachmentCount,
        (entity, value) => entity.copyWith(attachmentCount: value as int),
      ),
      Field<ShareUiProjection, Object?>(
        'attachmentKinds',
        (entity) => entity.attachmentKinds,
        (entity, value) =>
            entity.copyWith(attachmentKinds: value as List<String>),
      ),
      Field<ShareUiProjection, Object?>(
        'hasText',
        (entity) => entity.hasText,
        (entity, value) => entity.copyWith(hasText: value as bool),
      ),
      Field<ShareUiProjection, Object?>(
        'hasSubject',
        (entity) => entity.hasSubject,
        (entity, value) => entity.copyWith(hasSubject: value as bool),
      ),
      Field<ShareUiProjection, Object?>(
        'hasRecipients',
        (entity) => entity.hasRecipients,
        (entity, value) => entity.copyWith(hasRecipients: value as bool),
      ),
    ];
  }

  Map<String, Object?> toWire(ShareUiProjection entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<ShareUiProjection> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return ShareUiProjection.fromWire(raw, mode: mode);
  }

  Field<ShareUiProjection, Object?>? fieldByPath(String jsonPointer) {
    final name = jsonPointer.startsWith('/')
        ? jsonPointer.substring(1)
        : jsonPointer;
    for (final field in fields) {
      if (field.name == name) return field;
    }
    return null;
  }
}
