import 'dart:convert';
import 'dart:typed_data';

import '../services/operation_id.dart';

void validateGardenPhotoBytes(Uint8List bytes, String mime) {
  if (bytes.length < 24 || bytes.length > 5 * 1024 * 1024) {
    throw const FormatException('Invalid private image');
  }
  var width = 0, height = 0;
  final data = ByteData.sublistView(bytes);
  if (mime == 'image/png' &&
      [
        137,
        80,
        78,
        71,
        13,
        10,
        26,
        10,
      ].asMap().entries.every((e) => bytes[e.key] == e.value) &&
      String.fromCharCodes(bytes.sublist(12, 16)) == 'IHDR') {
    width = data.getUint32(16);
    height = data.getUint32(20);
  } else if (mime == 'image/jpeg' && bytes[0] == 255 && bytes[1] == 216) {
    var i = 2;
    while (i + 4 < bytes.length) {
      if (bytes[i++] != 255) break;
      while (i < bytes.length && bytes[i] == 255) {
        i++;
      }
      if (i >= bytes.length) break;
      final marker = bytes[i++];
      if (marker == 218 || marker == 217) break;
      if (marker == 1 || marker >= 208 && marker <= 215) continue;
      if (i + 2 > bytes.length) break;
      final length = data.getUint16(i);
      if (length < 2 || i + length > bytes.length) break;
      if ([
            192,
            193,
            194,
            195,
            197,
            198,
            199,
            201,
            202,
            203,
            205,
            206,
            207,
          ].contains(marker) &&
          length >= 8) {
        height = data.getUint16(i + 3);
        width = data.getUint16(i + 5);
        break;
      }
      i += length;
    }
  }
  if (width < 1 ||
      height < 1 ||
      width > 8000 ||
      height > 8000 ||
      width * height > 16000000) {
    throw const FormatException('Invalid private image dimensions');
  }
}

class GardenPhoto {
  const GardenPhoto({
    required this.id,
    required this.caption,
    required this.mimeType,
    required this.createdAt,
    this.takenAt,
  });
  final String id, caption, mimeType;
  final DateTime createdAt;
  final DateTime? takenAt;
  factory GardenPhoto.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['photo_id'] is! String ||
        !RegExp(r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$')
            .hasMatch(value['photo_id'] as String) ||
        value['caption'] is! String ||
        (value['caption'] as String).runes.length > 2000 ||
        !['image/jpeg', 'image/png'].contains(value['mime_type']) ||
        value['created_at'] is! String ||
        DateTime.tryParse(value['created_at'] as String) == null ||
        value['taken_at'] != null &&
            (value['taken_at'] is! String ||
                DateTime.tryParse(value['taken_at'] as String) == null)) {
      throw const FormatException('Invalid private photo');
    }
    return GardenPhoto(
      id: value['photo_id'] as String,
      caption: value['caption'] as String,
      mimeType: value['mime_type'] as String,
      createdAt: DateTime.parse(value['created_at'] as String),
      takenAt: value['taken_at'] == null
          ? null
          : DateTime.parse(value['taken_at'] as String),
    );
  }
}

class PhotoUsage {
  const PhotoUsage(this.entryCount, this.accountCount, this.bytes);
  final int entryCount, accountCount, bytes;
  static const maxBytes = 25 * 1024 * 1024;
  bool get full => entryCount >= 10 || accountCount >= 50 || bytes >= maxBytes;
  factory PhotoUsage.fromJson(Object? input) {
    if (input
        case {
          'entry_count': int entry,
          'account_count': int total,
          'bytes': int size,
        }
        when entry >= 0 && total >= entry && size >= 0) {
      return PhotoUsage(entry, total, size);
    }
    throw const FormatException('Invalid journal usage');
  }
}

class GardenPhotoPage {
  GardenPhotoPage(List<GardenPhoto> photos, this.nextOffset, {this.usage})
    : photos = List.unmodifiable(photos);
  final List<GardenPhoto> photos;
  final int? nextOffset;
  // Older deployments return a journal without account usage.
  final PhotoUsage? usage;
  factory GardenPhotoPage.fromJson(Map<String, dynamic> json) {
    final photos = json['photos'], next = json['next_offset'];
    if (photos is! List ||
        photos.length > 50 ||
        !json.containsKey('next_offset') ||
        next != null && (next is! int || next < 0)) {
      throw const FormatException('Invalid private journal');
    }
    final parsed = photos.map(GardenPhoto.fromJson).toList();
    if (parsed.map((p) => p.id).toSet().length != parsed.length) {
      throw const FormatException('Duplicate photo');
    }
    return GardenPhotoPage(
      parsed,
      next as int?,
      usage: json['usage'] == null ? null : PhotoUsage.fromJson(json['usage']),
    );
  }
}

class GardenPhotoUpload {
  GardenPhotoUpload({
    required this.entryId,
    required Uint8List bytes,
    required this.mimeType,
    required this.caption,
    this.takenAt,
  }) : id = newOperationId(),
       _encoded = base64Encode(bytes) {
    validateGardenPhotoBytes(bytes, mimeType);
    if (bytes.isEmpty ||
        bytes.length > 5 * 1024 * 1024 ||
        !['image/png', 'image/jpeg'].contains(mimeType) ||
        caption.runes.length > 2000) {
      throw ArgumentError('Invalid private image');
    }
  }
  final String id, entryId, mimeType, caption, _encoded;
  final DateTime? takenAt;
  Map<String, dynamic> toRequest() => {
    'action': 'upload',
    'garden_entry_id': entryId,
    'operation_id': id,
    'caption': caption,
    'taken_at': takenAt?.toUtc().toIso8601String(),
    'mime_type': mimeType,
    'bytes': _encoded,
  };
}

typedef GardenPhotoImage = ({GardenPhoto photo, Uint8List bytes});
