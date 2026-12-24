import 'package:flutter_test/flutter_test.dart';
import 'package:mocuply/core/motion/clay_motion.dart';
import 'package:mocuply/viewmodels/motion_preferences_viewmodel.dart';

void main() {
  group('MotionPreferencesViewModel', () {
    test('defaults to OS reduced-motion setting when no preference is stored', () async {
      final store = <String, String>{};
      final vm = MotionPreferencesViewModel(
        readString: (key) async => store[key],
        writeString: (key, value) async => store[key] = value,
      );

      await vm.load();

      expect(vm.hasOverride, isFalse);
      expect(vm.instantFor(platformDisableAnimations: false), isFalse);
      expect(vm.instantFor(platformDisableAnimations: true), isTrue);
      expect(vm.motionFor(platformDisableAnimations: false).enabled, isTrue);
      expect(vm.motionFor(platformDisableAnimations: true).instant, isTrue);
    });

    test('loads persisted mokuply_instant_motion preference and overrides OS default', () async {
      final store = <String, String>{MotionPreferencesViewModel.storageKey: 'true'};
      final vm = MotionPreferencesViewModel(
        readString: (key) async => store[key],
        writeString: (key, value) async => store[key] = value,
      );

      await vm.load();

      expect(vm.hasOverride, isTrue);
      expect(vm.instantFor(platformDisableAnimations: false), isTrue);
      expect(vm.motionFor(platformDisableAnimations: false).instant, isTrue);
      expect(vm.motionFor(platformDisableAnimations: false).dialog, Duration.zero);
    });

    test('persists explicit false override even when OS reduced-motion is true', () async {
      final store = <String, String>{};
      final vm = MotionPreferencesViewModel(
        readString: (key) async => store[key],
        writeString: (key, value) async => store[key] = value,
      );

      await vm.setInstantMotion(false);

      expect(store[MotionPreferencesViewModel.storageKey], 'false');
      expect(vm.hasOverride, isTrue);
      expect(vm.instantFor(platformDisableAnimations: true), isFalse);
      expect(vm.motionFor(platformDisableAnimations: true).enabled, isTrue);
    });

    test('toggle flips effective value and persists it', () async {
      final store = <String, String>{};
      var notifications = 0;
      final vm = MotionPreferencesViewModel(
        readString: (key) async => store[key],
        writeString: (key, value) async => store[key] = value,
      )..addListener(() => notifications++);

      await vm.toggle(platformDisableAnimations: false);
      expect(store[MotionPreferencesViewModel.storageKey], 'true');
      expect(vm.instantFor(platformDisableAnimations: false), isTrue);
      expect(notifications, 1);

      await vm.toggle(platformDisableAnimations: false);
      expect(store[MotionPreferencesViewModel.storageKey], 'false');
      expect(vm.instantFor(platformDisableAnimations: false), isFalse);
      expect(notifications, 2);
    });

    test('crisp ClayMotion uses 100-160 ms durations and Duration.zero when instant', () {
      const crisp = ClayMotion(enabled: true);
      expect(crisp.instant, isFalse);
      expect(crisp.press.inMilliseconds, inInclusiveRange(90, 160));
      expect(crisp.hover.inMilliseconds, inInclusiveRange(100, 160));
      expect(crisp.control.inMilliseconds, inInclusiveRange(100, 160));
      expect(crisp.popover.inMilliseconds, inInclusiveRange(100, 160));
      expect(crisp.panel.inMilliseconds, inInclusiveRange(100, 160));
      expect(crisp.dialog.inMilliseconds, inInclusiveRange(100, 160));
      expect(crisp.crossfade.inMilliseconds, inInclusiveRange(100, 160));
      expect(crisp.stagger, Duration.zero);
      expect(crisp.squash, 0.0);
      expect(crisp.skew, isFalse);
      expect(crisp.ripple, isFalse);

      const instant = ClayMotion(enabled: false);
      expect(instant.instant, isTrue);
      expect(instant.press, Duration.zero);
      expect(instant.hover, Duration.zero);
      expect(instant.control, Duration.zero);
      expect(instant.popover, Duration.zero);
      expect(instant.panel, Duration.zero);
      expect(instant.dialog, Duration.zero);
      expect(instant.crossfade, Duration.zero);
      expect(instant.stagger, Duration.zero);
    });
  });
}
