import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models/garden_photo.dart';
import '../../data/models/session_exception.dart';
import '../../data/services/operation_id.dart';
import '../../l10n/app_localizations.dart';
import '../../platform/garden_photo_picker.dart';
import '../auth/authentication_gate.dart';
import '../library/garden_setup_flow.dart';
import '../library/library_widgets.dart';
import 'care_tracker_widgets.dart';

/// All private views/drafts live under one lifecycle guard, including full images.
class PrivatePhotoJournalView extends StatefulWidget {
  const PrivatePhotoJournalView({
    super.key,
    required this.entryId,
    required this.name,
    required this.load,
    required this.image,
    required this.upload,
    required this.remove,
    required this.pick,
  });
  final String entryId, name;
  final Future<GardenPhotoPage> Function(int offset) load;
  final Future<GardenPhotoImage> Function(String id) image;
  final Future<void> Function(GardenPhotoUpload) upload;
  final Future<void> Function(String id, String operationId) remove;
  final Future<PickedGardenPhoto?> Function() pick;
  @override
  State<PrivatePhotoJournalView> createState() =>
      _PrivatePhotoJournalViewState();
}

class _PrivatePhotoJournalViewState extends State<PrivatePhotoJournalView>
    with WidgetsBindingObserver {
  late Future<GardenPhotoPage> _load;
  Future<GardenPhotoImage>? _image;
  String? _selected;
  int _offset = 0;
  bool _locked = false,
      _adding = false,
      _deleting = false,
      _busy = false,
      _accessDenied = false,
      _deleteConflict = false;
  String? _deleteOperation, _error;
  bool _choosingPhoto = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load = Future.sync(() => widget.load(0));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _reload([int offset = 0]) => setState(() {
    _offset = offset;
    _adding = false;
    _selected = null;
    _image = null;
    _deleting = false;
    _deleteOperation = null;
    _error = null;
    _deleteConflict = false;
    _load = Future.sync(() => widget.load(offset));
  });
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => setState(() {
    // Only the authenticated Mini App can retain an editor after picking.
    // The gate hides it until the same account is verified and disposes it
    // on rejection. Standalone previews still discard completed drafts.
    if (_adding &&
        state != AppLifecycleState.detached &&
        (_choosingPhoto ||
            _locked ||
            context.findAncestorWidgetOfExactType<AuthenticationGate>() !=
                null)) {
      _locked = state != AppLifecycleState.resumed;
      return;
    }
    _locked = state != AppLifecycleState.resumed;
    _adding = false;
    // Drop saved pixels on every interruption. Keep only the photo ID so
    // returning requires a fresh, owner-authorized read, even on the same tab.
    _image = null;
    if (_busy || _accessDenied || state == AppLifecycleState.detached) {
      _selected = null;
      _offset = 0;
    }
    _deleting = false;
    _deleteOperation = null;
    _error = null;
    _accessDenied = false;
    _deleteConflict = false;
    _load = _locked || _selected != null
        ? Completer<GardenPhotoPage>().future
        : Future.sync(() => widget.load(_offset));
  });
  Future<PickedGardenPhoto?> _pickPhoto() async {
    _choosingPhoto = true;
    try {
      return await widget.pick();
    } finally {
      _choosingPhoto = false;
    }
  }

  Future<GardenPhotoImage> _loadPhoto(String id) async {
    try {
      return await Future.sync(() => widget.image(id));
    } on SessionException catch (e) {
      if (mounted && [401, 403].contains(e.statusCode)) {
        setState(() => _accessDenied = true);
      } else if (mounted &&
          !_locked &&
          _selected == id &&
          e.statusCode == 404) {
        // Another device may have deleted the selected photo while away.
        _reload();
      }
      rethrow;
    }
  }

  Future<void> _remove() async {
    if (_busy || _selected == null) return;
    final id = _selected!;
    _deleteOperation ??= newOperationId();
    final operation = _deleteOperation!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.remove(id, operation);
      if (mounted && !_locked && _selected == id) _reload();
    } catch (e) {
      if (mounted && !_locked && _selected == id) {
        setState(() {
          if (e is SessionException && [401, 403].contains(e.statusCode)) {
            _accessDenied = true;
          }
          _deleteConflict =
              e is SessionException && [404, 409].contains(e.statusCode);
          _error = AppLocalizations.of(context).photoSaveUnconfirmed;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _failure(Object? error, VoidCallback retry) {
    final s = AppLocalizations.of(context),
        denied =
            error is SessionException &&
            [401, 403, 404].contains(error.statusCode);
    return TrackerPanel(
      title: denied ? s.myGardenStagingSessionHelp : s.photoUnavailable,
      children: [if (!denied) TrackerAction(s.libraryRetry, onPressed: retry)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    if (_accessDenied) {
      return Scaffold(
        appBar: AppBar(title: Text(s.trackerPhotos)),
        body: Center(child: Text(s.myGardenStagingSessionHelp)),
      );
    }
    if (_adding) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Offstage(
            offstage: _locked,
            child: ExcludeFocus(
              excluding: _locked,
              child: PrivatePhotoUploadEditor(
                entryId: widget.entryId,
                name: widget.name,
                pick: _pickPhoto,
                save: widget.upload,
                onSaved: () => _reload(),
                onBack: () => _reload(),
                onAccessError: () => setState(() {
                  _adding = false;
                  _accessDenied = true;
                }),
              ),
            ),
          ),
          if (_locked)
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        ],
      );
    }
    if (_locked) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      backgroundColor: libraryBackground,
      appBar: AppBar(title: Text(s.trackerPhotos)),
      body: _selected != null
          ? FutureBuilder<GardenPhotoImage>(
              future: _image ??= _loadPhoto(_selected!),
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: _failure(
                      snapshot.error,
                      () => setState(
                        () =>
                            _image = Future.sync(() => _loadPhoto(_selected!)),
                      ),
                    ),
                  );
                }
                final data = snapshot.requireData;
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    TrackerPanel(
                      title: widget.name,
                      description: s.photoPrivateEntry,
                      children: const [],
                    ),
                    const SizedBox(height: 16),
                    PrivatePhotoPixels(data: data),
                    const SizedBox(height: 16),
                    TrackerPanel(
                      title: data.photo.caption,
                      description: MaterialLocalizations.of(context)
                          .formatFullDate(
                            (data.photo.takenAt ?? data.photo.createdAt)
                                .toLocal(),
                          ),
                      children: const [],
                    ),
                    const SizedBox(height: 16),
                    if (_deleting) ...[
                      TrackerPanel(
                        title: s.photoDelete,
                        description: s.photoDeleteHelp,
                        children: const [],
                      ),
                      if (_error != null) Text(_error!),
                      TrackerAction(
                        _deleteConflict
                            ? s.trackerReloadPlan
                            : _deleteOperation == null
                            ? s.trackerConfirmDelete
                            : s.libraryRetry,
                        onPressed: _busy
                            ? null
                            : _deleteConflict
                            ? () => _reload()
                            : _remove,
                      ),
                      if (!_busy)
                        TrackerAction(
                          s.cancel,
                          onPressed: () => setState(() => _deleting = false),
                        ),
                    ] else
                      TrackerAction(
                        s.photoDelete,
                        onPressed: () => setState(() => _deleting = true),
                      ),
                    TrackerAction(
                      s.back,
                      onPressed: _busy ? null : () => _reload(_offset),
                    ),
                  ],
                );
              },
            )
          : FutureBuilder<GardenPhotoPage>(
              future: _load,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: _failure(snapshot.error, () => _reload(_offset)),
                  );
                }
                final page = snapshot.requireData;
                return RefreshIndicator(
                  onRefresh: () async {
                    _reload();
                    await _load;
                  },
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: page.photos.length + 2,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TrackerPanel(
                              title: widget.name,
                              description: s.photoPrivateEntry,
                              children: [
                                if (page.usage case final usage?) ...[
                                  Text(
                                    s.photoUsage(
                                      usage.entryCount,
                                      usage.accountCount,
                                      (usage.bytes / 1048576).toStringAsFixed(
                                        2,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  LinearProgressIndicator(
                                    value: (usage.bytes / PhotoUsage.maxBytes)
                                        .clamp(0.0, 1.0),
                                  ),
                                  if (usage.full)
                                    Text(
                                      usage.entryCount >= 10
                                          ? s.photoEntryFull
                                          : usage.accountCount >= 50
                                          ? s.photoAccountFull
                                          : s.photoStorageFull,
                                    ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 16),
                            if (page.photos.isEmpty)
                              TrackerPanel(
                                title: s.photoNoPhotos,
                                description: s.photoNoPhotosHelp,
                                children: const [],
                              ),
                            TrackerAction(
                              s.photoAdd,
                              primary: true,
                              onPressed: page.usage?.full == true
                                  ? null
                                  : () => setState(() => _adding = true),
                            ),
                            const SizedBox(height: 16),
                          ],
                        );
                      }
                      if (index == page.photos.length + 1) {
                        return Column(
                          children: [
                            if (_offset > 0)
                              TrackerAction(
                                s.previousPage,
                                onPressed: () =>
                                    _reload(_offset >= 50 ? _offset - 50 : 0),
                              ),
                            if (page.nextOffset != null)
                              TrackerAction(
                                s.nextPage,
                                onPressed: () => _reload(page.nextOffset!),
                              ),
                          ],
                        );
                      }
                      final photo = page.photos[index - 1];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: TrackerPanel(
                          title: photo.caption,
                          description: MaterialLocalizations.of(context)
                              .formatFullDate(
                                (photo.takenAt ?? photo.createdAt).toLocal(),
                              ),
                          children: [
                            _JournalThumbnail(
                              key: ValueKey(photo.id),
                              load: () => _loadPhoto(photo.id),
                            ),
                            TrackerAction(
                              s.photoOpen,
                              onPressed: () => setState(() {
                                _selected = photo.id;
                                _image = null;
                              }),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}

class _JournalThumbnail extends StatefulWidget {
  const _JournalThumbnail({super.key, required this.load});
  final Future<GardenPhotoImage> Function() load;
  @override
  State<_JournalThumbnail> createState() => _JournalThumbnailState();
}

class _JournalThumbnailState extends State<_JournalThumbnail> {
  late final _load = Future.sync(widget.load);
  @override
  Widget build(BuildContext context) => FutureBuilder<GardenPhotoImage>(
    future: _load,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const SizedBox(
          height: 220,
          child: Center(child: CircularProgressIndicator()),
        );
      }
      if (snapshot.hasError) {
        return SizedBox(
          height: 220,
          child: Center(
            child: Text(AppLocalizations.of(context).photoUnavailable),
          ),
        );
      }
      return PrivatePhotoPixels(data: snapshot.requireData);
    },
  );
}

class PrivatePhotoPixels extends StatefulWidget {
  const PrivatePhotoPixels({super.key, required this.data});
  final GardenPhotoImage data;
  @override
  State<PrivatePhotoPixels> createState() => _PrivatePhotoPixelsState();
}

class _PrivatePhotoPixelsState extends State<PrivatePhotoPixels> {
  late ImageProvider _provider = _image();
  ImageProvider _image() => ResizeImage(
    MemoryImage(widget.data.bytes),
    width: 1024,
    allowUpscaling: false,
  );
  @override
  void didUpdateWidget(PrivatePhotoPixels old) {
    super.didUpdateWidget(old);
    if (!identical(old.data.bytes, widget.data.bytes)) {
      unawaited(_provider.evict());
      _provider = _image();
    }
  }

  @override
  void dispose() {
    unawaited(_provider.evict());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: Image(
      image: _provider,
      height: 220,
      width: double.infinity,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => SizedBox(
        height: 220,
        child: Center(
          child: Text(AppLocalizations.of(context).photoUnavailable),
        ),
      ),
    ),
  );
}

class PrivatePhotoUploadEditor extends StatefulWidget {
  const PrivatePhotoUploadEditor({
    super.key,
    required this.entryId,
    required this.name,
    required this.pick,
    required this.save,
    required this.onSaved,
    required this.onBack,
    required this.onAccessError,
  });
  final String entryId, name;
  final Future<PickedGardenPhoto?> Function() pick;
  final Future<void> Function(GardenPhotoUpload) save;
  final VoidCallback onSaved, onBack, onAccessError;
  @override
  State<PrivatePhotoUploadEditor> createState() =>
      _PrivatePhotoUploadEditorState();
}

class _PrivatePhotoUploadEditorState extends State<PrivatePhotoUploadEditor> {
  final _caption = TextEditingController(), _taken = TextEditingController();
  final _selectionResult = GlobalKey();
  final _errorLocation = GlobalKey();
  PickedGardenPhoto? _picked;
  GardenPhotoUpload? _operation;
  bool _busy = false, _picking = false, _conflict = false, _pickFailed = false;
  String? _error;
  @override
  void dispose() {
    _caption.dispose();
    _taken.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() {
      _picking = true;
      _pickFailed = false;
      _error = null;
    });
    try {
      final image = await widget.pick();
      if (mounted && image != null) {
        validateGardenPhotoBytes(image.bytes, image.mimeType);
        setState(() => _picked = image);
      }
    } catch (_) {
      if (mounted) {
        // Never leave a previous picture ready to upload after a bad selection.
        setState(() {
          _picked = null;
          _pickFailed = true;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _picking = false);
        // On a short Telegram window the preview can be below the fold.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final target = _selectionResult.currentContext;
          if (mounted && target != null) {
            unawaited(Scrollable.ensureVisible(target, alignment: 0.5));
          }
        });
      }
    }
  }

  Future<void> _save() async {
    if (_picked == null || _picking || _busy || _conflict) return;
    final date = _taken.text.trim().isEmpty
        ? null
        : DateTime.tryParse(_taken.text.trim());
    if (_caption.text.runes.length > 2000 ||
        (_taken.text.trim().isNotEmpty &&
            (date == null ||
                date.isAfter(DateTime.now()) ||
                !RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$')
                    .hasMatch(_taken.text.trim()) ||
                date.toIso8601String().split('T').first !=
                    _taken.text.trim()))) {
      setState(() => _error = AppLocalizations.of(context).photoInputError);
      return;
    }
    _operation ??= GardenPhotoUpload(
      entryId: widget.entryId,
      bytes: _picked!.bytes,
      mimeType: _picked!.mimeType,
      caption: _caption.text,
      takenAt: date,
    );
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.save(_operation!);
      if (mounted) widget.onSaved();
    } on SessionException catch (e) {
      if (!mounted) return;
      if ([401, 403, 404].contains(e.statusCode)) {
        widget.onAccessError();
        return;
      }
      final s = AppLocalizations.of(context);
      final limitMessage = switch (e.code) {
        'photo_entry_full' => s.photoEntryFull,
        'photo_account_full' => s.photoAccountFull,
        'photo_storage_full' => s.photoStorageFull,
        'photo_day_limit' => s.photoDayLimit,
        'photo_minute_limit' => s.photoMinuteLimit,
        _ => null,
      };
      if (limitMessage != null) {
        // A refused reservation has no saved operation. Keep the draft editable.
        setState(() {
          _busy = false;
          _operation = null;
          _error = limitMessage;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final target = _errorLocation.currentContext;
          if (mounted && target != null) {
            unawaited(Scrollable.ensureVisible(target, alignment: 0.5));
          }
        });
        return;
      }
      setState(() {
        _busy = false;
        _conflict = e.statusCode == 409 || e.statusCode == 400;
        _error = _conflict
            ? AppLocalizations.of(context).photoInputError
            : AppLocalizations.of(context).photoSaveUnconfirmed;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = AppLocalizations.of(context).photoSaveUnconfirmed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context), editable = _operation == null;
    return PopScope(
      canPop: !_busy,
      child: LibraryFormPage(
        title: s.photoAdd,
        onBack: () {
          if (!_busy) widget.onBack();
        },
        bottomAction: TrackerAction(
          _operation == null ? s.photoUpload : s.libraryRetry,
          primary: true,
          onPressed: _picked == null || _picking || _busy || _conflict
              ? null
              : _save,
        ),
        children: [
          TrackerPanel(
            title: widget.name,
            description: s.photoPrivateEntry,
            children: const [],
          ),
          TrackerPanel(
            title: s.photoChoose,
            description: s.photoChooseHelp,
            children: [
              TrackerAction(
                s.photoChoose,
                onPressed: editable && !_picking ? _pick : null,
              ),
              const SizedBox(height: 8),
              Text(s.photoUploadPolicy),
              if (_pickFailed)
                Text(
                  s.photoPickError,
                  key: _selectionResult,
                  style: libraryText(context, 14, color: Colors.red.shade800),
                ),
            ],
          ),
          if (_picked != null)
            PrivatePhotoPixels(
              key: _selectionResult,
              data: (
                photo: GardenPhoto(
                  id: 'local',
                  caption: '',
                  mimeType: _picked!.mimeType,
                  createdAt: DateTime.now(),
                ),
                bytes: _picked!.bytes,
              ),
            ),
          TextField(
            controller: _caption,
            enabled: editable,
            minLines: 2,
            maxLines: 4,
            decoration: gardenInput(context, s.photoCaption),
          ),
          TextField(
            controller: _taken,
            enabled: editable,
            decoration: gardenInput(context, s.photoTakenDate),
          ),
          if (_error != null)
            Semantics(
              key: _errorLocation,
              liveRegion: true,
              child: Text(
                _error!,
                style: libraryText(context, 14, color: Colors.red.shade800),
              ),
            ),
          if (_conflict) TrackerAction(s.back, onPressed: widget.onBack),
        ],
      ),
    );
  }
}
