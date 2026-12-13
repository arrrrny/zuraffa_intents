import 'package:zorphy_annotation/zorphy_annotation.dart';

import '../enums/index.dart';

part 'shared_attachment.zorphy.dart';

/// Shared attachment entity — one file carried inside a shared payload.
@ZorphyValue()
abstract class $SharedAttachment {
  /// The path to the file on device.
  String get path;

  /// The kind of payload the file carries.
  SharedAttachmentType get type;
}
