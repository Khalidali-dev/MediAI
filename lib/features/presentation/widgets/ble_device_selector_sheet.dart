import 'package:flutter/material.dart';

import '../../domain/entities/ble_device_info_entity.dart';

class BleDeviceSelectorSheet extends StatefulWidget {
  final List<BleDeviceInfoEntity> ports;
  final BleDeviceInfoEntity? selectedPort;
  final IotTransportMode activeMode;
  final bool isConnected;
  final Function(IotTransportMode mode)? onModeChanged;
  final Function(BleDeviceInfoEntity port, int baudRate) onConnect;
  final VoidCallback onDisconnect;
  final VoidCallback onRefresh;

  const BleDeviceSelectorSheet({
    super.key,
    required this.ports,
    this.selectedPort,
    required this.activeMode,
    required this.isConnected,
    this.onModeChanged,
    required this.onConnect,
    required this.onDisconnect,
    required this.onRefresh,
  });

  @override
  State<BleDeviceSelectorSheet> createState() => _BleDeviceSelectorSheetState();
}

class _BleDeviceSelectorSheetState extends State<BleDeviceSelectorSheet> {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Color(0xFFE0F2F1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.bluetooth_searching,
                  color: Color(0xFF004D40),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Wireless Biometric Node',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1B2E2B),
                      ),
                    ),
                    Text(
                      'ESP32-C3 / SuperMini Optical Telemetry (BLE)',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFF00695C)),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Scan for BLE Devices',
                icon: const Icon(Icons.refresh, color: Color(0xFF004D40)),
                onPressed: widget.onRefresh,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFE0F2F1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF80CBC4)),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.cell_tower,
                  color: Color(0xFF004D40),
                  size: 16,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Listening for "MediScanAI_Node" (GATT Service: 4fafc201-1fb5-459e-8fcc-c5c9c331914b)',
                    style: TextStyle(fontSize: 11, color: Color(0xFF004D40), fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 20, color: Color(0xFFE0E0E0)),
          const Text(
            'Discovered BLE Biometric Nodes:',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFF1B2E2B)),
          ),
          const SizedBox(height: 8),
          Flexible(
            child: widget.ports.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.bluetooth_disabled,
                            size: 36,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'No BLE peripherals detected nearby.',
                            style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Ensure Biometric Scanner is powered on with BLE broadcasting.',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: widget.ports.length,
                    separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFEEEEEE)),
                    itemBuilder: (context, index) {
                      final port = widget.ports[index];
                      final isCurrent = (widget.selectedPort?.deviceId == port.deviceId) &&
                          widget.isConnected;

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                        leading: CircleAvatar(
                          backgroundColor: isCurrent ? const Color(0xFFE8F5E9) : const Color(0xFFE0F2F1),
                          child: Icon(
                            isCurrent ? Icons.bluetooth_connected : Icons.bluetooth,
                            color: isCurrent ? const Color(0xFF2E7D32) : const Color(0xFF004D40),
                            size: 18,
                          ),
                        ),
                        title: Text(
                          port.displayTitle,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1B2E2B)),
                        ),
                        subtitle: Text(
                          port.displaySubtitle,
                          style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600),
                        ),
                        trailing: isCurrent
                            ? ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFFEBEE),
                                  foregroundColor: Colors.red.shade700,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                ),
                                onPressed: () {
                                  widget.onDisconnect();
                                  Navigator.pop(context);
                                },
                                child: const Text('Disconnect', style: TextStyle(fontSize: 11)),
                              )
                            : ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF004D40),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                ),
                                onPressed: () {
                                  widget.onConnect(port, 115200);
                                  Navigator.pop(context);
                                },
                                child: const Text('Connect', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                              ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

typedef UsbDeviceSelectorSheet = BleDeviceSelectorSheet;

