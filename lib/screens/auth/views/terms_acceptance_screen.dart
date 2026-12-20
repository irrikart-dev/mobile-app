import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../components/ui/ui.dart';
import '../../../core/auth/auth_service.dart';
import '../../../core/auth/profile_api.dart';
import '../../../core/legal/terms.dart';
import '../../../core/push/push_service.dart';
import '../../../core/storage/local_store.dart';
import '../../../route/route_constants.dart';

/// Mandatory, non-skippable Terms & Conditions + Privacy Policy, shown once
/// per account right after sign-in. The "I agree" box only unlocks once the
/// text has been scrolled to the very end; accepting is recorded on the
/// server (`POST /auth/terms`) before the user reaches home.
class TermsAcceptanceScreen extends ConsumerStatefulWidget {
  const TermsAcceptanceScreen({super.key});

  @override
  ConsumerState<TermsAcceptanceScreen> createState() =>
      _TermsAcceptanceScreenState();
}

class _TermsAcceptanceScreenState extends ConsumerState<TermsAcceptanceScreen> {
  final _scroll = ScrollController();
  late final Future<List<_Block>> _blocks =
      rootBundle.loadString(TermsConfig.asset).then(_parse);

  /// 0–1 of the way down the text.
  double _progress = 0;
  bool _reachedEnd = false;
  bool _agreed = false;
  bool _busy = false;
  String? _error;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    unawaited(_skipIfAlreadyAccepted());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Someone who accepted on another device / before a reinstall isn't asked
  /// again — the server remembers.
  Future<void> _skipIfAlreadyAccepted() async {
    try {
      final accepted =
          await ref.read(profileApiProvider).acceptedTermsVersion();
      if (accepted == TermsConfig.version && mounted) await _done();
    } catch (_) {
      // offline / not synced yet — they can simply accept here
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final p = _scroll.position;
    final progress = p.maxScrollExtent <= 0
        ? 1.0
        : (p.pixels / p.maxScrollExtent).clamp(0.0, 1.0);
    final end = p.pixels >= p.maxScrollExtent - 24;
    if (progress != _progress || (end && !_reachedEnd)) {
      setState(() {
        _progress = progress;
        if (end && !_reachedEnd) {
          _reachedEnd = true;
          unawaited(HapticFeedback.selectionClick());
        }
      });
    }
  }

  Future<void> _accept() async {
    if (!_agreed || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(profileApiProvider).acceptTerms(TermsConfig.version);
      await _done();
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = friendlyError(e);
        });
      }
    }
  }

  Future<void> _done() async {
    final uid = _uid;
    if (uid != null) {
      await ref
          .read(localStoreProvider)
          .setTermsVersionFor(uid, TermsConfig.version);
    }
    if (!mounted) return;
    unawaited(
      Navigator.pushNamedAndRemoveUntil(
        context,
        entryPointScreenRoute,
        (_) => false,
      ),
    );
  }

  Future<void> _decline() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Sign out?',
      message: 'You need to accept the Terms & Conditions and Privacy Policy '
          'to use IrriKart.',
      confirmLabel: 'Sign out',
      destructive: true,
      icon: Icons.logout_rounded,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(pushServiceProvider).stop();
      await ref.read(authServiceProvider).signOut();
    } catch (_) {}
    if (!mounted) return;
    unawaited(
      Navigator.pushNamedAndRemoveUntil(
        context,
        logInScreenRoute,
        (_) => false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: c.background,
        body: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.gutter,
                  AppSpacing.md,
                  AppSpacing.gutter,
                  AppSpacing.smd,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: c.primarySoft,
                        borderRadius: AppRadius.mdAll,
                      ),
                      child: Icon(
                        Icons.gavel_rounded,
                        color: c.onPrimarySoft,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.smd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Terms & Privacy', style: context.text.h2),
                          Text(
                            'Please read to the end and accept to continue',
                            style: context.text.captionMuted,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            LinearProgressIndicator(
              value: _progress,
              minHeight: 3,
              color: c.primary,
              backgroundColor: c.divider,
            ),
            Expanded(
              child: FutureBuilder<List<_Block>>(
                future: _blocks,
                builder: (context, snap) {
                  final blocks = snap.data;
                  if (blocks == null) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  // short text on a tall screen: nothing to scroll
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _onScroll();
                  });
                  return Scrollbar(
                    controller: _scroll,
                    // Not ListView.builder: lazy layout keeps re-estimating
                    // maxScrollExtent, which made the progress bar jump.
                    child: SingleChildScrollView(
                      key: const PageStorageKey('terms'),
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.gutter,
                        AppSpacing.md,
                        AppSpacing.gutter,
                        AppSpacing.xl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [for (final b in blocks) b.build(context)],
                      ),
                    ),
                  );
                },
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(top: BorderSide(color: c.divider)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 16,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.gutter,
                  AppSpacing.smd,
                  AppSpacing.gutter,
                  bottom + AppSpacing.smd,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AnimatedOpacity(
                      opacity: _reachedEnd ? 1 : 0.5,
                      duration: AppDurations.normal,
                      child: InkWell(
                        borderRadius: AppRadius.smAll,
                        onTap: _reachedEnd && !_busy
                            ? () => setState(() => _agreed = !_agreed)
                            : null,
                        child: Row(
                          children: [
                            Checkbox(
                              value: _agreed,
                              onChanged: _reachedEnd && !_busy
                                  ? (v) => setState(() => _agreed = v ?? false)
                                  : null,
                            ),
                            Expanded(
                              child: Text(
                                'I have read and agree to the Terms & '
                                'Conditions and Privacy Policy.',
                                style: context.text.body,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (!_reachedEnd)
                      Padding(
                        padding: const EdgeInsets.only(
                          left: AppSpacing.sm,
                          bottom: AppSpacing.xs,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.keyboard_double_arrow_down_rounded,
                              size: 16,
                              color: c.textMuted,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                'Scroll to the end to enable the checkbox',
                                style: context.text.captionMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_error != null) ...[
                      InlineBanner(message: _error!, tone: Tone.error),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    const SizedBox(height: AppSpacing.xs),
                    AppButton(
                      label: 'Accept & continue',
                      trailingIcon: Icons.arrow_forward_rounded,
                      loading: _busy,
                      onPressed: _agreed ? _accept : null,
                    ),
                    TextButton(
                      onPressed: _busy ? null : _decline,
                      child: Text(
                        'Decline and sign out',
                        style: context.text.label.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// The text: a tiny markdown subset (#, ##, ### headings, "- " bullets and
// paragraphs separated by blank lines) — all assets/legal/terms.md uses.
// ---------------------------------------------------------------------------

enum _Kind { title, heading, subheading, bullet, paragraph }

class _Block {
  const _Block(this.kind, this.text);

  final _Kind kind;
  final String text;

  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return switch (kind) {
      _Kind.title => Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.lg,
            bottom: AppSpacing.smd,
          ),
          child: Text(text, style: t.h1),
        ),
      _Kind.heading => Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.mdPlus,
            bottom: AppSpacing.sm,
          ),
          child: Text(text, style: t.h3),
        ),
      _Kind.subheading => Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.md,
            bottom: AppSpacing.xs,
          ),
          child: Text(text, style: t.title),
        ),
      _Kind.bullet => Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.xs,
            bottom: AppSpacing.sm,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 8, right: AppSpacing.sm),
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: c.textMuted,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Expanded(child: Text(text, style: t.bodySecondary)),
            ],
          ),
        ),
      _Kind.paragraph => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.smd),
          child: Text(text, style: t.bodySecondary),
        ),
    };
  }
}

List<_Block> _parse(String source) {
  final blocks = <_Block>[];
  final para = <String>[];
  void flush() {
    if (para.isEmpty) return;
    blocks.add(_Block(_Kind.paragraph, para.join(' ')));
    para.clear();
  }

  for (final raw in source.split('\n')) {
    final line = raw.trimRight();
    if (line.trim().isEmpty) {
      flush();
    } else if (line.startsWith('### ')) {
      flush();
      blocks.add(_Block(_Kind.subheading, line.substring(4).trim()));
    } else if (line.startsWith('## ')) {
      flush();
      blocks.add(_Block(_Kind.heading, line.substring(3).trim()));
    } else if (line.startsWith('# ')) {
      flush();
      blocks.add(_Block(_Kind.title, line.substring(2).trim()));
    } else if (line.trimLeft().startsWith('- ')) {
      flush();
      blocks.add(_Block(_Kind.bullet, line.trimLeft().substring(2).trim()));
    } else {
      para.add(line.trim());
    }
  }
  flush();
  return blocks;
}
