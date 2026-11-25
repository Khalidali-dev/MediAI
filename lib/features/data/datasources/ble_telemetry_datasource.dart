import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../../domain/entities/ble_device_info_entity.dart';
import '../models/iot_telemetry_model.dart';
import 'ble_stream_frame_decoder.dart';

abstract class IBleTelemetryDataSource {
  Stream<IotTelemetryModel> get telemetryStream;
  Stream<DualModeConnectionStatus> get statusStream;
  Stream<String> get rawLogStream;

  IotTransportMode get activeTransportMode;
  Future<void> switchMode(IotTransportMode mode);

  Future<List<BleDeviceInfoEntity>> listDevices({IotTransportMode? mode});
  Future<bool> connect({BleDeviceInfoEntity? port, int baudRate = 115200});
  Future<void> disconnect();
  Future<void> writeData(String data);

  BleDeviceInfoEntity? get currentPort;
  DualModeConnectionStatus get currentStatus;
  int get packetsReceived;
  int get errorsCount;

  void dispose();
}

typedef IUsbSerialDataSource = IBleTelemetryDataSource;

class BleTelemetryDataSourceImpl implements IBleTelemetryDataSource {
  static const String defaultBleDeviceName = 'MediScanAI_Node';
  static const String targetServiceUuid = '4fafc201-1fb5-459e-8fcc-c5c9c331914b';
  static const String targetCharacteristicUuid = 'beb5483e-36e1-4688-b7f5-ea07361b26a8';

  final StreamController<IotTelemetryModel> _telemetryController =
      StreamController<IotTelemetryModel>.broadcast();
  @override
  Stream<IotTelemetryModel> get telemetryStream => _telemetryController.stream;

  final StreamController<DualModeConnectionStatus> _statusController =
      StreamController<DualModeConnectionStatus>.broadcast();
  @override
  Stream<DualModeConnectionStatus> get statusStream => _statusController.stream;

  final StreamController<String> _rawLogController =
      StreamController<String>.broadcast();
  @override
  Stream<String> get rawLogStream => _rawLogController.stream;

  @override
  IotTransportMode get activeTransportMode => IotTransportMode.ble;

  BluetoothDevice? _activeBleDevice;
  BluetoothCharacteristic? _activeBleCharacteristic;

  BleDeviceInfoEntity? _currentPort;
  @override
  BleDeviceInfoEntity? get currentPort => _currentPort;

  DualModeConnectionStatus _currentStatus = DualModeConnectionStatus.disconnected;
  @override
  DualModeConnectionStatus get currentStatus => _currentStatus;

  StreamSubscription<dynamic>? _bleSubscription;
  StreamSubscription<BluetoothConnectionState>? _bleConnectionStateSub;
  BleStreamFrameDecoder? _frameDecoder;

  int _packetsReceived = 0;
  @override
  int get packetsReceived => _packetsReceived;

  int _errorsCount = 0;
  @override
  int get errorsCount => _errorsCount;

  void _updateStatus(DualModeConnectionStatus status) {
    _currentStatus = status;
    if (!_statusController.isClosed) {
      _statusController.add(status);
    }
  }

  void _log(String message) {
    if (!_rawLogController.isClosed) {
      _rawLogController.add(message);
    }
  }

  @override
  Future<void> switchMode(IotTransportMode mode) async {
    _log('[SYS] Wireless BLE active');
  }

  @override
  Future<List<BleDeviceInfoEntity>> listDevices({IotTransportMode? mode}) async {
    _updateStatus(DualModeConnectionStatus.discovering);
    return await _scanBleDevices();
  }

  Future<List<BleDeviceInfoEntity>> _scanBleDevices() async {
    final List<BleDeviceInfoEntity> result = [];
    _log('[BLE] Scanning for biometric BLE nodes...');

    try {
      final isSupported = await FlutterBluePlus.isSupported;
      if (!isSupported) {
        _log('[WARN] BLE not supported on this device');
        _updateStatus(DualModeConnectionStatus.disconnected);
        return result;
      }

      final adapterState = await FlutterBluePlus.adapterState.first;
      if (adapterState != BluetoothAdapterState.on) {
        _log('[WARN] Bluetooth is off. Enabling...');
        try {
          await FlutterBluePlus.turnOn();
        } catch (_) {}
      }

      await FlutterBluePlus.stopScan();

      final Map<String, ScanResult> discoveredMap = {};
      final scanSub = FlutterBluePlus.scanResults.listen((results) {
        for (final r in results) {
          discoveredMap[r.device.remoteId.str] = r;
        }
      });

      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 4),
        androidUsesFineLocation: false,
      );

      await Future.delayed(const Duration(seconds: 4));
      await FlutterBluePlus.stopScan();
      await scanSub.cancel();

      for (final r in discoveredMap.values) {
        final dName = r.device.platformName.isNotEmpty
            ? r.device.platformName
            : r.advertisementData.advName;

        final isTargetNode = dName.toLowerCase().contains('mediscan') ||
            dName.toLowerCase().contains('biometric') ||
            dName.toLowerCase().contains('esp32') ||
            dName.toLowerCase().contains('derma') ||
            r.advertisementData.serviceUuids.any((u) => u.str.toLowerCase().contains('4fafc201'));

        if (isTargetNode || dName.isNotEmpty) {
          result.add(
            BleDeviceInfoEntity(
              deviceId: r.device.remoteId.str,
              deviceName: dName.isNotEmpty ? dName : 'MediScanAI_Node',
              rssi: r.rssi,
              serviceUuid: targetServiceUuid,
              characteristicUuid: targetCharacteristicUuid,
            ),
          );
        }
      }

