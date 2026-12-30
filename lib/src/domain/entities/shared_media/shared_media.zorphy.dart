// dart format width=80
part of 'shared_media.dart';

// ignore_for_file: type=lint
final class _ZorphyCopyWithSentinel {
  const _ZorphyCopyWithSentinel();
}

const Object _sentinel = _ZorphyCopyWithSentinel();
bool _zorphyCopyWithIdentical(Object? a, Object? b) {
  return identical(a, b);
}

final class SharedMedia implements ZorphyValueBase, ZorphyBoundedWireEncodable {
  SharedMedia.fromTrusted({
    List<SharedAttachment>? attachments,
    List<String?>? recipientIdentifiers,
    this.conversationIdentifier,
    this.content,
    this.speakableGroupName,
    this.serviceName,
    this.senderIdentifier,
    this.imageFilePath,
    this.subject,
  }) : attachments = attachments == null
           ? null
           : List<SharedAttachment>.unmodifiable(attachments),
       recipientIdentifiers = recipientIdentifiers == null
           ? null
           : List<String?>.unmodifiable(recipientIdentifiers);

  final List<SharedAttachment>? attachments;

  final List<String?>? recipientIdentifiers;

  final String? conversationIdentifier;

  final String? content;

  final String? speakableGroupName;

  final String? serviceName;

  final String? senderIdentifier;

  final String? imageFilePath;

  final String? subject;

  static const SharedMediaLenses lenses = SharedMediaLenses();

  static const ZorphyValueDescriptor<SharedMedia> descriptor =
      _SharedMediaDescriptor._();

  static const String attachmentsPointer = '/attachments';

  static const String recipientIdentifiersPointer = '/recipientIdentifiers';

  static const String conversationIdentifierPointer = '/conversationIdentifier';

  static const String contentPointer = '/content';

  static const String speakableGroupNamePointer = '/speakableGroupName';

  static const String serviceNamePointer = '/serviceName';

  static const String senderIdentifierPointer = '/senderIdentifier';

  static const String imageFilePathPointer = '/imageFilePath';

  static const String subjectPointer = '/subject';

