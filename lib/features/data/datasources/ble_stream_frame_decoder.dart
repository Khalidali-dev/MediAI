import 'dart:convert';
import 'dart:typed_data';

import '../models/iot_telemetry_model.dart';

class DecodedFrameResult {
  final List<String> rawFrames;
  final List<IotTelemetryModel> validTelemetry;
  final List<String> malformedFrames;

  const DecodedFrameResult({
    required this.rawFrames,
    required this.validTelemetry,
    required this.malformedFrames,
  });
}

class BleStreamFrameDecoder {
  final StringBuffer _buffer = StringBuffer();
  final int maxBufferSizeBytes;
  int _sequenceCounter = 0;
  final String devicePort;

  BleStreamFrameDecoder({
    this.maxBufferSizeBytes = 4096,
    this.devicePort = 'BLE-GATT',
  });

  DecodedFrameResult processBytes(Uint8List bytes) {
    if (bytes.isEmpty) {
      return const DecodedFrameResult(
        rawFrames: [],
        validTelemetry: [],
        malformedFrames: [],
      );
    }
    final incomingString = utf8.decode(bytes, allowMalformed: true);
    return processChunk(incomingString);
  }

  DecodedFrameResult processChunk(String chunk) {
    if (chunk.isEmpty) {
      return const DecodedFrameResult(
        rawFrames: [],
        validTelemetry: [],
        malformedFrames: [],
      );
    }

    _buffer.write(chunk);

    if (_buffer.length > maxBufferSizeBytes) {
      final text = _buffer.toString();
      _buffer.clear();
      _buffer.write(text.substring(text.length - (maxBufferSizeBytes ~/ 2)));
    }

    final bufferContent = _buffer.toString();
    final lines = bufferContent.split('\n');

    _buffer.clear();
    if (!bufferContent.endsWith('\n')) {
      _buffer.write(lines.removeLast());
    }

    final List<String> rawFrames = [];
    final List<IotTelemetryModel> validTelemetry = [];
    final List<String> malformedFrames = [];

    for (final rawLine in lines) {
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty) continue;

      rawFrames.add(trimmed);
      _sequenceCounter++;

      final model = IotTelemetryModel.tryParseJson(
        trimmed,
        devicePort: devicePort,
        packetSequence: _sequenceCounter,
      );

      if (model != null) {
        validTelemetry.add(model);
      } else {
        malformedFrames.add(trimmed);
      }
    }

    return DecodedFrameResult(
      rawFrames: rawFrames,
      validTelemetry: validTelemetry,
      malformedFrames: malformedFrames,
    );
  }

  void reset() {
    _buffer.clear();
    _sequenceCounter = 0;
  }
}

typedef SerialStreamFrameDecoder = BleStreamFrameDecoder;

