import 'dart:async';

import 'package:diatar_common/diatar_common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../utils/system_platform.dart';

typedef CameraSignalOut = Future<void> Function(CameraSignal signal);

class WebrtcCameraService {
  WebrtcCameraService({required this.sendSignal});

  final CameraSignalOut sendSignal;

  MediaStream? _localStream;
  RTCPeerConnection? _peer;
  RTCRtpSender? _videoSender;
  final List<RTCIceCandidate> _pendingCandidates = <RTCIceCandidate>[];

  bool _active = false;
  bool _remoteDescriptionSet = false;

  bool _disposed = false;
  String? selectedDeviceId;

  bool get active => _active;
  bool get available => _available();

  bool _available() {
    if (kIsWeb || SystemPlatform.isTvOs) {
      return false;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return true;
      default:
        return false;
    }
  }

  Future<List<MediaDeviceInfo>> listDevices() async {
    if (!available) {
      return const <MediaDeviceInfo>[];
    }
    final List<MediaDeviceInfo> all = await navigator.mediaDevices
        .enumerateDevices();
    final Map<String, MediaDeviceInfo> cameras = <String, MediaDeviceInfo>{
      for (final MediaDeviceInfo device in all)
        if (device.kind == 'videoinput' && device.deviceId.isNotEmpty)
          device.deviceId: device,
    };
    final String? activeDeviceId = _activeAndroidDeviceId;
    if (activeDeviceId != null) {
      cameras.putIfAbsent(
        activeDeviceId,
        () => MediaDeviceInfo(
          deviceId: activeDeviceId,
          kind: 'videoinput',
          label: '',
        ),
      );
    }
    return cameras.values.toList();
  }

  String? get _activeAndroidDeviceId {
    if (defaultTargetPlatform != TargetPlatform.android || !_active) {
      return null;
    }
    final Object? id = _localStream
        ?.getVideoTracks()
        .single
        .getSettings()['deviceId'];
    if (id is! String || id.isEmpty) {
      return null;
    }
    // Camera1 reports "Camera 0, Facing ..." on the track, but "0" in
    // enumeration.
    return RegExp(r'^Camera (\d+),').firstMatch(id)?.group(1) ?? id;
  }

  Future<MediaStream> _capture(String? deviceId) async {
    final bool useSourceId =
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.windows;
    final MediaStream stream = await navigator.mediaDevices.getUserMedia(
      <String, Object>{
        'audio': false,
        'video': <String, Object>{
          'width': 1280,
          'height': 720,
          'frameRate': 30,
          if (deviceId != null && deviceId.isNotEmpty)
            // The desktop plugin reads optional.sourceId, not video.deviceId.
            if (useSourceId)
              'optional': <Map<String, String>>[
                <String, String>{'sourceId': deviceId},
              ]
            else
              'deviceId': deviceId,
        },
      },
    );
    final List<MediaStreamTrack> tracks = stream.getVideoTracks();
    if (tracks.length != 1 ||
        (useSourceId &&
            deviceId != null &&
            deviceId.isNotEmpty &&
            tracks.first.getSettings()['deviceId'] != deviceId)) {
      await stream.dispose();
      throw StateError('The requested camera did not provide a video track.');
    }
    return stream;
  }

  Future<void> switchDevice(String? deviceId) async {
    final RTCRtpSender? sender = _videoSender;
    final MediaStream? previous = _localStream;
    if (_active &&
        sender != null &&
        previous != null &&
        (deviceId == null || deviceId != _activeAndroidDeviceId)) {
      final MediaStream stream = await _capture(deviceId);
      try {
        await sender.replaceTrack(stream.getVideoTracks().single);
        if (!_active || _videoSender != sender) {
          throw StateError('The camera stream stopped during the switch.');
        }
      } catch (_) {
        await stream.dispose();
        rethrow;
      }
      _localStream = stream;
      await previous.dispose();
    }
    selectedDeviceId = deviceId;
  }