  SharedMediaCopyWith get copyWith => _SharedMediaCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SharedMedia &&
        ZorphyCollections.equals(this.attachments, other.attachments) &&
        ZorphyCollections.equals(
          this.recipientIdentifiers,
          other.recipientIdentifiers,
        ) &&
        this.conversationIdentifier == other.conversationIdentifier &&
        this.content == other.content &&
        this.speakableGroupName == other.speakableGroupName &&
        this.serviceName == other.serviceName &&
        this.senderIdentifier == other.senderIdentifier &&
        this.imageFilePath == other.imageFilePath &&
        this.subject == other.subject;
  }

  @override
  int get hashCode => Object.hashAll([
    ZorphyCollections.hash(attachments),
    ZorphyCollections.hash(recipientIdentifiers),
    conversationIdentifier,
    content,
    speakableGroupName,
    serviceName,
    senderIdentifier,
    imageFilePath,
    subject,
  ]);

  @override
  String toString() =>
      'SharedMedia(attachments: ${attachments}, recipientIdentifiers: ${recipientIdentifiers}, conversationIdentifier: ${conversationIdentifier}, content: ${content}, speakableGroupName: ${speakableGroupName}, serviceName: ${serviceName}, senderIdentifier: ${senderIdentifier}, imageFilePath: ${imageFilePath}, subject: ${subject})';

  static ZorphyBoundaryResult<SharedMedia> fromWire(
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
      return BoundaryErr<SharedMedia>(
        targetType: 'SharedMedia',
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
          'attachments',
          'recipientIdentifiers',
          'conversationIdentifier',
          'content',
          'speakableGroupName',
          'serviceName',
          'senderIdentifier',
          'imageFilePath',
          'subject',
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
    final Object? raw_attachments = rawMap['attachments'];
    List<SharedAttachment>? _attachments;
    if (raw_attachments != null) {
      final list_attachments = _boundaryList(
        raw_attachments,
        attachmentsPointer,
        violations,
      );
      if (list_attachments != null) {
        final decoded_attachments = <SharedAttachment>[];
        for (var i = 0; i < list_attachments.length; i++) {
          final path_attachments = attachmentsPointer + '[$i]';
          final element_attachments = _boundaryObject(
            list_attachments[i],
            path_attachments,
            violations,
          );
          if (element_attachments != null) {
            SharedAttachment.fromWire(
              element_attachments,
              mode: mode,
              depth: depth + 1,
              maxDepth: maxDepth,
            ).fold(
              (value) => decoded_attachments.add(value),
              (error) => violations.addAll(
                _boundaryPrefix(error.violations, path_attachments),
              ),
            );
          }
        }
        _attachments = decoded_attachments;
      }
    }
    final Object? raw_recipientIdentifiers = rawMap['recipientIdentifiers'];
    List<String?>? _recipientIdentifiers;
    if (raw_recipientIdentifiers != null) {
      final list_recipientIdentifiers = _boundaryList(
        raw_recipientIdentifiers,
        recipientIdentifiersPointer,
        violations,
      );
      if (list_recipientIdentifiers != null) {
        final decoded_recipientIdentifiers = <String?>[];
        for (var i = 0; i < list_recipientIdentifiers.length; i++) {
          final path_recipientIdentifiers =
              recipientIdentifiersPointer + '[$i]';
          if (list_recipientIdentifiers[i] == null) {
            decoded_recipientIdentifiers.add(null);
          } else {
            final element_recipientIdentifiers = _boundaryAs<String?>(
              list_recipientIdentifiers[i],
              path_recipientIdentifiers,
              violations,
            );
            if (element_recipientIdentifiers != null) {
              decoded_recipientIdentifiers.add(element_recipientIdentifiers);
            }
          }
        }
        _recipientIdentifiers = decoded_recipientIdentifiers;
      }
    }
    final Object? raw_conversationIdentifier = rawMap['conversationIdentifier'];
    String? _conversationIdentifier;
    if (raw_conversationIdentifier != null) {
      _conversationIdentifier = _boundaryAs<String>(
        raw_conversationIdentifier,
        conversationIdentifierPointer,
        violations,
      );
    }
    final Object? raw_content = rawMap['content'];
    String? _content;
    if (raw_content != null) {
      _content = _boundaryAs<String>(raw_content, contentPointer, violations);
    }
    final Object? raw_speakableGroupName = rawMap['speakableGroupName'];
    String? _speakableGroupName;
    if (raw_speakableGroupName != null) {
      _speakableGroupName = _boundaryAs<String>(
        raw_speakableGroupName,
        speakableGroupNamePointer,
        violations,
      );
    }
    final Object? raw_serviceName = rawMap['serviceName'];
    String? _serviceName;
    if (raw_serviceName != null) {
      _serviceName = _boundaryAs<String>(
        raw_serviceName,
        serviceNamePointer,
        violations,
      );
    }
    final Object? raw_senderIdentifier = rawMap['senderIdentifier'];
    String? _senderIdentifier;
    if (raw_senderIdentifier != null) {
      _senderIdentifier = _boundaryAs<String>(
        raw_senderIdentifier,
        senderIdentifierPointer,
        violations,
      );
    }
    final Object? raw_imageFilePath = rawMap['imageFilePath'];
    String? _imageFilePath;
    if (raw_imageFilePath != null) {
      _imageFilePath = _boundaryAs<String>(
        raw_imageFilePath,
        imageFilePathPointer,
        violations,
      );
    }
    final Object? raw_subject = rawMap['subject'];
    String? _subject;
    if (raw_subject != null) {
      _subject = _boundaryAs<String>(raw_subject, subjectPointer, violations);
    }
    if (violations.isNotEmpty) {
      return BoundaryErr<SharedMedia>(
        targetType: 'SharedMedia',
        violations: violations,
      );
    }
    return BoundaryOk<SharedMedia>(
      SharedMedia.fromTrusted(
        attachments: _attachments,
        recipientIdentifiers: _recipientIdentifiers,
        conversationIdentifier: _conversationIdentifier,
        content: _content,
        speakableGroupName: _speakableGroupName,
        serviceName: _serviceName,
        senderIdentifier: _senderIdentifier,
        imageFilePath: _imageFilePath,
        subject: _subject,
      ),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding SharedMedia',
      );
    }
    final map = <String, Object?>{};
    final _attachments = this.attachments;
    if (_attachments != null) {
      map['attachments'] = _attachments
          .map((e) => e.toWire(depth: depth + 1, maxDepth: maxDepth))
          .toList();
    }
    final _recipientIdentifiers = this.recipientIdentifiers;
    if (_recipientIdentifiers != null) {
      map['recipientIdentifiers'] = _recipientIdentifiers;
    }
    final _conversationIdentifier = this.conversationIdentifier;
    if (_conversationIdentifier != null) {
      map['conversationIdentifier'] = _conversationIdentifier;
    }
    final _content = this.content;
    if (_content != null) {
      map['content'] = _content;
    }
    final _speakableGroupName = this.speakableGroupName;
    if (_speakableGroupName != null) {
      map['speakableGroupName'] = _speakableGroupName;
    }
    final _serviceName = this.serviceName;
    if (_serviceName != null) {
      map['serviceName'] = _serviceName;
    }
    final _senderIdentifier = this.senderIdentifier;
    if (_senderIdentifier != null) {
      map['senderIdentifier'] = _senderIdentifier;
    }
    final _imageFilePath = this.imageFilePath;
    if (_imageFilePath != null) {
      map['imageFilePath'] = _imageFilePath;
    }
    final _subject = this.subject;
    if (_subject != null) {
      map['subject'] = _subject;
    }
    return map;
  }

  static ZorphyBoundaryResult<SharedMedia> fromJson(Map<String, dynamic> json) {
    return SharedMedia.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [SharedMedia].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<SharedMedia, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      attachmentsPointer => ZorphyLens<SharedMedia, Object?>(
        path: attachmentsPointer,
        get: (root) => root.attachments,
        set: (root, value) =>
            root.copyWith(attachments: value as List<SharedAttachment>?),
      ),
      recipientIdentifiersPointer => ZorphyLens<SharedMedia, Object?>(
        path: recipientIdentifiersPointer,
        get: (root) => root.recipientIdentifiers,
        set: (root, value) =>
            root.copyWith(recipientIdentifiers: value as List<String?>?),
      ),
      conversationIdentifierPointer => ZorphyLens<SharedMedia, Object?>(
        path: conversationIdentifierPointer,
        get: (root) => root.conversationIdentifier,
        set: (root, value) =>
            root.copyWith(conversationIdentifier: value as String?),
      ),
      contentPointer => ZorphyLens<SharedMedia, Object?>(
        path: contentPointer,
        get: (root) => root.content,
        set: (root, value) => root.copyWith(content: value as String?),
      ),
      speakableGroupNamePointer => ZorphyLens<SharedMedia, Object?>(
        path: speakableGroupNamePointer,
        get: (root) => root.speakableGroupName,
        set: (root, value) =>
            root.copyWith(speakableGroupName: value as String?),
      ),
      serviceNamePointer => ZorphyLens<SharedMedia, Object?>(
        path: serviceNamePointer,
        get: (root) => root.serviceName,
        set: (root, value) => root.copyWith(serviceName: value as String?),
      ),
      senderIdentifierPointer => ZorphyLens<SharedMedia, Object?>(
        path: senderIdentifierPointer,
        get: (root) => root.senderIdentifier,
        set: (root, value) => root.copyWith(senderIdentifier: value as String?),
      ),
      imageFilePathPointer => ZorphyLens<SharedMedia, Object?>(
        path: imageFilePathPointer,
        get: (root) => root.imageFilePath,
        set: (root, value) => root.copyWith(imageFilePath: value as String?),
      ),
      subjectPointer => ZorphyLens<SharedMedia, Object?>(
        path: subjectPointer,
        get: (root) => root.subject,
        set: (root, value) => root.copyWith(subject: value as String?),
      ),
      _ => null,
    };
  }
}

