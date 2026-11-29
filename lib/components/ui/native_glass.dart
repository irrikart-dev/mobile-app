import 'dart:async' show unawaited;
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

/// True on iOS 26+: glass comes from UIKit (`UIGlassEffect`, the system
/// `UITabBar`) instead of Flutter shaders. Native side: ios/Runner/AppDelegate.swift.
final bool kNativeGlass = !kIsWeb && Platform.isIOS && _iosMajor() >= 26;

int _iosMajor() =>
    int.tryParse(
      RegExp(r'\d+').firstMatch(Platform.operatingSystemVersion)?.group(0) ??
          '',
    ) ??
    0;

/// Apple's Liquid Glass pane behind [child]. [radius] null → capsule.
/// [tint] is the glass's own tint colour (UIGlassEffect.tintColor), not a
/// layer painted over it — leave it null for clear, uncoloured glass.
class NativeGlass extends StatelessWidget {
  const NativeGlass({
    super.key,
    required this.child,
    this.radius,
    this.tint,
    this.clear = false,
  });

  final Widget child;
  final double? radius;
  final Color? tint;
  final bool clear;

  @override
  Widget build(BuildContext context) {
    final params = <String, Object?>{
      'radius': radius,
      'tint': tint?.toARGB32(),
      'clear': clear,
      'dark': Theme.of(context).brightness == Brightness.dark,
    };
    return Stack(
      children: [
        Positioned.fill(
          child: UiKitView(
            // Creation params are fixed per view: a new tint means a new view.
            key: ValueKey(params.toString()),
            viewType: 'irrikart/glass',
            creationParams: params,
            creationParamsCodec: const StandardMessageCodec(),
            hitTestBehavior: PlatformViewHitTestBehavior.transparent,
          ),
        ),
        child,
      ],
    );
  }
}

/// One tab of [NativeTabBar]: SF Symbol names for the system bar.
class NativeTab {
  const NativeTab({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.badge = 0,
  });

  final String label;
  final String icon;
  final String activeIcon;
  final int badge;

  Map<String, Object> toMap() => {
        'label': label,
        'icon': icon,
        'activeIcon': activeIcon,
        'badge': badge,
      };
}

/// The system UITabBar (iOS 26+ Liquid Glass bar with its selection lens).
class NativeTabBar extends StatefulWidget {
  const NativeTabBar({
    super.key,
    required this.tabs,
    required this.currentIndex,
    required this.onTap,
    this.tint,
  });

  final List<NativeTab> tabs;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final Color? tint;

  @override
  State<NativeTabBar> createState() => _NativeTabBarState();
}

class _NativeTabBarState extends State<NativeTabBar> {
  MethodChannel? _channel;

  Map<String, Object?> get _args => {
        'items': [for (final t in widget.tabs) t.toMap()],
        'selected': widget.currentIndex,
        'tint': widget.tint?.toARGB32(),
        'dark': Theme.of(context).brightness == Brightness.dark,
      };

  @override
  void didUpdateWidget(NativeTabBar old) {
    super.didUpdateWidget(old);
    _channel?.invokeMethod<void>('update', _args);
  }

  @override
  Widget build(BuildContext context) {
    // UITabBar's standard content height; it pads the home indicator itself.
    final height = 49 + MediaQuery.paddingOf(context).bottom;
    return SizedBox(
      height: height,
      child: UiKitView(
        viewType: 'irrikart/tabbar',
        creationParams: _args,
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: (id) {
          _channel = MethodChannel('irrikart/tabbar_$id')
            ..setMethodCallHandler((call) async {
              if (call.method == 'tap') {
                unawaited(HapticFeedback.selectionClick());
                widget.onTap(call.arguments as int);
              }
            });
        },
      ),
    );
  }
}
