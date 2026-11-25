enum IotTransportMode {
  ble,
}

enum DualModeConnectionStatus {
  disconnected,
  discovering,
  connecting,
  connected,
  streaming,
  error,
}

typedef UsbSerialConnectionStatus = DualModeConnectionStatus;

class BleDeviceInfoEntity {
  final String deviceName;
  final String deviceId;
  final int? rssi;
  final String serviceUuid;
  final String characteristicUuid;

  const BleDeviceInfoEntity({
    required this.deviceName,
    required this.deviceId,
    this.rssi,
    this.serviceUuid = '4fafc201-1fb5-459e-8fcc-c5c9c331914b',
    this.characteristicUuid = 'beb5483e-36e1-4688-b7f5-ea07361b26a8',
  });

  factory BleDeviceInfoEntity.ble({
    required String deviceId,
    String deviceName = 'MediScanAI_Node',
    int? rssi,
    String serviceUuid = '4fafc201-1fb5-459e-8fcc-c5c9c331914b',
    String characteristicUuid = 'beb5483e-36e1-4688-b7f5-ea07361b26a8',
  }) {
    return BleDeviceInfoEntity(
      deviceName: deviceName,
      deviceId: deviceId,
      rssi: rssi,
      serviceUuid: serviceUuid,
      characteristicUuid: characteristicUuid,
    );
  }

  String get bleDeviceId => deviceId;
  IotTransportMode get transportMode => IotTransportMode.ble;
  bool get isEsp32 => true;

  String get displayTitle => deviceName.isNotEmpty ? deviceName : 'MediScanAI_Node';

  String get displaySubtitle {
    final rssiStr = rssi != null ? ' • RSSI: ${rssi}dBm' : '';
    return 'ESP32-C3 BLE GATT$rssiStr';
  }
}

typedef UsbPortInfoEntity = BleDeviceInfoEntity;

