import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/ble_device_info_entity.dart';
import '../../domain/entities/clinical_session_entities.dart';
import '../../domain/entities/iot_telemetry_entity.dart';
import '../../domain/usecases/iot_vitals_usecases.dart';
import 'iot_vitals_event.dart';
import 'iot_vitals_state.dart';

class _StabilizationSample {
  final int bpm;
  final int spo2;
  final double temp;
  final DateTime time;

  const _StabilizationSample({
    required this.bpm,
    required this.spo2,
    required this.temp,
    required this.time,
  });
}

class IotVitalsBloc extends Bloc<IotVitalsEvent, IotVitalsState> {
  final GetBleDevicesUseCase getPortsUseCase;
  final ConnectBleDeviceUseCase connectUseCase;
  final DisconnectBleDeviceUseCase disconnectUseCase;
  final SwitchTransportModeUseCase switchTransportModeUseCase;
  final WatchBleTelemetryUseCase watchTelemetryUseCase;
  final WatchBleStatusUseCase watchStatusUseCase;
  final WatchBleRawLogsUseCase watchRawLogsUseCase;
  final SendBleCommandUseCase sendCommandUseCase;

  StreamSubscription<dynamic>? _telemetrySub;
  StreamSubscription<dynamic>? _statusSub;
  StreamSubscription<dynamic>? _rawLogSub;

  final List<_StabilizationSample> _stabilityBuffer = [];

  IotVitalsBloc({
    required this.getPortsUseCase,
    required this.connectUseCase,
    required this.disconnectUseCase,
    required this.switchTransportModeUseCase,
    required this.watchTelemetryUseCase,
    required this.watchStatusUseCase,
    required this.watchRawLogsUseCase,
    required this.sendCommandUseCase,
  }) : super(const IotVitalsState()) {
    on<IotVitalsStarted>(_onStarted);
    on<SwitchIotTransportMode>(_onSwitchTransportMode);
    on<RefreshBleDevices>(_onRefreshPorts);
    on<ConnectBleDevice>(_onConnectPort);
    on<DisconnectBleDevice>(_onDisconnectPort);
    on<LockVitalsSnapshot>(_onLockSnapshot);
    on<ClearVitalsSnapshot>(_onClearSnapshot);
    on<SendIotCommand>(_onSendCommand);
    on<ClearIotLogs>(_onClearLogs);
    on<ToggleRawConsole>(_onToggleRawConsole);
    on<IotTelemetryReceived>(_onTelemetryReceived);
    on<IotStatusChanged>(_onStatusChanged);
    on<IotRawLogReceived>(_onRawLogReceived);
  }

  Future<void> _onStarted(
    IotVitalsStarted event,
    Emitter<IotVitalsState> emit,
  ) async {
    await _telemetrySub?.cancel();
    _telemetrySub = watchTelemetryUseCase().listen((telemetry) {
      add(IotTelemetryReceived(telemetry));
    });

    await _statusSub?.cancel();
    _statusSub = watchStatusUseCase().listen((status) {
      add(IotStatusChanged(status));
    });

    await _rawLogSub?.cancel();
    _rawLogSub = watchRawLogsUseCase().listen((logLine) {
      add(IotRawLogReceived(logLine));
    });

    final ports = await getPortsUseCase(mode: state.activeTransportMode);
    emit(state.copyWith(availablePorts: ports));
  }

  Future<void> _onSwitchTransportMode(
    SwitchIotTransportMode event,
    Emitter<IotVitalsState> emit,
  ) async {
    emit(state.copyWith(
      activeTransportMode: event.mode,
      selectedPort: null,
      status: DualModeConnectionStatus.disconnected,
    ));

    await switchTransportModeUseCase(event.mode);
    final ports = await getPortsUseCase(mode: event.mode);
    emit(state.copyWith(availablePorts: ports));
  }

  Future<void> _onRefreshPorts(
    RefreshBleDevices event,
    Emitter<IotVitalsState> emit,
  ) async {
    final mode = event.mode ?? state.activeTransportMode;
    final ports = await getPortsUseCase(mode: mode);
    emit(state.copyWith(availablePorts: ports));
  }

  Future<void> _onConnectPort(
    ConnectBleDevice event,
    Emitter<IotVitalsState> emit,
  ) async {
    final mode = event.port?.transportMode ?? state.activeTransportMode;
    emit(state.copyWith(
      selectedPort: event.port,
      activeTransportMode: mode,
      baudRate: event.baudRate,
      errorMessage: null,
    ));

    final success = await connectUseCase(
      port: event.port,
      baudRate: event.baudRate,
    );

    if (!success) {
      emit(state.copyWith(
        errorMessage: 'Failed to establish Wireless BLE link with selected biometric device.',
      ));
    }
  }

