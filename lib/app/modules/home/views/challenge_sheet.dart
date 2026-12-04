import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/basics.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/models/challenge.dart';
import '../../../data/services/analytics_service.dart';
import '../../../routes/app_routes.dart';

/// "Challenge a friend": type a friend's code, or accept one that arrived
/// through a link.
abstract final class ChallengeSheet {
  /// Sheet with a code box (from the Home tile).
  static Future<void> enter() => AppSheet.show<void>(const _EnterCode());

  /// A friend's challenge that arrived through a link.
  static Future<void> incoming(Challenge ch) =>
      AppSheet.show<void>(_Incoming(ch: ch));

  static void play(Challenge ch) {
    AnalyticsService.maybe?.event('challenge_open', {
      'mode': ch.args.mode.name,
    });
    Get.toNamed<void>(Routes.game, arguments: ch.args);
  }

  static String fmt(int s) =>
      '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: IconBadge(
            icon: Icons.sports_kabaddi_rounded,
            color: const Color(0xFF7C3AED),
            background: p.skin.isDark
                ? const Color(0xFF7C3AED).withValues(alpha: .22)
                : const Color(0xFFF1E9FF),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: context.text.headlineSmall,
        ),
        const SizedBox(height: 6),
        Text(body, textAlign: TextAlign.center, style: context.text.bodyMedium),
        const SizedBox(height: 18),
      ],
    );
  }
}

class _EnterCode extends StatefulWidget {
  const _EnterCode();

  @override
  State<_EnterCode> createState() => _EnterCodeState();
}

class _EnterCodeState extends State<_EnterCode> {
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _go() {
    final ch = Challenge.parse(_text.text);
    if (ch == null) {
      setState(() => _error = 'challenge_bad_code'.tr);
      return;
    }
    Get.back<void>();
    ChallengeSheet.play(ch);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(
            title: 'challenge_friend'.tr,
            body: 'challenge_enter_body'.tr,
          ),
          TextField(
            controller: _text,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            textInputAction: TextInputAction.go,
            onSubmitted: (_) => _go(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            style: TextStyle(color: p.ink, fontSize: 18, letterSpacing: 1),
            decoration: InputDecoration(
              hintText: 'L112.83',
              errorText: _error,
              labelText: 'challenge_code'.tr,
              filled: true,
              fillColor: p.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 16),
          AppButton(
            label: 'challenge_play'.tr,
            icon: Icons.play_arrow_rounded,
            onTap: _go,
          ),
          const SizedBox(height: 10),
          Text(
            'challenge_how_to_send'.tr,
            textAlign: TextAlign.center,
            style: context.text.bodySmall?.copyWith(color: p.muted),
          ),
        ],
      ),
    );
  }
}

class _Incoming extends StatelessWidget {
  const _Incoming({required this.ch});

  final Challenge ch;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(
          title: 'challenge_incoming_title'.tr,
          body: 'challenge_incoming_body'.trParams({
            'time': ChallengeSheet.fmt(ch.seconds),
          }),
        ),
        AppButton(
          label: 'challenge_play'.tr,
          icon: Icons.play_arrow_rounded,
          onTap: () {
            Get.back<void>();
            ChallengeSheet.play(ch);
          },
        ),
        const SizedBox(height: 8),
        AppButton(
          label: 'not_now'.tr,
          style: AppButtonStyle.ghost,
          onTap: Get.back<void>,
        ),
      ],
    );
  }
}
