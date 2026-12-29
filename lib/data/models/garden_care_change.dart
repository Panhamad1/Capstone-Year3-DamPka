import 'dart:convert';

import '../services/operation_id.dart';
import 'garden_care_snapshot.dart';

/// Immutable retry identity and payload. A lost response never creates a second log.
class GardenCareChange {
  GardenCareChange(
    GardenCareSnapshot base,
    this.kind,
    Map<String, Object?> payload,
  ) : id = newOperationId(),
      entryId = base.entry.id,
      revision = base.revision,
      _payload = jsonEncode(payload);
  final String id, entryId, kind, _payload;
  final int revision;
  Map<String, dynamic> toRequest() => {
    'action': ['settings', 'delete', 'item.create'].contains(kind)
        ? 'gardens.entry.save'
        : 'gardens.care.save',
    'garden_entry_id': entryId,
    'operation_id': id,
    'expected_revision': revision,
    'kind': kind,
    'payload': jsonDecode(_payload),
  };
}
