import 'dart:async';

import '../../domain/entities/ble_device_info_entity.dart';
import '../../domain/entities/iot_telemetry_entity.dart';
import '../../domain/repositories/iot_vitals_repository.dart';
import '../datasources/ble_telemetry_datasource.dart';

class IotVitalsRepositoryImpl implements IIotVitalsRepository {
  final IBleTelemetryDataSource _dataSource;
  IotTelemetryEntity? _latestTelemetry;
  StreamSubscription<IotTelemetryEntity>? _telemetrySub;

  IotVitalsRepositoryImpl({IBleTelemetryDataSource? dataSource})
      : _dataSource = dataSource ?? BleTelemetryDataSourceImpl() {
    _telemetrySub = _dataSource.telemetryStream.listen((data) {
      _latestTelemetry = data;
    });
  }

  @override
  Stream<IotTelemetryEntity> get telemetryStream => _dataSource.telemetryStream;

  @override
  Stream<DualModeConnectionStatus> get connectionStatusStream =>
      _dataSource.statusStream;

  @override
  Stream<String> get rawLogStream => _dataSource.rawLogStream;

  @override
  IotTransportMode get activeTransportMode => _dataSource.activeTransportMode;

  @override
  Future<void> switchTransportMode(IotTransportMode mode) =>
      _dataSource.switchMode(mode);

  @override
  Future<List<BleDeviceInfoEntity>> getAvailablePorts({IotTransportMode? mode}) =>
      _dataSource.listDevices(mode: mode);

  @override
  Future<bool> connect({BleDeviceInfoEntity? port, int baudRate = 115200}) =>
      _dataSource.connect(port: port, baudRate: baudRate);

  @override
  Future<void> disconnect() => _dataSource.disconnect();

  @override
  Future<void> sendData(String data) => _dataSource.writeData(data);

  @override
  IotTelemetryEntity? get latestTelemetry => _latestTelemetry;

  @override
  BleDeviceInfoEntity? get connectedPort => _dataSource.currentPort;

  @override
  DualModeConnectionStatus get currentStatus => _dataSource.currentStatus;

  @override
  int get packetsReceived => _dataSource.packetsReceived;

  @override
  int get parseErrorsCount => _dataSource.errorsCount;

  @override
  void dispose() {
    _telemetrySub?.cancel();
    _dataSource.dispose();
  }
}

typedef IotSerialRepositoryImpl = IotVitalsRepositoryImpl;