  Future<void> _onDisconnectPort(
    DisconnectBleDevice event,
    Emitter<IotVitalsState> emit,
  ) async {
    await disconnectUseCase();
    emit(state.copyWith(
      selectedPort: null,
      status: DualModeConnectionStatus.disconnected,
    ));
  }

  void _onLockSnapshot(
    LockVitalsSnapshot event,
    Emitter<IotVitalsState> emit,
  ) {
    emit(state.copyWith(
      lockedSnapshot: event.snapshot,
      isSnapshotLocked: true,
    ));
  }

  void _onClearSnapshot(
    ClearVitalsSnapshot event,
    Emitter<IotVitalsState> emit,
  ) {
    _stabilityBuffer.clear();
    emit(state.copyWith(
      lockedSnapshot: null,
      isSnapshotLocked: false,
    ));
  }

  Future<void> _onSendCommand(
    SendIotCommand event,
    Emitter<IotVitalsState> emit,
  ) async {
    await sendCommandUseCase(event.command);
  }

  void _onClearLogs(
    ClearIotLogs event,
    Emitter<IotVitalsState> emit,
  ) {
    emit(state.copyWith(rawLogs: const []));
  }

  void _onToggleRawConsole(
    ToggleRawConsole event,
    Emitter<IotVitalsState> emit,
  ) {
    emit(state.copyWith(showRawConsole: !state.showRawConsole));
  }

  void _onTelemetryReceived(
    IotTelemetryReceived event,
    Emitter<IotVitalsState> emit,
  ) {
    final telemetry = event.telemetry;
    final history = List<IotTelemetryEntity>.from(state.telemetryHistory);
    history.add(telemetry);
    if (history.length > 60) {
      history.removeAt(0);
    }

    VitalsSnapshot? lockedSnapshot = state.lockedSnapshot;
    bool isSnapshotLocked = state.isSnapshotLocked;

    if (telemetry.finger) {
      final bool isPhysiologicallyPlausible =
          telemetry.bpm >= 45 && telemetry.bpm <= 210 && telemetry.spo2 >= 70 && telemetry.spo2 <= 100;

      if (isPhysiologicallyPlausible) {
        _stabilityBuffer.add(_StabilizationSample(
          bpm: telemetry.bpm,
          spo2: telemetry.spo2,
          temp: telemetry.temp,
          time: DateTime.now(),
        ));

        if (_stabilityBuffer.length > 10) {
          _stabilityBuffer.removeAt(0);
        }

        if (_stabilityBuffer.length >= 4) {
          final recent = _stabilityBuffer.sublist(_stabilityBuffer.length - 4);
          final avgBpm = (recent.map((s) => s.bpm).reduce((a, b) => a + b) / recent.length).round();
          final avgSpo2 = (recent.map((s) => s.spo2).reduce((a, b) => a + b) / recent.length).round();
          final avgTemp = double.parse(
              (recent.map((s) => s.temp).reduce((a, b) => a + b) / recent.length).toStringAsFixed(1));

          lockedSnapshot = VitalsSnapshot(
            heartRate: avgBpm,
            spo2: avgSpo2,
            temperature: avgTemp,
            capturedAt: DateTime.now(),
            isLocked: true,
          );
        }
      }
    } else {
      if (_stabilityBuffer.length >= 4 && lockedSnapshot != null) {
        isSnapshotLocked = true;
      }
    }

    emit(state.copyWith(
      currentTelemetry: telemetry,
      telemetryHistory: history,
      packetsReceived: state.packetsReceived + 1,
      lockedSnapshot: lockedSnapshot,
      isSnapshotLocked: isSnapshotLocked,
    ));
  }

  void _onStatusChanged(
    IotStatusChanged event,
    Emitter<IotVitalsState> emit,
  ) {
    emit(state.copyWith(status: event.status));
  }

  void _onRawLogReceived(
    IotRawLogReceived event,
    Emitter<IotVitalsState> emit,
  ) {
    final logs = List<String>.from(state.rawLogs);
    logs.add(event.logLine);
    if (logs.length > 200) {
      logs.removeAt(0);
    }
    emit(state.copyWith(rawLogs: logs));
  }

  @override
  Future<void> close() {
    _telemetrySub?.cancel();
    _statusSub?.cancel();
    _rawLogSub?.cancel();
    return super.close();
  }
}

typedef UsbSerialBloc = IotVitalsBloc;
typedef TelemetryBloc = IotVitalsBloc;