abstract interface class SharedMediaCopyWith {
  SharedMedia call({
    Object? attachments = _sentinel,
    Object? recipientIdentifiers = _sentinel,
    Object? conversationIdentifier = _sentinel,
    Object? content = _sentinel,
    Object? speakableGroupName = _sentinel,
    Object? serviceName = _sentinel,
    Object? senderIdentifier = _sentinel,
    Object? imageFilePath = _sentinel,
    Object? subject = _sentinel,
  });
}

final class _SharedMediaCopyWith implements SharedMediaCopyWith {
  const _SharedMediaCopyWith(this._value);

  final SharedMedia _value;

  @override
  SharedMedia call({
    Object? attachments = _sentinel,
    Object? recipientIdentifiers = _sentinel,
    Object? conversationIdentifier = _sentinel,
    Object? content = _sentinel,
    Object? speakableGroupName = _sentinel,
    Object? serviceName = _sentinel,
    Object? senderIdentifier = _sentinel,
    Object? imageFilePath = _sentinel,
    Object? subject = _sentinel,
  }) {
    _value;
    return SharedMedia.fromTrusted(
      attachments: _zorphyCopyWithIdentical(attachments, _sentinel)
          ? _value.attachments
          : attachments as List<SharedAttachment>?,
      recipientIdentifiers:
          _zorphyCopyWithIdentical(recipientIdentifiers, _sentinel)
          ? _value.recipientIdentifiers
          : recipientIdentifiers as List<String?>?,
      conversationIdentifier:
          _zorphyCopyWithIdentical(conversationIdentifier, _sentinel)
          ? _value.conversationIdentifier
          : conversationIdentifier as String?,
      content: _zorphyCopyWithIdentical(content, _sentinel)
          ? _value.content
          : content as String?,
      speakableGroupName:
          _zorphyCopyWithIdentical(speakableGroupName, _sentinel)
          ? _value.speakableGroupName
          : speakableGroupName as String?,
      serviceName: _zorphyCopyWithIdentical(serviceName, _sentinel)
          ? _value.serviceName
          : serviceName as String?,
      senderIdentifier: _zorphyCopyWithIdentical(senderIdentifier, _sentinel)
          ? _value.senderIdentifier
          : senderIdentifier as String?,
      imageFilePath: _zorphyCopyWithIdentical(imageFilePath, _sentinel)
          ? _value.imageFilePath
          : imageFilePath as String?,
      subject: _zorphyCopyWithIdentical(subject, _sentinel)
          ? _value.subject
          : subject as String?,
    );
  }
}

