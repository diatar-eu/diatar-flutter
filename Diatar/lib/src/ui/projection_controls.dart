import 'package:diatar_common/diatar_common.dart';
import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../controllers/diatar_main_controller.dart';

extension ProjectionControlLabels on ProjectionControlAction {
  String label(AppLocalizations l10n) => switch (this) {
    ProjectionControlAction.songOrder => l10n.songOrderSlide,
    ProjectionControlAction.musicPlayback => l10n.useSound,
    ProjectionControlAction.advanceAfterMusic => l10n.advanceAfterMusic,
    ProjectionControlAction.kotta => l10n.showKotta,
    ProjectionControlAction.chords => l10n.showChords,
    ProjectionControlAction.backgroundImage => l10n.showBackgroundImage,
    ProjectionControlAction.hideControlWindow => l10n.hideControlWindow,
    ProjectionControlAction.controlPhoto => l10n.controlPhotoView,
    ProjectionControlAction.projectionLock => l10n.projectionLock,
    ProjectionControlAction.externalMicrophone =>
      l10n.externalMicrophoneControl,
  };

  IconData icon({bool active = false}) => switch (this) {
    ProjectionControlAction.songOrder => Icons.list_alt,
    ProjectionControlAction.musicPlayback =>
      active ? Icons.music_note : Icons.music_off,
    ProjectionControlAction.advanceAfterMusic => Icons.playlist_play,
    ProjectionControlAction.kotta => Icons.library_music,
    ProjectionControlAction.chords => Icons.piano,
    ProjectionControlAction.backgroundImage => Icons.wallpaper,
    ProjectionControlAction.hideControlWindow => Icons.minimize,
    ProjectionControlAction.controlPhoto =>
      active ? Icons.photo : Icons.slideshow,
    ProjectionControlAction.projectionLock =>
      active ? Icons.lock : Icons.lock_open,
    ProjectionControlAction.externalMicrophone =>
      active ? Icons.mic : Icons.mic_off,
  };
}

class ProjectionControls {
  const ProjectionControls(this.controller);

  final DiatarMainController controller;

  List<ProjectionControlAction>
  get availableActions => ProjectionControlAction.values.where((action) {
    return switch (action) {
      ProjectionControlAction.songOrder => controller.customOrder.isNotEmpty,
      ProjectionControlAction.advanceAfterMusic => controller.settings.useSound,
      ProjectionControlAction.backgroundImage =>
        controller.settings.blankPicPath.trim().isNotEmpty,
      ProjectionControlAction.hideControlWindow =>
        controller.desktopProjectorEnabled,
      ProjectionControlAction.controlPhoto => controller.hasAnyLoadedVersePhoto,
      ProjectionControlAction.externalMicrophone =>
        controller.supportsExternalMicrophone,
      _ => true,
    };
  }).toList();

  List<ProjectionControlAction> get buttonActions => availableActions
      .where(controller.settings.projectionControlButtons.contains)
      .toList();

  bool? isActive(ProjectionControlAction action) => switch (action) {
    ProjectionControlAction.songOrder ||
    ProjectionControlAction.hideControlWindow => null,
    ProjectionControlAction.musicPlayback => controller.settings.useSound,
    ProjectionControlAction.advanceAfterMusic =>
      controller.settings.advanceAfterMusic,
    ProjectionControlAction.kotta => controller.settings.projUseKotta,
    ProjectionControlAction.chords => controller.settings.projUseAkkord,
    ProjectionControlAction.backgroundImage =>
      controller.settings.projShowBackgroundImage,
    ProjectionControlAction.controlPhoto => controller.showPhotoInControl,
    ProjectionControlAction.projectionLock =>
      controller.settings.projectionLocked,
    ProjectionControlAction.externalMicrophone =>
      controller.externalMicrophoneEnabled,
  };

  bool canActivate(ProjectionControlAction action) =>
      action != ProjectionControlAction.externalMicrophone ||
      (controller.supportsExternalMicrophone &&
          controller.externalMicrophoneCommandsConfigured &&
          !controller.externalMicrophoneSending);

  IconData icon(ProjectionControlAction action) {
    final active = isActive(action);
    if (action == ProjectionControlAction.externalMicrophone &&
        active == null) {
      return Icons.mic_none;
    }
    return action.icon(active: active == true);
  }

  String tooltip(ProjectionControlAction action, AppLocalizations l10n) {
    if (action == ProjectionControlAction.externalMicrophone) {
      if (!controller.externalMicrophoneCommandsConfigured) {
        return l10n.externalMicrophoneCommandsRequired;
      }
      if (controller.externalMicrophoneSending) {
        return l10n.externalMicrophoneSending;
      }
      if (controller.externalMicrophoneCommandFailed) {
        return l10n.externalMicrophoneCommandFailed;
      }
      return switch (controller.externalMicrophoneEnabled) {
        true => l10n.externalMicrophoneOn,
        false => l10n.externalMicrophoneOff,
        null => l10n.externalMicrophoneUnknown,
      };
    }
    return action == ProjectionControlAction.projectionLock &&
            controller.settings.projectionLocked
        ? l10n.projectionUnlock
        : action.label(l10n);
  }

  Future<void> activate(
    ProjectionControlAction action,
    AppLocalizations l10n,
  ) async {
    switch (action) {
      case ProjectionControlAction.songOrder:
        await controller.showSongOrder(l10n.songOrder);
      case ProjectionControlAction.musicPlayback:
        await controller.toggleMusicPlayback();
      case ProjectionControlAction.advanceAfterMusic:
        await controller.toggleAdvanceAfterMusic();
      case ProjectionControlAction.kotta:
        await controller.toggleSheetMusicVisible();
      case ProjectionControlAction.chords:
        await controller.toggleChordsVisible();
      case ProjectionControlAction.backgroundImage:
        await controller.toggleBackgroundImageVisible();
      case ProjectionControlAction.hideControlWindow:
        await controller.hideControlWindow();
      case ProjectionControlAction.controlPhoto:
        controller.toggleControlPhotoView();
      case ProjectionControlAction.projectionLock:
        await controller.toggleProjectionLock();
      case ProjectionControlAction.externalMicrophone:
        if (canActivate(action)) await controller.toggleExternalMicrophone();
    }
  }
}
