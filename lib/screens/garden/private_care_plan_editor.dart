import 'package:flutter/material.dart';

import '../../data/models/garden_care_edit.dart';
import '../../data/models/garden_care_snapshot.dart';
import '../../data/models/session_exception.dart';
import '../../data/services/operation_id.dart';
import '../../l10n/app_localizations.dart';
import '../library/garden_setup_flow.dart';
import '../library/library_widgets.dart';
import 'care_tracker_widgets.dart';

/// Changes stay local until Save. The parent removes the editor on access lock.
class PrivateCarePlanEditor extends StatefulWidget {
  const PrivateCarePlanEditor({
    super.key,
    required this.base,
    required this.save,
    required this.onSaved,
    required this.onCancel,
    required this.onAccessError,
  });
  final GardenCareSnapshot base;
  final Future<void> Function(GardenCareEdit) save;
  final VoidCallback onSaved, onCancel;
  final ValueChanged<SessionException> onAccessError;
  @override
  State<PrivateCarePlanEditor> createState() => _PrivateCarePlanEditorState();
}

class _PrivateCarePlanEditorState extends State<PrivateCarePlanEditor> {
  final _form = GlobalKey<FormState>();
  late final _fields = [
    for (final task in widget.base.tasks)
      TextEditingController(text: task.description),
  ];
  late final _ids = [for (final task in widget.base.tasks) task.id];
  GardenCareEdit? _operation;
  bool _saving = false, _conflict = false;
  String? _error;

  @override
  void dispose() {
    for (final field in _fields) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _conflict || !_form.currentState!.validate()) return;
    _operation ??= GardenCareEdit.plan(widget.base, [
      for (var i = 0; i < _fields.length; i++)
        (id: _ids[i], description: _fields[i].text),
    ]);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.save(_operation!);
      if (mounted) widget.onSaved();
    } on SessionException catch (error) {
      if (!mounted) return;
      if ([401, 403, 404].contains(error.statusCode)) {
        widget.onAccessError(error);
        return;
      }
      final s = AppLocalizations.of(context);
      setState(() {
        _saving = false;
        _conflict = error.statusCode == 409;
        _error = _conflict
            ? s.trackerConflictHelp
            : s.trackerPrivateSaveUnconfirmed;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = AppLocalizations.of(context).trackerPrivateSaveUnconfirmed;
        });
      }
    }
  }

  Future<void> _remove(int index) async {
    final s = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (c) => AlertDialog(
        title: Text(s.trackerDeleteTask),
        content: Text(s.trackerPrivateRemoveHelp),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(s.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(s.trackerConfirmDelete),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _operation != null) return;
    final removed = _fields[index];
    setState(() {
      _fields.removeAt(index);
      _ids.removeAt(index);
    });
    // Wait until the old text field is unmounted before disposing its controller.
    WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return PopScope(
      canPop: !_saving,
      child: LibraryFormPage(
        title: s.trackerEditPlan,
        onBack: () {
          if (!_saving) widget.onCancel();
        },
        bottomAction: _saving
            ? const Center(child: CircularProgressIndicator())
            : _conflict
            ? TrackerAction(s.trackerReloadPlan, onPressed: widget.onSaved)
            : TrackerAction(
                _operation == null ? s.trackerSavePlan : s.libraryRetry,
                primary: true,
                onPressed: _save,
              ),
        children: [
          LibraryCard(
            title: widget.base.entry.displayName,
            description: s.trackerPrivateEditHelp,
          ),
          Form(
            key: _form,
            child: Column(
              children: [
                for (var i = 0; i < _fields.length; i++)
                  Column(
                    key: ValueKey('private-care-row-${_ids[i]}'),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: TextFormField(
                          key: ValueKey('private-care-text-$i'),
                          controller: _fields[i],
                          enabled: _operation == null,
                          minLines: 2,
                          maxLines: 5,
                          style: libraryText(context, 14),
                          decoration: gardenInput(
                            context,
                            '${s.trackerItem} ${i + 1}',
                          ),
                          validator: (value) =>
                              value == null ||
                                  value.trim().isEmpty ||
                                  value.trim().runes.length > 2000
                              ? s.trackerPrivateTextError
                              : null,
                        ),
                      ),
                      if (_operation == null)
                        TrackerAction(
                          s.trackerRemoveTask,
                          onPressed: () => _remove(i),
                        ),
                      const SizedBox(height: 16),
                    ],
                  ),
                if (_operation == null && _fields.length < 1000)
                  TrackerAction(
                    s.trackerAddTask,
                    onPressed: () => setState(() {
                      _ids.add(newOperationId());
                      _fields.add(TextEditingController());
                    }),
                  ),
              ],
            ),
          ),
          if (_error != null)
            Text(
              _error!,
              style: libraryText(context, 14, color: Colors.red.shade800),
            ),
        ],
      ),
    );
  }
}
