import '../../domain/entities/ble_device_info_entity.dart';
import '../../domain/entities/clinical_session_entities.dart';
import '../../domain/entities/iot_telemetry_entity.dart';

sealed class IotVitalsEvent {
  const IotVitalsEvent();
}

class IotVitalsStarted extends IotVitalsEvent {
  const IotVitalsStarted();
}

class SwitchIotTransportMode extends IotVitalsEvent {
  final IotTransportMode mode;
  const SwitchIotTransportMode(this.mode);
}

class RefreshBleDevices extends IotVitalsEvent {
  final IotTransportMode? mode;
  const RefreshBleDevices({this.mode});
}

class ConnectBleDevice extends IotVitalsEvent {
  final BleDeviceInfoEntity? port;
  final int baudRate;

  const ConnectBleDevice({this.port, this.baudRate = 115200});
}

class DisconnectBleDevice extends IotVitalsEvent {
  const DisconnectBleDevice();
}

class LockVitalsSnapshot extends IotVitalsEvent {
  final VitalsSnapshot snapshot;
  const LockVitalsSnapshot(this.snapshot);
}

class ClearVitalsSnapshot extends IotVitalsEvent {
  const ClearVitalsSnapshot();
}

class SendIotCommand extends IotVitalsEvent {
  final String command;
  const SendIotCommand(this.command);
}

class ClearIotLogs extends IotVitalsEvent {
  const ClearIotLogs();
}

class ToggleRawConsole extends IotVitalsEvent {
  const ToggleRawConsole();
}

class IotTelemetryReceived extends IotVitalsEvent {
  final IotTelemetryEntity telemetry;
  const IotTelemetryReceived(this.telemetry);
}

class IotStatusChanged extends IotVitalsEvent {
  final DualModeConnectionStatus status;
  const IotStatusChanged(this.status);
}

class IotRawLogReceived extends IotVitalsEvent {
  final String logLine;
  const IotRawLogReceived(this.logLine);
}

typedef UsbSerialEvent = IotVitalsEvent;
typedef UsbSerialStarted = IotVitalsStarted;
typedef RefreshUsbPorts = RefreshBleDevices;
typedef ConnectUsbPort = ConnectBleDevice;
typedef DisconnectUsbPort = DisconnectBleDevice;
typedef SendUsbCommand = SendIotCommand;
typedef ClearUsbLogs = ClearIotLogs;
typedef UsbTelemetryReceived = IotTelemetryReceived;
typedef UsbStatusChanged = IotStatusChanged;
typedef UsbRawLogReceived = IotRawLogReceived;

