import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/hosted_character.dart';
import '../domain/models.dart';
import '../presentation/controllers.dart';
import '../presentation/upload_consent.dart';
import 'core/design.dart';
import 'core/widgets.dart';
import 'voice_picker.dart';

export 'voice_picker.dart';

class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen>
    with WidgetsBindingObserver {
  HostedCharacter? character;
  HostedCharacter? _preparingImage;
  String? _editId;
  ScreenController? _controller;
  bool _closed = false, _leaving = false, _confirming = false;
  bool _assetSelectionChanged = false;
  HostedCharacter? _savedForm;
  bool _foreground = true;
  final name = TextEditingController(),
      persona = TextEditingController(),
      summary = TextEditingController(),
      greeting = TextEditingController();
  bool busy = false, dirty = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
  }

  Future<void> _load() async {
    await guarded(context, () async {
      final controller = ref.read(controllerProvider);
      _controller = controller;
      final c = widget.id == 'new'
          ? controller.newCharacter()
          : await controller.character(widget.id);
      if (!mounted || c == null) return;
      final editId = await controller.beginCharacterEdit(c);
      if (!mounted) {
        await controller.endCharacterEdit(editId, saved: false);
        return;
      }
      _editId = editId;
      _savedForm = c;
      name.text = c.name;
      persona.text = c.prompt;
      summary.text = c.summary;
      greeting.text = c.openingPrompt;
      setState(() => character = c);
      if (c.imagePath.isNotEmpty &&
          (c.assetStatus == AssetStatuses.uploading ||
              c.avatarId.isNotEmpty && AssetStatuses.pending(c.assetStatus))) {
        setState(() => _preparingImage = c);
      }
    });
  }

  HostedCharacter get draft => character!.copyWith(
    name: name.text.trim(),
    prompt: persona.text,
    summary: summary.text.trim(),
    openingPrompt: greeting.text.trim(),
  );
  Future<void> _closeSaved() async {
    if (!mounted) return;
    await _endEdit(saved: true);
    if (!mounted) return;
    setState(() {
      dirty = false;
      busy = false;
      _leaving = true;
    });
    // Let PopScope observe the saved state before requesting navigation.
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) context.pop();
  }

  Future<void> _endEdit({required bool saved}) async {
    if (_closed || _editId == null) return;
    _closed = true;
    await _controller!.endCharacterEdit(_editId!, saved: saved);
  }

  bool get _hasChanges {
    if (!dirty || character == null || _savedForm == null) return false;
    if (_assetSelectionChanged) return true;
    final current = draft.toJson(), saved = _savedForm!.toJson();
    // Remote preparation is progress, not an unsaved form change.
    for (final key in ['avatarId', 'assetStatus', 'imageId', 'revision']) {
      current.remove(key);
      saved.remove(key);
    }
    // The JSON encoding is the comparison: toJson carries a nested voice map,
    // and mapEquals judges nested collections by identity, not by content.
    return jsonEncode(current) != jsonEncode(saved);
  }

  /// Whether going ahead with this save could send the photo itself to the
  /// service: only a photo the service has never had (`imageId` empty) is
  /// uploaded; a kept original is never sent twice. A save of a character
  /// that already has its asset (`avatarId` set) queries or patches, sending
  /// nothing; a character without a photo uploads nothing. `allowAssetRecreate`
  /// is for the advanced sheet's own re-creation entry, which runs even when
  /// an asset exists but has failed.
  bool _photoMayBeSent({required bool allowAssetRecreate}) {
    final c = character;
    if (c == null || c.imagePath.isEmpty || c.imageId.isNotEmpty) return false;
    return allowAssetRecreate || c.avatarId.isEmpty;
  }

  /// The upload authorization (SAFE-05): before anything of a photo leaves
  /// the device, the account confirms owning it or being allowed to use it,
  /// and lets the service have it to generate a character from. A photo this
  /// run has already cleared is not asked about again.
  Future<bool> _ensureUploadConsent({required bool allowAssetRecreate}) async {
    final c = character;
    if (c == null) return false;
    if (!_photoMayBeSent(allowAssetRecreate: allowAssetRecreate)) return true;
    final path = c.imagePath;
    if (ref.read(uploadConsentProvider.notifier).covers(path)) return true;
    if (!mounted) return false;
    final s = context.s;
    final granted = await confirm(
      context,
      s.uploadConsentTitle,
      s.uploadConsentBody,
    );
    if (granted && mounted) {
      ref.read(uploadConsentProvider.notifier).grant(path);
    }
    return granted;
  }

  Future<void> _back() async {
    if (busy || _confirming || character == null) return;
    if (!_hasChanges) {
      await _endEdit(saved: false);
    } else {
      _confirming = true;
      FocusManager.instance.primaryFocus?.unfocus();
      final s = context.s;
      final choice = await confirmation<String>(
        context,
        s.unsavedChanges,
        s.unsavedDraft,
        actions: (dialogContext) => [
          TextButton(
            key: const Key('edit-continue'),
            onPressed: () => Navigator.of(dialogContext).pop('continue'),
            child: Text(s.continueEditing),
          ),
          TextButton(
            key: const Key('edit-discard'),
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(dialogContext).pop('discard'),
            child: Text(s.discardChanges),
          ),
          TextButton(
            key: const Key('edit-save'),
            onPressed: () => Navigator.of(dialogContext).pop('save'),
            child: Text(s.saveDraft),
          ),
        ],
      );
      _confirming = false;
      if (!mounted || choice == null || choice == 'continue') return;
      if (choice == 'save') {
        await _work(() async {
          await _controller!.saveCharacter(draft, editId: _editId);
          await _closeSaved();
        });
        return;
      }
      await _endEdit(saved: false);
    }
    if (!mounted) return;
    setState(() => _leaving = true);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) context.pop();
  }

  Future<void> _work(Future<void> Function() work) async {
    setState(() => busy = true);
    await guarded(context, work);
    if (mounted) setState(() => busy = false);
  }

  @override
  void dispose() {
    unawaited(_endEdit(saved: false));
    WidgetsBinding.instance.removeObserver(this);
    name.dispose();
    persona.dispose();
    summary.dispose();
    greeting.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      setState(() => _foreground = state == AppLifecycleState.resumed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s,
        controller = ref.read(controllerProvider),
        c = character;
    AsyncValue<HostedCharacter>? preparation;
    if (_foreground && _preparingImage != null) {
      final provider = avatarPreparationProvider((_preparingImage!, _editId!));
      preparation = ref.watch(provider);
      ref.listen(provider, (_, next) {
        final asset = next.asData?.value;
        if (asset == null || character?.imagePath != asset.imagePath) return;
        setState(
          () => character = character!.copyWith(
            avatarId: asset.avatarId,
            assetStatus: asset.assetStatus,
            imageId: asset.imageId,
          ),
        );
      });
    }
    return PopScope(
      canPop: _leaving || !_hasChanges && !busy,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) await _back();
      },
      child: AppPage(
        title: s.createTitle,
        body: c == null
            ? const Center(child: AppLoading())
            : PageBody(
                children: [
                  AppSurface(
                    color: XiaoyuDesign.surface,
                    radius: 24,
                    padding: const EdgeInsets.all(12),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 154),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            height: 64,
                            width: 64,
                            child: Portrait(c.imagePath, height: 64),
                          ),
                          gap(6),
                          AppButton(
                            key: const Key('upload-photo'),
                            plain: true,
                            icon: const Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 18,
                            ),
                            onPressed: busy
                                ? null
                                : () => _work(() async {
                                    // The authorization (SAFE-05) is asked
                                    // for the picked photo before it is even
                                    // imported: canceling clears nothing and
                                    // starts no upload.
                                    var cleared = false;
                                    final updated = await controller
                                        .choosePhoto(
                                          draft,
                                          editId: _editId,
                                          authorizeUpload: (picked) async {
                                            final s = context.s;
                                            cleared = await confirm(
                                              context,
                                              s.uploadConsentTitle,
                                              s.uploadConsentBody,
                                            );
                                            return cleared;
                                          },
                                        );
                                    if (cleared && mounted) {
                                      ref
                                          .read(uploadConsentProvider.notifier)
                                          .grant(updated.imagePath);
                                    }
                                    if (mounted) {
                                      setState(() {
                                        if (updated.imagePath !=
                                            character?.imagePath) {
                                          _preparingImage = updated;
                                          dirty = true;
                                        }
                                        character = updated;
                                      });
                                    }
                                  }),
                            child: Text(s.uploadPhoto),
                          ),
                        ],
                      ),
                    ),
                  ),
                  gap(6),
                  Text(
                    s.photoHint,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (preparation != null && controller.signedIn) ...[
                    gap(6),
                    Text(
                      preparation.when(
                        loading: () => s.status('uploading'),
                        error: (error, _) => s.error(
                          error is AppFailure ? error.code : 'network',
                        ),
                        data: (asset) =>
                            asset.assetStatus == AssetStatuses.failed
                            ? s.error('avatarFailed')
                            : s.status(asset.assetStatus),
                      ),
                      key: const Key('photo-preparation-status'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  gap(18),
                  AppField(
                    key: const Key('character-name'),
                    controller: name,
                    label: '${s.characterName} *',
                    maxLength: 30,
                    onChanged: (_) => setState(() => dirty = true),
                  ),
                  gap(16),
                  _personaField(),
                  gap(16),
                  Row(
                    children: [
                      Expanded(child: Text(s.knowledge)),
                      const Text(
                        'Beta',
                        style: TextStyle(
                          fontSize: 10,
                          color: XiaoyuDesign.lavender,
                        ),
                      ),
                    ],
                  ),
                  gap(6),
                  AppButton(
                    key: const Key('knowledge-entry'),
                    onPressed: () => notice(context, s.knowledgeUnavailable),
                    icon: const Icon(Icons.upload_file, size: 18),
                    child: Text(s.chooseDocument),
                  ),
                  gap(4),
                  Text(
                    s.knowledgeUnavailable,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  gap(16),
                  AppSurface(
                    radius: 16,
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      key: const Key('choose-voice'),
                      title: Text(s.voice),
                      subtitle: Text(
                        voiceSelectionLabel(
                          context,
                          c.voice.provider,
                          c.voice.id,
                          platform: ref.read(controllerProvider).platform,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right, size: 18),
                      onTap: busy
                          ? null
                          : () async {
                              final voice = await chooseVoice(
                                context,
                                c.voice.id,
                                provider: c.voice.provider,
                              );
                              if (voice != null && mounted) {
                                setState(() {
                                  character = character!.copyWith(voice: voice);
                                  dirty = true;
                                });
                              }
                            },
                    ),
                  ),
                  gap(16),
                  AppButton(
                    key: const Key('editor-save'),
                    primary: true,
                    onPressed: busy
                        ? null
                        : () => _work(() async {
                            // A save that would send the photo asks first
                            // (SAFE-05); anything else goes straight out.
                            if (!await _ensureUploadConsent(
                              allowAssetRecreate: false,
                            )) {
                              return;
                            }
                            final updated = await controller.submitCharacter(
                              draft,
                              editId: _editId,
                            );
                            if (context.mounted) {
                              setState(() {
                                character = updated;
                                dirty = false;
                                _savedForm = draft;
                                _assetSelectionChanged = false;
                              });
                              if (updated.ready) {
                                await _closeSaved();
                              } else {
                                notice(
                                  context,
                                  s.error(
                                    updated.assetStatus == AssetStatuses.failed
                                        ? 'avatarFailed'
                                        : 'avatarProcessing',
                                  ),
                                );
                              }
                            }
                          }),
                    child: Text(s.submit),
                  ),
                  gap(8),
                  AppButton(
                    key: const Key('advanced-settings'),
                    plain: true,
                    onPressed: busy ? null : _advanced,
                    child: Text(s.advancedSettings),
                  ),
                  if (busy) const AppLoading(),
                ],
              ),
      ),
    );
  }

  Widget _personaField() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              context.s.persona,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          ValueListenableBuilder(
            valueListenable: persona,
            builder: (_, value, _) => Text(
              '${value.text.characters.length}/50000',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
      gap(6),
      TextField(
        key: const Key('persona-input'),
        controller: persona,
        minLines: 4,
        maxLines: 8,
        inputFormatters: [LengthLimitingTextInputFormatter(50000)],
        onChanged: (_) => setState(() => dirty = true),
        style: const TextStyle(fontSize: 13),
        decoration: InputDecoration(hintText: context.s.personaHint),
      ),
    ],
  );

  Future<void> _advanced() async {
    final controller = ref.read(controllerProvider);
    await sheet<void>(
      context,
      StatefulBuilder(
        builder: (panelContext, refreshPanel) {
          final s = panelContext.s, c = character!;
          Future<void> work(Future<void> Function() command) async {
            final pending = _work(command);
            refreshPanel(() {});
            await pending;
            if (panelContext.mounted) refreshPanel(() {});
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.advancedSettings,
                style: Theme.of(panelContext).textTheme.titleLarge,
              ),
              gap(16),
              AppField(
                key: const Key('summary-input'),
                controller: summary,
                label: s.summary,
                maxLength: 180,
                onChanged: (_) => setState(() => dirty = true),
              ),
              gap(16),
              AppField(
                key: const Key('greeting-input'),
                controller: greeting,
                label: s.greeting,
                maxLength: 200,
                onChanged: (_) => setState(() => dirty = true),
              ),
              Text(s.status(c.assetStatus)),
              gap(12),
              // The photo asset is remade here: a failed or unknown upload keeps
              // the original (CHAR-10), and only the user asks for another try.
              if (c.avatarId.isEmpty || c.assetStatus == AssetStatuses.failed)
                AppButton(
                  key: const Key('upload-avatar'),
                  onPressed: busy
                      ? null
                      : () => work(() async {
                          if (!await _ensureUploadConsent(
                            allowAssetRecreate: true,
                          )) {
                            return;
                          }
                          final v = await controller.upload(
                            draft,
                            editId: _editId,
                          );
                          if (mounted) {
                            setState(() {
                              character = v;
                              _preparingImage = v;
                              dirty = true;
                              _assetSelectionChanged = true;
                            });
                          }
                        }),
                  child: Text(s.uploadAvatar),
                ),
              if (c.avatarId.isNotEmpty)
                AppButton(
                  onPressed: busy
                      ? null
                      : () => work(() async {
                          final v = await controller.refresh(
                            draft,
                            editId: _editId,
                          );
                          if (mounted) setState(() => character = v);
                        }),
                  child: Text(s.refresh),
                ),
              gap(16),
              AppButton(
                key: const Key('draft-save'),
                primary: true,
                onPressed: busy
                    ? null
                    : () => work(() async {
                        await controller.saveCharacter(draft, editId: _editId);
                        if (mounted) setState(() => dirty = false);
                        if (panelContext.mounted) {
                          Navigator.of(panelContext).pop();
                        }
                        await _closeSaved();
                      }),
                child: Text(s.saveDraft),
              ),
              if (busy) const AppLoading(),
            ],
          );
        },
      ),
    );
  }
}
