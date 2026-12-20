// dart format width=80
part of 'shared_attachment.dart';

// ignore_for_file: type=lint
final class SharedAttachment
    implements ZorphyValueBase, ZorphyBoundedWireEncodable {
  const SharedAttachment.fromTrusted({required this.path, required this.type});

  final String path;

  final SharedAttachmentType type;

  static const SharedAttachmentLenses lenses = SharedAttachmentLenses();

  static const ZorphyValueDescriptor<SharedAttachment> descriptor =
      _SharedAttachmentDescriptor._();

  static const String pathPointer = '/path';

  static const String typePointer = '/type';

  SharedAttachmentCopyWith get copyWith => _SharedAttachmentCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SharedAttachment &&
        this.path == other.path &&
        this.type == other.type;
  }

  @override
  int get hashCode => Object.hashAll([path, type]);

  @override
  String toString() => 'SharedAttachment(path: ${path}, type: ${type})';

  static ZorphyBoundaryResult<SharedAttachment> fromWire(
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
      return BoundaryErr<SharedAttachment>(
        targetType: 'SharedAttachment',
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
        if (!<String>{'path', 'type'}.contains(key)) {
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
    final Object? raw_path = rawMap['path'];
    final String? _path = _boundaryAs<String>(
      raw_path,
      pathPointer,
      violations,
    );
    final Object? raw_type = rawMap['type'];
    final SharedAttachmentType? _type =
        ZorphyPatchWire.enumByName<SharedAttachmentType>(
          SharedAttachmentType.values,
          raw_type,
          typePointer,
          violations,
        );
    if (violations.isNotEmpty) {
      return BoundaryErr<SharedAttachment>(
        targetType: 'SharedAttachment',
        violations: violations,
      );
    }
    return BoundaryOk<SharedAttachment>(
      SharedAttachment.fromTrusted(path: _path!, type: _type!),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding SharedAttachment',
      );
    }
    final map = <String, Object?>{};
    map['path'] = this.path;
    map['type'] = this.type.name;
    return map;
  }

  static ZorphyBoundaryResult<SharedAttachment> fromJson(
    Map<String, dynamic> json,
  ) {
    return SharedAttachment.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [SharedAttachment].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<SharedAttachment, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      pathPointer => ZorphyLens<SharedAttachment, Object?>(
        path: pathPointer,
        get: (root) => root.path,
        set: (root, value) => root.copyWith(path: value as String),
      ),
      typePointer => ZorphyLens<SharedAttachment, Object?>(
        path: typePointer,
        get: (root) => root.type,
        set: (root, value) =>
            root.copyWith(type: value as SharedAttachmentType),
      ),
      _ => null,
    };
  }
}

abstract interface class SharedAttachmentCopyWith {
  SharedAttachment call({String? path, SharedAttachmentType? type});
}

final class _SharedAttachmentCopyWith implements SharedAttachmentCopyWith {
  const _SharedAttachmentCopyWith(this._value);

  final SharedAttachment _value;

  @override
  SharedAttachment call({Object? path, Object? type}) {
    _value;
    return SharedAttachment.fromTrusted(
      path: path == null ? _value.path : path as String,
      type: type == null ? _value.type : type as SharedAttachmentType,
    );
  }
}

class SharedAttachmentMockData {
  SharedAttachmentMockData._();

  static SharedAttachment single({int seed = 0, int depth = 0}) {
    return SharedAttachment.fromTrusted(
      path: 'path-${seed}',
      type: SharedAttachmentType
          .values[seed % SharedAttachmentType.values.length],
    );
  }

  static SharedAttachment? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<SharedAttachment> list({int count = 10}) {
    return List<SharedAttachment>.generate(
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

/// Typed lenses over [SharedAttachment] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `SharedAttachment.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class SharedAttachmentLenses {
  const SharedAttachmentLenses();

  ZorphyLens<SharedAttachment, String> get path =>
      const ZorphyLens<SharedAttachment, String>(
        path: SharedAttachment.pathPointer,
        get: _getPath,
        set: _setPath,
      );

  static String _getPath(SharedAttachment root) => root.path;

  static SharedAttachment _setPath(SharedAttachment root, String value) =>
      root.copyWith(path: value);

  ZorphyLens<SharedAttachment, SharedAttachmentType> get type =>
      const ZorphyLens<SharedAttachment, SharedAttachmentType>(
        path: SharedAttachment.typePointer,
        get: _getType,
        set: _setType,
      );

  static SharedAttachmentType _getType(SharedAttachment root) => root.type;

  static SharedAttachment _setType(
    SharedAttachment root,
    SharedAttachmentType value,
  ) => root.copyWith(type: value);
}

/// Typed field descriptors over [SharedAttachment] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `SharedAttachmentFields.all`.
abstract final class SharedAttachmentFields {
  static const ZorphyField<SharedAttachment, String> path =
      ZorphyField<SharedAttachment, String>(
        name: 'path',
        jsonKey: 'path',
        pointer: SharedAttachment.pathPointer,
        get: _getPath,
        set: _setPath,
      );

  static const ZorphyField<SharedAttachment, SharedAttachmentType> type =
      ZorphyField<SharedAttachment, SharedAttachmentType>(
        name: 'type',
        jsonKey: 'type',
        pointer: SharedAttachment.typePointer,
        get: _getType,
        set: _setType,
      );

  static final List<ZorphyField<SharedAttachment, Object?>> all =
      List.unmodifiable([path.asObject, type.asObject]);

  static String _getPath(SharedAttachment root) => root.path;

  static SharedAttachment _setPath(SharedAttachment root, String value) =>
      root.copyWith(path: value);

  static SharedAttachmentType _getType(SharedAttachment root) => root.type;

  static SharedAttachment _setType(
    SharedAttachment root,
    SharedAttachmentType value,
  ) => root.copyWith(type: value);
}

/// The reflection-free value descriptor for [SharedAttachment] (arrrrny/zorphy#1167).
final class _SharedAttachmentDescriptor
    implements ZorphyValueDescriptor<SharedAttachment> {
  const _SharedAttachmentDescriptor._();

  String get typeName {
    return 'SharedAttachment';
  }

  List<Field<SharedAttachment, Object?>> get fields {
    return [
      Field<SharedAttachment, Object?>(
        'path',
        (entity) => entity.path,
        (entity, value) => entity.copyWith(path: value as String),
      ),
      Field<SharedAttachment, Object?>(
        'type',
        (entity) => entity.type,
        (entity, value) => entity.copyWith(type: value as SharedAttachmentType),
      ),
    ];
  }

  Map<String, Object?> toWire(SharedAttachment entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<SharedAttachment> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return SharedAttachment.fromWire(raw, mode: mode);
  }

  Field<SharedAttachment, Object?>? fieldByPath(String jsonPointer) {
    final name = jsonPointer.startsWith('/')
        ? jsonPointer.substring(1)
        : jsonPointer;
    for (final field in fields) {
      if (field.name == name) return field;
    }
    return null;
  }
}
