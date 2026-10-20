import '../entities/iot_telemetry_entity.dart';
import '../entities/usb_port_info_entity.dart';

abstract class IotSerialRepository {
  /// Stream of parsed, verified biometric telemetry from biometric sensor
  Stream<IotTelemetryEntity> get telemetryStream;

  /// Stream of connection state updates
  Stream<DualModeConnectionStatus> get connectionStatusStream;

  /// Stream of raw incoming serial text lines / frames for the developer console
  Stream<String> get rawLogStream;

  /// Active transport mode (USB OTG vs BLE)
  IotTransportMode get activeTransportMode;

  /// Switch between USB OTG and BLE channels
  Future<void> switchTransportMode(IotTransportMode mode);

  /// Query available USB CDC ports or BLE peripherals
  Future<List<UsbPortInfoEntity>> getAvailablePorts({IotTransportMode? mode});

  /// Connect to a specific endpoint (USB Serial port or BLE MediScanAI_Node)
  Future<bool> connect({UsbPortInfoEntity? port, int baudRate = 115200});

  /// Disconnect active connection
  Future<void> disconnect();

  /// Transmit command/string to the biometric device (over CDC or BLE write)
  Future<void> sendData(String data);

  IotTelemetryEntity? get latestTelemetry;
  UsbPortInfoEntity? get connectedPort;
  DualModeConnectionStatus get currentStatus;
  int get packetsReceived;
  int get parseErrorsCount;

  void dispose();
}
