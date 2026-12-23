import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:diatar_app/src/services/tcp_sender_service.dart';
import 'package:diatar_common/diatar_common.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'queues a camera request for its target, not another projector',
    () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final connected = Completer<void>();
      final received = Completer<List<int>>();
      final packetTypes = <int>[];
      Socket? client;
      final sender = TcpSenderService(
        onStatusChanged: (isConnected) {
          if (isConnected && !connected.isCompleted) {
            connected.complete();
          }
        },
        onError: (_, __) {},
        onCamera: (_, _) {},
      );
      server.listen((socket) {
        client = socket;
        final parser = ProjectionPacketParser();
        socket.listen((chunk) {
          for (final packet in parser.addChunk(chunk)) {
            packetTypes.add(packet.type);
            if (packet.type == RecTypes.scrSize && !received.isCompleted) {
              received.complete(List.of(packetTypes));
            }
          }
        });
      });
      addTearDown(() async {
        await sender.stop();
        client?.destroy();
        await server.close();
      });

      await sender.start(['127.0.0.1:${server.port}']);
      await connected.future.timeout(const Duration(seconds: 3));
      sender.setCameraTargetKey('127.0.0.1:1');
      await sender.sendCameraSignal(
        const CameraSignal(kind: CameraSignalKind.request),
      );
      await sender.sendScreenSize(width: 1920, height: 1080);

      expect(
        await received.future.timeout(const Duration(seconds: 3)),
        isNot(contains(RecTypes.camera)),
      );
    },
  );

  test(
    'replays only the current text slide after a full-screen image',
    () async {
      final ServerSocket server = await ServerSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
      );
      final Completer<ProjectionPacket> received =
          Completer<ProjectionPacket>();
      final ProjectionPacketParser parser = ProjectionPacketParser();
      final TcpSenderService sender = TcpSenderService(
        onStatusChanged: (_) {},
        onError: (_, __) {},
        onCamera: (_, _) {},
      );

      server.listen((Socket client) {
        client.listen((List<int> chunk) {
          for (final ProjectionPacket packet in parser.addChunk(chunk)) {
            if (!received.isCompleted &&
                (packet.type == RecTypes.text || packet.type == RecTypes.pic)) {
              received.complete(packet);
            }
          }
        });
      });

      addTearDown(() async {
        await sender.stop();
        await server.close();
      });

      await sender.sendPic(Uint8List.fromList(<int>[1]), ext: 'png');
      await sender.sendText(
        title: 'Current slide',
        lines: <String>['Text'],
        wordToHighlight: 0,
      );
      await sender.start(<String>['127.0.0.1:${server.port}']);

      final ProjectionPacket packet = await received.future.timeout(
        const Duration(seconds: 3),
      );
      expect(packet.type, RecTypes.text);
      expect(RecTextRecord.fromBytes(packet.body).title, 'Current slide');
    },
  );

  test('sends a complete large image packet through a RawSocket', () async {
    final ServerSocket server = await ServerSocket.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    final Completer<void> connected = Completer<void>();
    final Completer<ProjectionPacket> received = Completer<ProjectionPacket>();
    final ProjectionPacketParser parser = ProjectionPacketParser();
    final TcpSenderService sender = TcpSenderService(
      onStatusChanged: (bool isConnected) {
        if (isConnected && !connected.isCompleted) {
          connected.complete();
        }
      },
      onError: (_, __) {},
      onCamera: (_, _) {},
    );

    server.listen((Socket client) {
      client.listen((List<int> chunk) {
        for (final ProjectionPacket packet in parser.addChunk(chunk)) {
          if (packet.type == RecTypes.pic && !received.isCompleted) {
            received.complete(packet);
          }
        }
      });
    });

    addTearDown(() async {
      await sender.stop();
      await server.close();
    });

    sender.start(<String>['127.0.0.1:${server.port}']);
    await connected.future.timeout(const Duration(seconds: 3));

    final Uint8List imageBytes = Uint8List.fromList(
      List<int>.generate(4 * 1024 * 1024, (int index) => index % 251),
    );
    expect(
      RecImageRecord.fromBytes(
        encodeImageRecord(bytes: imageBytes, ext: 'png'),
      ).imageBytes,
      imageBytes,
    );
    await sender.sendPic(imageBytes, ext: 'png');

    final ProjectionPacket packet = await received.future.timeout(
      const Duration(seconds: 10),
    );
    final RecImageRecord image = RecImageRecord.fromBytes(packet.body);
    expect(image.ext, 'png');
    expect(image.imageBytes, imageBytes);
  });
}