class SharedMediaMockData {
  SharedMediaMockData._();

  static SharedMedia single({int seed = 0, int depth = 0}) {
    if (depth > 8) {
      throw UnsupportedError(
        'SharedMediaMockData cannot seed a cyclic contract graph: the nested chain is deeper than 8 levels',
      );
    }
    return SharedMedia.fromTrusted(
      attachments: [
        ?SharedAttachmentMockData.maybeSingle(seed: seed, depth: depth + 1),
      ],
      recipientIdentifiers: ['recipientidentifiers-${seed}'],
      conversationIdentifier: 'conversationidentifier-${seed}',
      content: 'content-${seed}',
      speakableGroupName: 'speakablegroupname-${seed}',
      serviceName: 'servicename-${seed}',
      senderIdentifier: 'senderidentifier-${seed}',
      imageFilePath: 'imagefilepath-${seed}',
      subject: 'subject-${seed}',
    );
  }

  static SharedMedia? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<SharedMedia> list({int count = 10}) {
    return List<SharedMedia>.generate(count, (index) => single(seed: index));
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

List<FieldViolation> _boundaryPrefix(
  List<FieldViolation> violations,
  String path,
) {
  return violations
      .map(
        (violation) => FieldViolation(
          path: path + violation.path,
          expected: violation.expected,
          actual: violation.actual,
          code: violation.code,
        ),
      )
      .toList();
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

/// Typed lenses over [SharedMedia] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `SharedMedia.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class SharedMediaLenses {
  const SharedMediaLenses();

  ZorphyLens<SharedMedia, List<SharedAttachment>?> get attachments =>
      const ZorphyLens<SharedMedia, List<SharedAttachment>?>(
        path: SharedMedia.attachmentsPointer,
        get: _getAttachments,
        set: _setAttachments,
      );

  static List<SharedAttachment>? _getAttachments(SharedMedia root) =>
      root.attachments;

  static SharedMedia _setAttachments(
    SharedMedia root,
    List<SharedAttachment>? value,
  ) => root.copyWith(attachments: value);

  ZorphyLens<SharedMedia, List<String?>?> get recipientIdentifiers =>
      const ZorphyLens<SharedMedia, List<String?>?>(
        path: SharedMedia.recipientIdentifiersPointer,
        get: _getRecipientIdentifiers,
        set: _setRecipientIdentifiers,
      );

  static List<String?>? _getRecipientIdentifiers(SharedMedia root) =>
      root.recipientIdentifiers;

  static SharedMedia _setRecipientIdentifiers(
    SharedMedia root,
    List<String?>? value,
  ) => root.copyWith(recipientIdentifiers: value);

  ZorphyLens<SharedMedia, String?> get conversationIdentifier =>
      const ZorphyLens<SharedMedia, String?>(
        path: SharedMedia.conversationIdentifierPointer,
        get: _getConversationIdentifier,
        set: _setConversationIdentifier,
      );

  static String? _getConversationIdentifier(SharedMedia root) =>
      root.conversationIdentifier;

  static SharedMedia _setConversationIdentifier(
    SharedMedia root,
    String? value,
  ) => root.copyWith(conversationIdentifier: value);

  ZorphyLens<SharedMedia, String?> get content =>
      const ZorphyLens<SharedMedia, String?>(
        path: SharedMedia.contentPointer,
        get: _getContent,
        set: _setContent,
      );

  static String? _getContent(SharedMedia root) => root.content;

  static SharedMedia _setContent(SharedMedia root, String? value) =>
      root.copyWith(content: value);

  ZorphyLens<SharedMedia, String?> get speakableGroupName =>
      const ZorphyLens<SharedMedia, String?>(
        path: SharedMedia.speakableGroupNamePointer,
        get: _getSpeakableGroupName,
        set: _setSpeakableGroupName,
      );

  static String? _getSpeakableGroupName(SharedMedia root) =>
      root.speakableGroupName;

  static SharedMedia _setSpeakableGroupName(SharedMedia root, String? value) =>
      root.copyWith(speakableGroupName: value);

  ZorphyLens<SharedMedia, String?> get serviceName =>
      const ZorphyLens<SharedMedia, String?>(
        path: SharedMedia.serviceNamePointer,
        get: _getServiceName,
        set: _setServiceName,
      );

  static String? _getServiceName(SharedMedia root) => root.serviceName;

  static SharedMedia _setServiceName(SharedMedia root, String? value) =>
      root.copyWith(serviceName: value);

  ZorphyLens<SharedMedia, String?> get senderIdentifier =>
      const ZorphyLens<SharedMedia, String?>(
        path: SharedMedia.senderIdentifierPointer,
        get: _getSenderIdentifier,
        set: _setSenderIdentifier,
      );

  static String? _getSenderIdentifier(SharedMedia root) =>
      root.senderIdentifier;

  static SharedMedia _setSenderIdentifier(SharedMedia root, String? value) =>
      root.copyWith(senderIdentifier: value);

  ZorphyLens<SharedMedia, String?> get imageFilePath =>
      const ZorphyLens<SharedMedia, String?>(
        path: SharedMedia.imageFilePathPointer,
        get: _getImageFilePath,
        set: _setImageFilePath,
      );

  static String? _getImageFilePath(SharedMedia root) => root.imageFilePath;

  static SharedMedia _setImageFilePath(SharedMedia root, String? value) =>
      root.copyWith(imageFilePath: value);

  ZorphyLens<SharedMedia, String?> get subject =>
      const ZorphyLens<SharedMedia, String?>(
        path: SharedMedia.subjectPointer,
        get: _getSubject,
        set: _setSubject,
      );

  static String? _getSubject(SharedMedia root) => root.subject;

  static SharedMedia _setSubject(SharedMedia root, String? value) =>
      root.copyWith(subject: value);
}

/// Typed field descriptors over [SharedMedia] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `SharedMediaFields.all`.
abstract final class SharedMediaFields {
  static const ZorphyField<SharedMedia, List<SharedAttachment>?> attachments =
      ZorphyField<SharedMedia, List<SharedAttachment>?>(
        name: 'attachments',
        jsonKey: 'attachments',
        pointer: SharedMedia.attachmentsPointer,
        get: _getAttachments,
        set: _setAttachments,
      );

  static const ZorphyField<SharedMedia, List<String?>?> recipientIdentifiers =
      ZorphyField<SharedMedia, List<String?>?>(
        name: 'recipientIdentifiers',
        jsonKey: 'recipientIdentifiers',
        pointer: SharedMedia.recipientIdentifiersPointer,
        get: _getRecipientIdentifiers,
        set: _setRecipientIdentifiers,
      );

  static const ZorphyField<SharedMedia, String?> conversationIdentifier =
      ZorphyField<SharedMedia, String?>(
        name: 'conversationIdentifier',
        jsonKey: 'conversationIdentifier',
        pointer: SharedMedia.conversationIdentifierPointer,
        get: _getConversationIdentifier,
        set: _setConversationIdentifier,
      );

  static const ZorphyField<SharedMedia, String?> content =
      ZorphyField<SharedMedia, String?>(
        name: 'content',
        jsonKey: 'content',
        pointer: SharedMedia.contentPointer,
        get: _getContent,
        set: _setContent,
      );

  static const ZorphyField<SharedMedia, String?> speakableGroupName =
      ZorphyField<SharedMedia, String?>(
        name: 'speakableGroupName',
        jsonKey: 'speakableGroupName',
        pointer: SharedMedia.speakableGroupNamePointer,
        get: _getSpeakableGroupName,
        set: _setSpeakableGroupName,
      );

  static const ZorphyField<SharedMedia, String?> serviceName =
      ZorphyField<SharedMedia, String?>(
        name: 'serviceName',
        jsonKey: 'serviceName',
        pointer: SharedMedia.serviceNamePointer,
        get: _getServiceName,
        set: _setServiceName,
      );

  static const ZorphyField<SharedMedia, String?> senderIdentifier =
      ZorphyField<SharedMedia, String?>(
        name: 'senderIdentifier',
        jsonKey: 'senderIdentifier',
        pointer: SharedMedia.senderIdentifierPointer,
        get: _getSenderIdentifier,
        set: _setSenderIdentifier,
      );

  static const ZorphyField<SharedMedia, String?> imageFilePath =
      ZorphyField<SharedMedia, String?>(
        name: 'imageFilePath',
        jsonKey: 'imageFilePath',
        pointer: SharedMedia.imageFilePathPointer,
        get: _getImageFilePath,
        set: _setImageFilePath,
      );

  static const ZorphyField<SharedMedia, String?> subject =
      ZorphyField<SharedMedia, String?>(
        name: 'subject',
        jsonKey: 'subject',
        pointer: SharedMedia.subjectPointer,
        get: _getSubject,
        set: _setSubject,
      );

  static final List<ZorphyField<SharedMedia, Object?>> all = List.unmodifiable([
    attachments.asObject,
    recipientIdentifiers.asObject,
    conversationIdentifier.asObject,
    content.asObject,
    speakableGroupName.asObject,
    serviceName.asObject,
    senderIdentifier.asObject,
    imageFilePath.asObject,
    subject.asObject,
  ]);

  static List<SharedAttachment>? _getAttachments(SharedMedia root) =>
      root.attachments;

  static SharedMedia _setAttachments(
    SharedMedia root,
    List<SharedAttachment>? value,
  ) => root.copyWith(attachments: value);

  static List<String?>? _getRecipientIdentifiers(SharedMedia root) =>
      root.recipientIdentifiers;

  static SharedMedia _setRecipientIdentifiers(
    SharedMedia root,
    List<String?>? value,
  ) => root.copyWith(recipientIdentifiers: value);

  static String? _getConversationIdentifier(SharedMedia root) =>
      root.conversationIdentifier;

  static SharedMedia _setConversationIdentifier(
    SharedMedia root,
    String? value,
  ) => root.copyWith(conversationIdentifier: value);

  static String? _getContent(SharedMedia root) => root.content;

  static SharedMedia _setContent(SharedMedia root, String? value) =>
      root.copyWith(content: value);

  static String? _getSpeakableGroupName(SharedMedia root) =>
      root.speakableGroupName;

  static SharedMedia _setSpeakableGroupName(SharedMedia root, String? value) =>
      root.copyWith(speakableGroupName: value);

  static String? _getServiceName(SharedMedia root) => root.serviceName;

  static SharedMedia _setServiceName(SharedMedia root, String? value) =>
      root.copyWith(serviceName: value);

  static String? _getSenderIdentifier(SharedMedia root) =>
      root.senderIdentifier;

  static SharedMedia _setSenderIdentifier(SharedMedia root, String? value) =>
      root.copyWith(senderIdentifier: value);

  static String? _getImageFilePath(SharedMedia root) => root.imageFilePath;

  static SharedMedia _setImageFilePath(SharedMedia root, String? value) =>
      root.copyWith(imageFilePath: value);

  static String? _getSubject(SharedMedia root) => root.subject;

  static SharedMedia _setSubject(SharedMedia root, String? value) =>
      root.copyWith(subject: value);
}

/// The reflection-free value descriptor for [SharedMedia] (arrrrny/zorphy#1167).
final class _SharedMediaDescriptor
    implements ZorphyValueDescriptor<SharedMedia> {
  const _SharedMediaDescriptor._();

  String get typeName {
    return 'SharedMedia';
  }

  List<Field<SharedMedia, Object?>> get fields {
    return [
      Field<SharedMedia, Object?>(
        'attachments',
        (entity) => entity.attachments,
        (entity, value) =>
            entity.copyWith(attachments: value as List<SharedAttachment>?),
      ),
      Field<SharedMedia, Object?>(
        'recipientIdentifiers',
        (entity) => entity.recipientIdentifiers,
        (entity, value) =>
            entity.copyWith(recipientIdentifiers: value as List<String?>?),
      ),
      Field<SharedMedia, Object?>(
        'conversationIdentifier',
        (entity) => entity.conversationIdentifier,
        (entity, value) =>
            entity.copyWith(conversationIdentifier: value as String?),
      ),
      Field<SharedMedia, Object?>(
        'content',
        (entity) => entity.content,
        (entity, value) => entity.copyWith(content: value as String?),
      ),
      Field<SharedMedia, Object?>(
        'speakableGroupName',
        (entity) => entity.speakableGroupName,
        (entity, value) =>
            entity.copyWith(speakableGroupName: value as String?),
      ),
      Field<SharedMedia, Object?>(
        'serviceName',
        (entity) => entity.serviceName,
        (entity, value) => entity.copyWith(serviceName: value as String?),
      ),
      Field<SharedMedia, Object?>(
        'senderIdentifier',
        (entity) => entity.senderIdentifier,
        (entity, value) => entity.copyWith(senderIdentifier: value as String?),
      ),
      Field<SharedMedia, Object?>(
        'imageFilePath',
        (entity) => entity.imageFilePath,
        (entity, value) => entity.copyWith(imageFilePath: value as String?),
      ),
      Field<SharedMedia, Object?>(
        'subject',
        (entity) => entity.subject,
        (entity, value) => entity.copyWith(subject: value as String?),
      ),
    ];
  }

  Map<String, Object?> toWire(SharedMedia entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<SharedMedia> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return SharedMedia.fromWire(raw, mode: mode);
  }

  Field<SharedMedia, Object?>? fieldByPath(String jsonPointer) {
    final name = jsonPointer.startsWith('/')
        ? jsonPointer.substring(1)
        : jsonPointer;
    for (final field in fields) {
      if (field.name == name) return field;
    }
    return null;
  }
}
