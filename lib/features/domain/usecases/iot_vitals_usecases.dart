import '../entities/ble_device_info_entity.dart';
import '../entities/iot_telemetry_entity.dart';
import '../repositories/iot_vitals_repository.dart';

class GetBleDevicesUseCase {
  final IIotVitalsRepository repository;
  GetBleDevicesUseCase(this.repository);

  Future<List<BleDeviceInfoEntity>> call({IotTransportMode? mode}) =>
      repository.getAvailablePorts(mode: mode);
}

class ConnectBleDeviceUseCase {
  final IIotVitalsRepository repository;
  ConnectBleDeviceUseCase(this.repository);

  Future<bool> call({BleDeviceInfoEntity? port, int baudRate = 115200}) =>
      repository.connect(port: port, baudRate: baudRate);
}

class DisconnectBleDeviceUseCase {
  final IIotVitalsRepository repository;
  DisconnectBleDeviceUseCase(this.repository);

  Future<void> call() => repository.disconnect();
}

class SwitchTransportModeUseCase {
  final IIotVitalsRepository repository;
  SwitchTransportModeUseCase(this.repository);

  Future<void> call(IotTransportMode mode) => repository.switchTransportMode(mode);
}

class WatchBleTelemetryUseCase {
  final IIotVitalsRepository repository;
  WatchBleTelemetryUseCase(this.repository);

  Stream<IotTelemetryEntity> call() => repository.telemetryStream;
}

class WatchBleStatusUseCase {
  final IIotVitalsRepository repository;
  WatchBleStatusUseCase(this.repository);

  Stream<DualModeConnectionStatus> call() => repository.connectionStatusStream;
}

class WatchBleRawLogsUseCase {
  final IIotVitalsRepository repository;
  WatchBleRawLogsUseCase(this.repository);

  Stream<String> call() => repository.rawLogStream;
}

class SendBleCommandUseCase {
  final IIotVitalsRepository repository;
  SendBleCommandUseCase(this.repository);

  Future<void> call(String command) => repository.sendData(command);
}

typedef GetUsbPortsUseCase = GetBleDevicesUseCase;
typedef ConnectUsbSerialUseCase = ConnectBleDeviceUseCase;
typedef DisconnectUsbSerialUseCase = DisconnectBleDeviceUseCase;
typedef WatchUsbTelemetryUseCase = WatchBleTelemetryUseCase;
typedef WatchUsbStatusUseCase = WatchBleStatusUseCase;
typedef WatchUsbRawLogsUseCase = WatchBleRawLogsUseCase;
typedef SendUsbCommandUseCase = SendBleCommandUseCase;

