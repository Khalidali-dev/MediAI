import '../entities/ble_device_info_entity.dart';
import '../entities/iot_telemetry_entity.dart';

abstract class IIotVitalsRepository {
  Stream<IotTelemetryEntity> get telemetryStream;
  Stream<DualModeConnectionStatus> get connectionStatusStream;
  Stream<String> get rawLogStream;

  IotTransportMode get activeTransportMode;
  Future<void> switchTransportMode(IotTransportMode mode);
  Future<List<BleDeviceInfoEntity>> getAvailablePorts({IotTransportMode? mode});
  Future<bool> connect({BleDeviceInfoEntity? port, int baudRate = 115200});
  Future<void> disconnect();
  Future<void> sendData(String data);

  IotTelemetryEntity? get latestTelemetry;
  BleDeviceInfoEntity? get connectedPort;
  DualModeConnectionStatus get currentStatus;
  int get packetsReceived;
  int get parseErrorsCount;

  void dispose();
}

typedef IotSerialRepository = IIotVitalsRepository;

