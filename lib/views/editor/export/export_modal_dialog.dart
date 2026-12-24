import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/store_specs.dart';
import '../../../viewmodels/export_viewmodel.dart';
import '../../../widgets/clay/clay.dart';
import 'export_option_card.dart';
import 'export_progress_well.dart';

/// One download option of the dialog. [target] null means both stores.
class _ExportChoice {
  final ExportPack pack;
  final StoreTarget? target;
  final String asset;
  final IconData fallbackIcon;
  final Color knobColor;
  final String title;
  final String description;
  final String success;
  final String failure;

  const _ExportChoice({
    required this.pack,
    required this.target,
    required this.asset,
    required this.fallbackIcon,
    required this.knobColor,
    required this.title,
    required this.description,
    required this.success,
    required this.failure,
  });
}

/// "Download": both stores in one zip, or one store at a time.
class ExportModalDialog extends StatefulWidget {
  const ExportModalDialog({super.key});

  static Future<void> show(BuildContext context) {
    final export = context.read<ExportViewModel>();
    export.clearResult();
    return showClayDialog<void>(
      context: context,
      builder: (_) => ChangeNotifierProvider<ExportViewModel>.value(
        value: export,
        child: const ExportModalDialog(),
      ),
    );
  }

  @override
  State<ExportModalDialog> createState() => _ExportModalDialogState();
}

class _ExportModalDialogState extends State<ExportModalDialog> {
  static final List<_ExportChoice> _choices = [
    const _ExportChoice(
      pack: ExportPack.both,
      target: null,
      asset: 'assets/clay/export_both.png',
      fallbackIcon: Icons.inventory_2_rounded,
      knobColor: AppColors.butter,
      title: 'Both stores',
      description: 'One zip with an App Store folder and a Google Play folder.',
      success: 'Your zip is downloading.',
      failure: 'The zip could not be made.',
    ),
    _ExportChoice(
      pack: ExportPack.appStore,
      target: StoreTarget.appStore,
      asset: 'assets/clay/export_apple.png',
      fallbackIcon: Icons.apple,
      knobColor: AppColors.mint,
      title: 'App Store',
      description: '${StoreTarget.appStore.dimensionsLabel} PNGs for the 6.9" slot.',
      success: 'Your App Store zip is downloading.',
      failure: 'The App Store zip could not be made.',
    ),
    const _ExportChoice(
      pack: ExportPack.googlePlay,
      target: StoreTarget.googlePlay,
      asset: 'assets/clay/export_play.png',
      fallbackIcon: Icons.android,
      knobColor: AppColors.clay,
      title: 'Google Play',
      description: 'Same size, Galaxy frame.',
      success: 'Your Google Play zip is downloading.',
      failure: 'The Google Play zip could not be made.',
    ),
  ];

  /// How long the "Done" check stays on the button before the dialog pops.
  static const Duration _doneHold = Duration(milliseconds: 650);

  Future<void> _run(_ExportChoice choice) async {
    final export = context.read<ExportViewModel>();
    final target = choice.target;
    final ok = target == null
        ? await export.exportBothPlatformsPack()
        : await export.exportPlatformPack(target);
    if (!mounted) return;
    if (!ok) {
      ClayToast.show(context, choice.failure, error: true);
      export.clearResult();
      return;
    }
    // Label crossfades to a check, then the dialog closes and the toast rises.
    await Future<void>.delayed(_doneHold);
    if (!mounted) return;
    // The toast lives in the root overlay, so it stays while the dialog fades.
    ClayToast.show(context, choice.success);
    export.clearResult();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isExporting = context.select<ExportViewModel, bool>((vm) => vm.isExporting);

    return ClayDialog(
      width: 640,
      title: 'Download',
      subtitle: 'Pick a store, or get both in one zip.',
      headerIcon: const Icon(Icons.download_rounded, color: AppColors.primary, size: 24),
      showClose: !isExporting,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _ExportProgressSection(),
          for (final (i, choice) in _choices.indexed) ...[
            if (i > 0) const SizedBox(height: 14),
            ClayStagger(
              index: i,
              child: ExportOptionCard(
                emphasised: i == 0,
                asset: choice.asset,
                fallbackIcon: choice.fallbackIcon,
                knobColor: choice.knobColor,
                title: choice.title,
                description: choice.description,
                button: _ExportActionButton(
                  choice: choice,
                  primary: i == 0,
                  onRun: () => _run(choice),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExportProgressSection extends StatelessWidget {
  const _ExportProgressSection();

  @override
  Widget build(BuildContext context) {
    final state = context.select<ExportViewModel, ({bool visible, String statusText, double progress})>(
      (vm) => (
        visible: vm.isExporting,
        statusText: vm.statusText.isNotEmpty ? vm.statusText : 'Working on your screenshots',
        progress: vm.progress,
      ),
    );
    if (!state.visible) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: ExportProgressWell(
        key: const ValueKey('export_progress_card'),
        statusText: state.statusText,
        progress: state.progress,
      ),
    );
  }
}

class _ExportActionButton extends StatelessWidget {
  final _ExportChoice choice;
  final bool primary;
  final VoidCallback onRun;

  const _ExportActionButton({
    required this.choice,
    required this.primary,
    required this.onRun,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.select<ExportViewModel, ({bool busy, bool done, bool disabled, String busyLabel})>(
      (vm) {
        final isMatch = vm.activePack == choice.pack;
        final busy = vm.isExporting && isMatch;
        final done = vm.status == ExportStatus.succeeded && isMatch;
        final disabled = vm.isExporting || vm.status == ExportStatus.succeeded;
        return (
          busy: busy,
          done: done,
          disabled: disabled,
          busyLabel: busy ? vm.busyLabel : 'Working',
        );
      },
    );

    final VoidCallback? onPressed = state.disabled ? null : onRun;
    final Widget button = state.done
        ? ClayButton.primary(key: const ValueKey('done'), label: 'Done', icon: Icons.check_rounded, onPressed: null)
        : primary
        ? ClayButton.primary(
            key: const ValueKey('download'),
            label: 'Download',
            busy: state.busy,
            busyLabel: state.busyLabel,
            onPressed: onPressed,
          )
        : ClayButton.neutral(
            key: const ValueKey('download'),
            label: 'Download',
            busy: state.busy,
            busyLabel: state.busyLabel,
            onPressed: onPressed,
          );

    return AnimatedSwitcher(
      duration: ClayDurations.crossfade,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: button,
    );
  }
}