  Future<void> start({String? deviceId}) async {
    if (!available || _disposed) {
      return;
    }
    await stop(sendStop: false);
    debugPrint('CAM offerer start device=$deviceId');
    try {
      final MediaStream stream = await _capture(deviceId);
      _localStream = stream;

      final Map<String, Object> config = <String, Object>{
        'iceServers': <Map<String, Object>>[
          <String, Object>{'urls': 'stun:stun.l.google.com:19302'},
        ],
      };
      final RTCPeerConnection peer = await createPeerConnection(config);
      _peer = peer;
      _videoSender = await peer.addTrack(
        stream.getVideoTracks().single,
        stream,
      );
      peer.onIceCandidate = (RTCIceCandidate candidate) {
        debugPrint('CAM offerer ice out ${candidate.candidate}');
        unawaited(
          sendSignal(
            CameraSignal(
              kind: CameraSignalKind.ice,
              candidate: candidate.candidate,
              sdpMid: candidate.sdpMid,
              sdpMLineIndex: candidate.sdpMLineIndex,
            ),
          ),
        );
      };
      peer.onConnectionState = (RTCPeerConnectionState state) {
        debugPrint('CAM offerer conn $state');
      };
      peer.onIceConnectionState = (RTCIceConnectionState state) {
        debugPrint('CAM offerer iceConn $state');
      };
      debugPrint('CAM offerer active');
      selectedDeviceId = deviceId;
      _active = true;
    } catch (_) {
      await stop(sendStop: false);
      rethrow;
    }
  }

  Future<void> handleSignal(CameraSignal signal) async {
    if (!available || _disposed) {
      return;
    }
    debugPrint('CAM offerer in ${signal.kind.name}');
    switch (signal.kind) {
      case CameraSignalKind.request:
        if (_active && _peer != null) {
          debugPrint('CAM offerer reuse');
          await sendOffer();
        } else {
          await start(deviceId: selectedDeviceId);
          await sendOffer();
        }
        break;
      case CameraSignalKind.answer:
        final RTCPeerConnection? peer = _peer;
        if (signal.sdp == null || peer == null) {
          // An answer with no peer to apply it to: the camera was stopped
          // between the offer going out and the reply coming back, which is an
          // ordinary race on a machine the operator is closing. Guarded the
          // same way the ice case below is, rather than assumed to have a peer.
          debugPrint('CAM offerer answer dropped: no peer');
          break;
        }
        debugPrint('CAM offerer answer.len=${signal.sdp!.length}');
        await peer.setRemoteDescription(
          RTCSessionDescription(signal.sdp!, 'answer'),
        );
        _remoteDescriptionSet = true;
        for (final RTCIceCandidate candidate in _pendingCandidates) {
          await peer.addCandidate(candidate);
        }
        _pendingCandidates.clear();
        break;
      case CameraSignalKind.ice:
        if (signal.candidate == null) {
          break;
        }
        final RTCIceCandidate candidate = RTCIceCandidate(
          signal.candidate!,
          signal.sdpMid,
          signal.sdpMLineIndex ?? 0,
        );
        debugPrint('CAM offerer ice in buffered=${!_remoteDescriptionSet}');
        if (_remoteDescriptionSet && _peer != null) {
          await _peer!.addCandidate(candidate);
        } else {
          _pendingCandidates.add(candidate);
        }
        break;
      case CameraSignalKind.offer:
        break;
      case CameraSignalKind.stop:
        debugPrint('CAM offerer stop received');
        await stop(sendStop: false);
        break;
    }
  }

  Future<void> sendOffer() async {
    if (!_active || _peer == null) {
      return;
    }
    _remoteDescriptionSet = false;
    _pendingCandidates.clear();
    final RTCSessionDescription offer = await _peer!.createOffer();
    debugPrint('CAM offerer sdp.len=${offer.sdp?.length}');
    await _peer!.setLocalDescription(offer);
    unawaited(
      sendSignal(CameraSignal(kind: CameraSignalKind.offer, sdp: offer.sdp)),
    );
  }

  Future<void> stop({bool sendStop = true}) async {
    _active = false;
    _videoSender = null;
    _remoteDescriptionSet = false;
    _pendingCandidates.clear();
    if (_peer != null) {
      await _peer!.close();
      _peer = null;
    }
    if (_localStream != null) {
      await _localStream!.dispose();
    }
    _localStream = null;
    if (sendStop) {
      unawaited(sendSignal(const CameraSignal(kind: CameraSignalKind.stop)));
    }
  }

  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    await stop(sendStop: false);
  }
}
