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

/// Robust stream frame decoder for USB Serial telemetry.
/// Reassembles byte chunks, handles fragmented JSON strings terminated with `\n`,
/// and provides buffer overrun protection.
class SerialStreamFrameDecoder {
  final StringBuffer _buffer = StringBuffer();
  final int maxBufferSizeBytes;
  int _sequenceCounter = 0;
  final String devicePort;

  SerialStreamFrameDecoder({
    this.maxBufferSizeBytes = 4096,
    this.devicePort = 'USB-CDC',
  });

  /// Processes raw incoming byte chunks from the USB Serial port
  DecodedFrameResult processBytes(Uint8List bytes) {
    if (bytes.isEmpty) {
      return const DecodedFrameResult(
        rawFrames: [],
        validTelemetry: [],
        malformedFrames: [],
      );
    }

    // Decode with allowMalformed to survive line noise / glitchy start bytes
    final incomingString = utf8.decode(bytes, allowMalformed: true);
    return processChunk(incomingString);
  }

  /// Processes text chunks (used directly or after byte decoding)
  DecodedFrameResult processChunk(String chunk) {
    if (chunk.isEmpty) {
      return const DecodedFrameResult(
        rawFrames: [],
        validTelemetry: [],
        malformedFrames: [],
      );
    }

    _buffer.write(chunk);

    // Buffer Overrun Guard: If no newline is received and buffer exceeds limit,
    // safely purge older bytes to prevent memory bloat
    if (_buffer.length > maxBufferSizeBytes) {
      final current = _buffer.toString();
      final lastNewline = current.lastIndexOf('\n');
      _buffer.clear();
      if (lastNewline != -1 && lastNewline < current.length - 1) {
        // Keep partial trailing token after last newline
        _buffer.write(current.substring(lastNewline + 1));
      }
    }

    final accumulated = _buffer.toString();
    if (!accumulated.contains('\n')) {
      // Frame still incomplete, waiting for more bytes
      return const DecodedFrameResult(
        rawFrames: [],
        validTelemetry: [],
        malformedFrames: [],
      );
    }

    // Split accumulated data on newlines
    final segments = accumulated.split('\n');

    // The last segment is either empty (if ended exactly with \n)
    // or is a partial fragment of the next incoming frame!
    final trailingFragment = segments.removeLast();
    _buffer.clear();
    _buffer.write(trailingFragment);

    final rawFrames = <String>[];
    final validTelemetry = <IotTelemetryModel>[];
    final malformedFrames = <String>[];

    for (final rawSegment in segments) {
      final sanitized = rawSegment.replaceAll('\r', '').replaceAll('\x00', '').trim();
      if (sanitized.isEmpty) continue;

      rawFrames.add(sanitized);

      // Attempt parsing JSON
      final parsed = IotTelemetryModel.tryParseJson(
        sanitized,
        devicePort: devicePort,
        packetSequence: ++_sequenceCounter,
      );

      if (parsed != null) {
        validTelemetry.add(parsed);
      } else {
        malformedFrames.add(sanitized);
      }
    }

    return DecodedFrameResult(
      rawFrames: rawFrames,
      validTelemetry: validTelemetry,
      malformedFrames: malformedFrames,
    );
  }

  /// Flushes and resets the internal assembly buffer
  void reset() {
    _buffer.clear();
    _sequenceCounter = 0;
  }

  int get currentBufferSize => _buffer.length;
}
