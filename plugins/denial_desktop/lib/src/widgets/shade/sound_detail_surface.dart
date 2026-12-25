import 'package:denial_flutter_sdk/localization.dart';
import 'package:denial_flutter_sdk/popups.dart';
import 'package:denial_flutter_sdk/shell_theme.dart';
import 'package:denial_flutter_sdk/state.dart';
import 'package:denial_flutter_sdk/system_services.dart';
import 'package:denial_flutter_sdk/tokens.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../../desktop/settings_application.dart';
import '../../state/mobile_quick_tile_layout.dart';
import '../../state/quick_settings.dart';
import '../connectivity/mobile_connection_dialog.dart';
import 'display_detail_surface.dart' show LabeledRangeBar;
import 'liquid_range_bar.dart';
import 'quick_settings_tiles.dart';
import 'shade_reference_geometry.dart';

/// Opens the sound dialog over the shade and asks for the outputs anew.
void showSoundDetails(WidgetRef ref) {
  ref.read(audioDevicesProvider.notifier).refresh();
  ref
      .read(shellPopupControllerProvider.notifier)
      .show(
        keyName: 'sound-details',
        debugLabel: 'Sound details',
        builder: (_, handle) => SoundDetailSurface(onClose: handle.close),
      );
}

/// What kind of output one is, as far as its name tells. PipeWire names a
/// device's own outputs after the way out, and Bluetooth's after BlueZ.
enum _OutputKind {
  speaker(Icons.speaker_rounded),
  headphones(Icons.headphones_rounded),
  bluetooth(Icons.bluetooth_audio_rounded),
  display(Icons.tv_rounded),
  other(Icons.speaker_rounded);

  const _OutputKind(this.icon);

  final IconData icon;

  static _OutputKind of(AudioOutputDevice device) {
    final name = device.name.toLowerCase();
    return switch (name) {
      _ when name.startsWith('bluez') => bluetooth,
      _ when name.contains('headphone') || name.contains('headset') =>
        headphones,
      _ when name.contains('hdmi') || name.contains('displayport') => display,
      _ when name.contains('speaker') => speaker,
      _ => other,
    };
  }
}

/// The icon of the output in use, or null while none is known: then there
/// is nothing to choose from.
IconData? soundOutputIcon(AudioDevicesState outputs) =>
    switch (outputs.activeDevice) {
      final device? => _OutputKind.of(device).icon,
      null => null,
    };

/// The sound dialog, opened by a long press on the shade's volume bar or by
/// the mark on the media tile: the volume, and beside it where sound plays.
class SoundDetailSurface extends ConsumerWidget {
  const SoundDetailSurface({required this.onClose, super.key});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ShadeDialogFrame(
    height: 518,
    builder: (context, constraints) {
      final view = MediaQuery.sizeOf(context);
      final grid = QuickSettingsGridMetrics.forWidth(
        constraints.maxWidth,
        view.width > view.height ? ShadeReferenceGeometry.landscapeGrowth : 1,
      );
      final l10n = context.l10n;
      return QuickTileDialogGrid(
        geometry: grid,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(8, 2, 8, 0),
              child: SizedBox(
                height: 40,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ShadeDialogTitle(l10n.quickSettingsSound),
                ),
              ),
            ),
            SizedBox(height: grid.gutter),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: grid.column, child: const _VolumeBar()),
                  SizedBox(width: grid.gutter),
                  Expanded(child: _Outputs(grid: grid)),
                ],
              ),
            ),
            ShadeDialogMoreSettings(
              onPressed: () {
                onClose();
                openDenialSettingsPage(ref, 'sound');
              },
            ),
          ],
        ),
      );
    },
  );
}

class _VolumeBar extends ConsumerWidget {
  const _VolumeBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final volume = ref.watch(
      quickSettingsProvider.select((state) => state.volume),
    );
    final controller = ref.read(quickSettingsProvider.notifier);
    return LabeledRangeBar(
      label: context.l10n.commonVolume,
      bar: LiquidRangeBar(
        title: context.l10n.commonVolume,
        iconScale: ShadeReferenceGeometry.tileIconScaleOf(context),
        icon: Icons.volume_up_rounded,
        value: volume,
        trackColor: context.shellColors.volumeTrack,
        onChangeStart: controller.beginVolumeInteraction,
        onChanged: controller.setDashboardVolume,
        onChangeEnd: controller.commitDashboardVolume,
      ),
    );
  }
}

/// The outputs sound can go to now. One that is not connected is left out:
/// it could not be chosen.
class _Outputs extends ConsumerWidget {
  const _Outputs({required this.grid});

  final QuickTileGridGeometry grid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final outputs = ref.watch(audioDevicesProvider);
    final l10n = context.l10n;
    final devices = [
      for (final device in outputs.devices)
        if (device.available || device.active) device,
    ];
    final onlyOwn =
        devices.isNotEmpty &&
        devices.every(
          (device) => _OutputKind.of(device) != _OutputKind.bluetooth,
        );
    final hint = devices.isEmpty
        ? outputs.loading
              ? l10n.desktopLoadingAudioOutputDevices
              : outputs.error != null
              ? l10n.desktopAudioOutputDevicesUnavailable
              : l10n.desktopNoAudioOutputDevices
        : onlyOwn
        ? l10n.quickSettingsSoundConnectHint
        : null;
    final hintStyle = ShellText.base.copyWith(
      color: context.shellColors.textSecondary,
      fontSize: 15,
      height: 1.3,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 8, bottom: 6),
          child: Semantics(
            header: true,
            child: Text(
              l10n.quickSettingsSoundPlaysOn,
              style: hintStyle.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              for (final device in devices)
                Padding(
                  padding: EdgeInsets.only(bottom: grid.gutter),
                  child: SizedBox(
                    height: grid.capsule,
                    child: _OutputTile(
                      device: device,
                      changing: outputs.changing,
                    ),
                  ),
                ),
              if (hint != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(hint, style: hintStyle),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OutputTile extends ConsumerWidget {
  const _OutputTile({required this.device, required this.changing});

  final AudioOutputDevice device;
  final bool changing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final kind = _OutputKind.of(device);
    return QuickTile(
      wide: true,
      icon: kind.icon,
      // What comes from the audio profile is English; a Bluetooth device
      // has the name its owner gave it.
      title: switch (kind) {
        _OutputKind.speaker => l10n.quickSettingsSoundSpeaker,
        _OutputKind.headphones => l10n.quickSettingsSoundHeadphones,
        _ => device.description,
      },
      subtitle: device.active ? l10n.quickSettingsSoundPlaysHere : null,
      active: device.active,
      enabled: !device.active && !changing,
      onTap: () => ref.read(audioDevicesProvider.notifier).select(device.name),
    );
  }
}
