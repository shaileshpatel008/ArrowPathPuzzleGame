import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../models/challenge.dart';

/// Challenge links (`arrowpath://challenge/CODE`, opened from the
/// challenge web page). The newest one waits in [pending] until the home
/// screen is ready to show it.
class LinkService extends GetxService {
  static const _channel = MethodChannel('arrowpath/links');

  static LinkService? get maybe =>
      Get.isRegistered<LinkService>() ? Get.find<LinkService>() : null;

  final pending = Rxn<Challenge>();

  /// The home-screen widget was tapped: open today's puzzle.
  final openDaily = false.obs;

  Future<LinkService> init() async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'link') _handle(call.arguments as String?);
    });
    try {
      _handle(await _channel.invokeMethod<String>('initialLink'));
    } on MissingPluginException {
      // Not Android (tests, other platforms).
    } catch (e) {
      debugPrint('[Links] $e');
    }
    return this;
  }

  void _handle(String? link) {
    if (link == null || link.isEmpty) return;
    if (Uri.tryParse(link)?.host == 'daily') {
      openDaily.value = true;
      return;
    }
    final c = Challenge.parse(link);
    debugPrint('[Links] $link -> ${c?.code}');
    if (c != null) pending.value = c;
  }

  Challenge? take() {
    final c = pending.value;
    pending.value = null;
    return c;
  }
}