      _log('[BLE] Found ${result.length} BLE nodes');
    } catch (e) {
      _log('[ERR] BLE Scan error: $e');
    }

    _updateStatus(_activeBleDevice != null
        ? DualModeConnectionStatus.connected
        : DualModeConnectionStatus.disconnected);

    return result;
  }

  @override
  Future<bool> connect({BleDeviceInfoEntity? port, int baudRate = 115200}) async {
    await disconnect();
    _updateStatus(DualModeConnectionStatus.connecting);
    return await _connectBle(port);
  }

  Future<bool> _connectBle(BleDeviceInfoEntity? port) async {
    final deviceId = port?.deviceId ?? '';
    if (deviceId.isEmpty) {
      _log('[ERR] No target BLE device selected');
      _updateStatus(DualModeConnectionStatus.error);
      return false;
    }

    _currentPort = port;
    _log('[BLE] Connecting to ${port?.deviceName} ($deviceId)...');

    try {
      final bleDevice = BluetoothDevice.fromId(deviceId);
      _activeBleDevice = bleDevice;

      await bleDevice.connect(
        license: License.nonprofit,
        timeout: const Duration(seconds: 12),
        autoConnect: false,
      );

      _bleConnectionStateSub = bleDevice.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          _log('[BLE] Peripheral disconnected');
          disconnect();
        }
      });

      try {
        await bleDevice.requestMtu(512);
      } catch (_) {}

      final services = await bleDevice.discoverServices();
      BluetoothCharacteristic? targetChar;

      for (final s in services) {
        final sUuid = s.uuid.str.toLowerCase();
        if (sUuid.contains(targetServiceUuid.toLowerCase()) || sUuid.contains('4fafc201')) {
          for (final c in s.characteristics) {
            final cUuid = c.uuid.str.toLowerCase();
            if (cUuid.contains(targetCharacteristicUuid.toLowerCase()) || cUuid.contains('beb5483e')) {
              targetChar = c;
              break;
            }
          }
        }
      }

      if (targetChar != null) {
        _activeBleCharacteristic = targetChar;
        await targetChar.setNotifyValue(true);

        _frameDecoder = BleStreamFrameDecoder(devicePort: port?.displayTitle ?? 'MediScanAI_Node');
        _log('[BLE] Subscribed to Telemetry Characteristic');
        _updateStatus(DualModeConnectionStatus.connected);

        _bleSubscription = targetChar.lastValueStream.listen(
          (bytes) {
            if (bytes.isNotEmpty) {
              _handleIncomingBytes(Uint8List.fromList(bytes));
            }
          },
          onError: (err) {
            _log('[ERR] BLE GATT notify error: $err');
            _errorsCount++;
            _updateStatus(DualModeConnectionStatus.error);
          },
        );
        return true;
      } else {
        _log('[ERR] Telemetry Characteristic not found');
        _updateStatus(DualModeConnectionStatus.error);
        disconnect();
        return false;
      }
    } catch (e) {
      _log('[ERR] BLE Connection error: $e');
      _updateStatus(DualModeConnectionStatus.error);
      disconnect();
      return false;
    }
  }

  void _handleIncomingBytes(Uint8List bytes) {
    if (_frameDecoder == null) return;
    final decodedResult = _frameDecoder!.processBytes(bytes);

    for (final rawFrame in decodedResult.rawFrames) {
      _log('RX: $rawFrame');
    }

    for (final telemetry in decodedResult.validTelemetry) {
      _packetsReceived++;
      _updateStatus(DualModeConnectionStatus.streaming);
      if (!_telemetryController.isClosed) {
        _telemetryController.add(telemetry);
      }
    }

    if (decodedResult.malformedFrames.isNotEmpty) {
      _errorsCount += decodedResult.malformedFrames.length;
    }
  }

  @override
  Future<void> writeData(String data) async {
    final payload = data.endsWith('\n') ? data : '$data\n';
    _log('TX: ${payload.trim()}');

    if (_activeBleCharacteristic != null) {
      try {
        await _activeBleCharacteristic!.write(utf8.encode(payload), withoutResponse: true);
      } catch (e) {
        _log('[ERR] BLE Transmit error: $e');
      }
    }
  }

  @override
  Future<void> disconnect() async {
    await _bleSubscription?.cancel();
    _bleSubscription = null;

    await _bleConnectionStateSub?.cancel();
    _bleConnectionStateSub = null;

    if (_activeBleDevice != null) {
      try {
        await _activeBleDevice!.disconnect();
      } catch (_) {}
      _activeBleDevice = null;
      _activeBleCharacteristic = null;
    }

    _frameDecoder?.reset();
    _frameDecoder = null;
    _currentPort = null;
    _updateStatus(DualModeConnectionStatus.disconnected);
    _log('[SYS] BLE Disconnected');
  }

  @override
  void dispose() {
    disconnect();
    if (!_telemetryController.isClosed) _telemetryController.close();
    if (!_statusController.isClosed) _statusController.close();
    if (!_rawLogController.isClosed) _rawLogController.close();
  }
}

typedef UsbSerialDataSourceImpl = BleTelemetryDataSourceImpl;

