import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/models/iot_vitals_model.dart';
import '../../../../core/services/iot_vitals_service.dart';
import '../../../../core/services/locale_service.dart';
import '../../data/repositories/iot_vitals_repository_impl.dart';
import '../../domain/entities/iot_telemetry_entity.dart';
import '../../domain/usecases/iot_vitals_usecases.dart';
import '../bloc/clinical_session/clinical_session_bloc.dart';
import '../bloc/clinical_session/clinical_session_event.dart';
import '../bloc/iot_vitals_bloc.dart';
import '../bloc/iot_vitals_event.dart';
import '../bloc/iot_vitals_state.dart';
import '../widgets/ble_device_selector_sheet.dart';
import '../widgets/finger_detection_banner.dart';
import '../widgets/live_ppg_waveform_painter.dart';
import '../widgets/vitals_metric_card.dart';

class IotVitalsPage extends StatelessWidget {
  const IotVitalsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<IotVitalsRepositoryImpl>(
      create: (_) => IotVitalsRepositoryImpl(),
      child: Builder(
        builder: (repoContext) {
          final repo = repoContext.read<IotVitalsRepositoryImpl>();
          return BlocProvider<IotVitalsBloc>(
            create: (_) => IotVitalsBloc(
              getPortsUseCase: GetBleDevicesUseCase(repo),
              connectUseCase: ConnectBleDeviceUseCase(repo),
              disconnectUseCase: DisconnectBleDeviceUseCase(repo),
              switchTransportModeUseCase: SwitchTransportModeUseCase(repo),
              watchTelemetryUseCase: WatchBleTelemetryUseCase(repo),
              watchStatusUseCase: WatchBleStatusUseCase(repo),
              watchRawLogsUseCase: WatchBleRawLogsUseCase(repo),
              sendCommandUseCase: SendBleCommandUseCase(repo),
            )..add(const IotVitalsStarted()),
            child: const _IotVitalsView(),
          );
        },
      ),
    );
  }
}

class _IotVitalsView extends StatefulWidget {
  const _IotVitalsView();

  @override
  State<_IotVitalsView> createState() => _IotVitalsViewState();
}

class _IotVitalsViewState extends State<_IotVitalsView> {
  bool _useFahrenheit = false;

  void _showDeviceSelector(BuildContext context, IotVitalsState state) {
    final bloc = context.read<IotVitalsBloc>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return BlocBuilder<IotVitalsBloc, IotVitalsState>(
          bloc: bloc,
          builder: (ctx, currentState) {
            return BleDeviceSelectorSheet(
              ports: currentState.availablePorts,
              selectedPort: currentState.selectedPort,
              activeMode: currentState.activeTransportMode,
              isConnected: currentState.isConnected,
              onConnect: (port, baudRate) {
                bloc.add(ConnectBleDevice(port: port, baudRate: baudRate));
              },
              onDisconnect: () => bloc.add(const DisconnectBleDevice()),
              onRefresh: () => bloc.add(
                RefreshBleDevices(mode: currentState.activeTransportMode),
              ),
            );
          },
        );
      },
    );
  }

  void _attachVitalsToRecord(
    BuildContext context,
    IotVitalsState state,
    bool isUrdu,
  ) {
    final snapshot = state.activeOrLockedSnapshot;
    if (snapshot == null || snapshot.heartRate <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isUrdu
                ? 'کوئی فعال یا محفوظ شدہ وائٹلز سگنل نہیں ہے۔ براہ کرم بائیو میٹرک سنسر پر انگلی رکھیں۔'
                : 'No active or locked vitals signal. Place finger gently on the biometric scanner before attaching to clinical record.',
          ),
          backgroundColor: Colors.amber.shade900,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // 1. Attach to shared ClinicalSessionBloc
    context.read<ClinicalSessionBloc>().add(AttachVitalsSnapshot(snapshot));

    // 2. Synchronize to global IotVitalsService
    final vitals = IotVitalsReading(
      heartRate: snapshot.heartRate,
      spo2: snapshot.spo2,
      temperatureCelsius: snapshot.temperature,
      timestamp: snapshot.capturedAt,
      deviceId: 'BIOMETRIC-SCANNER',
      deviceName: 'MediScanAI Biometric Scanner',
      hardwareNode: 'Clinical Biometric Module',
    );
    IotVitalsService.instance.recordExternalVitals(vitals);

    // 3. User Feedback
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Color(0xFF64FFDA), size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isUrdu
                    ? 'کلینیکل وائٹلز کامیابی کے ساتھ سیشن سے منسلک ہو گئے (${snapshot.heartRate} BPM • ${snapshot.spo2}% SpO₂ • ${snapshot.temperature.toStringAsFixed(1)}°C)'
                    : 'Clinical Vitals attached to active session (${snapshot.heartRate} BPM • ${snapshot.spo2}% SpO₂ • ${snapshot.temperature.toStringAsFixed(1)}°C)',
                style: const TextStyle(fontSize: 12.5, color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF00382E),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Color(0xFF004D40)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: LocaleService.currentLocale,
      builder: (context, locale, _) {
        final isUrdu = locale.languageCode == 'ur';

        return BlocConsumer<IotVitalsBloc, IotVitalsState>(
          listener: (context, state) {
            if (state.errorMessage != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.errorMessage!),
                  backgroundColor: Colors.red.shade900,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          },
          builder: (context, state) {
            final isConnected = state.isConnected;
            final isStreaming = state.isStreaming;
            final hasFinger = state.hasFinger;
            final hasLocked = state.hasLockedSnapshot;
            final locked = state.lockedSnapshot;

            final telemetry =
                state.currentTelemetry ??
                IotTelemetryEntity(
                  finger: false,
                  bpm: 0,
                  spo2: 0,
                  temp: 0.0,
                  status: isConnected ? 'AWAITING_FINGER' : 'DISCONNECTED',
                  timestamp: DateTime.now(),
                );

            final canAttach =
                (isConnected && hasFinger && telemetry.bpm > 0) || hasLocked;

            return Directionality(
              textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
              child: Scaffold(
                backgroundColor: const Color(0xFFF7F9FA),
                appBar: AppBar(
                  backgroundColor: const Color(0xFF004D40),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  surfaceTintColor: Colors.transparent,
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          isUrdu
                              ? 'طبی IoT وائٹلز مانیٹر'
                              : 'Clinical IoT Vitals Hub',
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 0.3,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isStreaming
                              ? const Color(0xFF00E676).withValues(alpha: 0.2)
                              : isConnected
                              ? const Color(0xFFFFD600).withValues(alpha: 0.2)
                              : Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isStreaming
                                ? const Color(0xFF00E676)
                                : isConnected
                                ? const Color(0xFFFFD600)
                                : Colors.white38,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: isStreaming
                                    ? const Color(0xFF00E676)
                                    : isConnected
                                    ? const Color(0xFFFFD600)
                                    : Colors.grey.shade400,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              isStreaming
                                  ? 'BLE STREAMING'
                                  : isConnected
                                  ? 'BLE CONNECTED'
                                  : 'DISCONNECTED',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                                color: isStreaming
                                    ? const Color(0xFF00E676)
                                    : isConnected
                                    ? const Color(0xFFFFD600)
                                    : Colors.white70,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    IconButton(
                      tooltip: 'Wireless BLE Biometric Scanner',
                      icon: const Icon(
                        Icons.bluetooth_searching,
                        color: Colors.white,
                      ),
                      onPressed: () => _showDeviceSelector(context, state),
                    ),
                  ],
                ),
                body: RefreshIndicator(
                  color: const Color(0xFF004D40),
                  backgroundColor: Colors.white,
                  onRefresh: () async {
                    context.read<IotVitalsBloc>().add(
                      RefreshBleDevices(mode: state.activeTransportMode),
                    );
                  },
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHardwareBar(context, state, isUrdu),
                        const SizedBox(height: 12),

                        FingerDetectionBanner(
                          hasFinger: hasFinger,
                          status: telemetry.status,
                          signalQuality: telemetry.signalQualityPercent,
                          isDarkMode: false,
                        ),
                        const SizedBox(height: 14),

                        if (!hasFinger && hasLocked) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFF81C784),
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF2E7D32)
                                      .withValues(alpha: 0.08),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFC8E6C9),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.lock_clock,
                                    color: Color(0xFF1B5E20),
                                    size: 16,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text(
                                        'SESSION CAPTURED • LOCKED',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF1B5E20),
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Captured at ${locked!.formattedCaptureTime} • Measurements frozen for clinical record',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF2E7D32),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],

                        LivePpgWaveformWidget(
                          telemetryHistory: state.telemetryHistory,
                          bpm: hasFinger
                              ? telemetry.bpm
                              : (hasLocked ? locked!.heartRate : 0),
                          isFingerDetected: isConnected && hasFinger,
                          isMeasuring: isStreaming,
                          primaryColor: const Color(0xFF00796B),
                          isDarkMode: false,
                        ),
                        const SizedBox(height: 14),

                        Row(
                          children: [
                            Expanded(
                              child: VitalsMetricCard(
                                title: isUrdu ? 'دل کی دھڑکن' : 'Heart Rate',
                                value:
                                    isConnected &&
                                        hasFinger &&
                                        telemetry.bpm > 0
                                    ? '${telemetry.bpm}'
                                    : (hasLocked
                                          ? '${locked!.heartRate}'
                                          : '--'),
                                unit: 'BPM',
                                status:
                                    isConnected &&
                                        hasFinger &&
                                        telemetry.bpm > 0
                                    ? (telemetry.isTachycardic
                                          ? 'Tachycardia'
                                          : telemetry.isBradycardic
                                          ? 'Bradycardia'
                                          : 'Normal Rhythm')
                                    : (hasLocked
                                          ? 'SESSION CAPTURED • LOCKED'
                                          : (isConnected
                                                ? 'NO SENSOR CONTACT'
                                                : 'Disconnected')),
                                icon: Icons.favorite,
                                themeColor: const Color(0xFFE53935),
                                bgTint: const Color(0xFFFF5252),
                                isAlert: isConnected && hasFinger
                                    ? (telemetry.isTachycardic ||
                                          telemetry.isBradycardic)
                                    : (hasLocked &&
                                          (locked!.isTachycardic ||
                                              locked.isBradycardic)),
                                isNoSignal:
                                    (!isConnected || !hasFinger) && !hasLocked,
                                isDarkMode: false,
                                normalRange: '60 - 100',
                                trailingBadge: hasLocked && !hasFinger
                                    ? Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE8F5E9),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFF81C784),
                                            width: 0.8,
                                          ),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.lock,
                                              size: 9,
                                              color: Color(0xFF1B5E20),
                                            ),
                                            SizedBox(width: 2),
                                            Text(
                                              'LOCKED',
                                              style: TextStyle(
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF1B5E20),
                                                letterSpacing: 0.4,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: VitalsMetricCard(
                                title: isUrdu
                                    ? 'خون میں آکسیجن'
                                    : 'Oxygen Saturation',
                                value:
                                    isConnected &&
                                        hasFinger &&
                                        telemetry.spo2 > 0
                                    ? '${telemetry.spo2}'
                                    : (hasLocked ? '${locked!.spo2}' : '--'),
                                unit: '% SpO₂',
                                status:
                                    isConnected &&
                                        hasFinger &&
                                        telemetry.spo2 > 0
                                    ? (telemetry.isHypoxic
                                          ? 'Hypoxia Warning'
                                          : 'Optimal Saturation')
                                    : (hasLocked
                                          ? 'SESSION CAPTURED • LOCKED'
                                          : (isConnected
                                                ? 'NO SENSOR CONTACT'
                                                : 'Disconnected')),
                                icon: Icons.water_drop,
                                themeColor: const Color(0xFF00897B),
                                bgTint: const Color(0xFF00BFA5),
                                isAlert: isConnected && hasFinger
                                    ? telemetry.isHypoxic
                                    : (hasLocked && locked!.isHypoxic),
                                isNoSignal:
                                    (!isConnected || !hasFinger) && !hasLocked,
                                isDarkMode: false,
                                normalRange: '> 95%',
                                trailingBadge: hasLocked && !hasFinger
                                    ? Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE8F5E9),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFF81C784),
                                            width: 0.8,
                                          ),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.lock,
                                              size: 9,
                                              color: Color(0xFF1B5E20),
                                            ),
                                            SizedBox(width: 2),
                                            Text(
                                              'LOCKED',
                                              style: TextStyle(
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF1B5E20),
                                                letterSpacing: 0.4,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Peripheral Body Temperature Card (Full Width)
                        VitalsMetricCard(
                          title: isUrdu
                              ? 'جسم کا درجہ حرارت (پیریفرل)'
                              : 'Peripheral Body Temperature',
                          value:
                              isConnected && hasFinger && telemetry.temp > 0.0
                              ? (_useFahrenheit
                                    ? telemetry.tempFahrenheit.toStringAsFixed(
                                        1,
                                      )
                                    : telemetry.temp.toStringAsFixed(1))
                              : (hasLocked
                                    ? (_useFahrenheit
                                          ? locked!.temperatureFahrenheit
                                                .toStringAsFixed(1)
                                          : locked!.temperature.toStringAsFixed(
                                              1,
                                            ))
                                    : '--'),
                          unit: _useFahrenheit ? '°F' : '°C',
                          status:
                              isConnected && hasFinger && telemetry.temp > 0.0
                              ? (telemetry.isFebrile
                                    ? 'Fever Alert'
                                    : (telemetry.isPeripheralHypothermia
                                          ? 'Severe Hypothermia'
                                          : (telemetry.temp < 29.5
                                                ? 'Cool Periphery'
                                                : 'Normal Peripheral Temp')))
                              : (hasLocked
                                    ? 'SESSION CAPTURED • LOCKED'
                                    : (isConnected
                                          ? 'NO SENSOR CONTACT'
                                          : 'Disconnected')),
                          icon: Icons.thermostat,
                          themeColor: const Color(0xFFF57C00),
                          bgTint: const Color(0xFFFFA726),
                          isAlert: isConnected && hasFinger
                              ? (telemetry.isFebrile ||
                                    telemetry.isPeripheralHypothermia)
                              : (hasLocked &&
                                    (locked!.isFebrile ||
                                        locked.isPeripheralHypothermia)),
                          isNoSignal:
                              (!isConnected || !hasFinger) && !hasLocked,
                          isDarkMode: false,
                          normalRange: _useFahrenheit
                              ? '85.1 - 97.2°F'
                              : '29.5 - 36.2°C',
                          trailingBadge: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (hasLocked && !hasFinger) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 2,
                                  ),
                                  margin: const EdgeInsets.only(right: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8F5E9),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: const Color(0xFF81C784),
                                      width: 0.8,
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.lock,
                                        size: 9,
                                        color: Color(0xFF1B5E20),
                                      ),
                                      SizedBox(width: 2),
                                      Text(
                                        'LOCKED',
                                        style: TextStyle(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF1B5E20),
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              InkWell(
                                onTap: () => setState(
                                  () => _useFahrenheit = !_useFahrenheit,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF3E0),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: const Color(0xFFFFB74D),
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Text(
                                    _useFahrenheit
                                        ? 'Switch to °C'
                                        : 'Switch to °F',
                                    style: const TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFE65100),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // 6. Clinical Advisory Summary Card
                        _buildClinicalAdvisoryCard(state, telemetry, isUrdu),
                        const SizedBox(height: 14),

                        // 7. Action Button: Attach Vitals to Clinical Record & AI Triage
                        SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: canAttach
                                  ? const Color(0xFF004D40)
                                  : Colors.grey.shade300,
                              foregroundColor: canAttach
                                  ? Colors.white
                                  : Colors.grey.shade500,
                              elevation: canAttach ? 2 : 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: canAttach
                                ? () => _attachVitalsToRecord(
                                    context,
                                    state,
                                    isUrdu,
                                  )
                                : null,
                            icon: const Icon(
                              Icons.bookmark_add_outlined,
                              size: 20,
                            ),
                            label: Text(
                              isUrdu
                                  ? 'وائٹلز کو کلینیکل ریکارڈ اور AI ٹرائیج سے منسلک کریں'
                                  : 'Attach Vitals to Clinical Record & AI Triage',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: canAttach
                                    ? Colors.white
                                    : Colors.grey.shade500,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildHardwareBar(
    BuildContext context,
    IotVitalsState state,
    bool isUrdu,
  ) {
    final isConnected = state.isConnected;
    final deviceTitle =
        state.selectedPort?.displayTitle ??
        'MediScanAI Biometric Node (ESP32-C3 BLE)';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isConnected
                  ? const Color(0xFFE0F2F1)
                  : Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isConnected ? Icons.bluetooth_connected : Icons.bluetooth,
              color: isConnected
                  ? const Color(0xFF004D40)
                  : Colors.grey.shade500,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  deviceTitle,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1B2E2B),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  isConnected
                      ? (isUrdu
                            ? 'وائرلیس BLE بائیو میٹرک فعال ہے'
                            : 'Connected via Wireless BLE')
                      : (isUrdu
                            ? 'کوئی BLE ڈیوائس منسلک نہیں'
                            : 'Scan & Connect Biometric Node via BLE'),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isConnected
                        ? const Color(0xFF00695C)
                        : Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (isConnected)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: Colors.red.shade700,
                side: BorderSide(color: Colors.red.shade200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
              ),
              onPressed: () {
                context.read<IotVitalsBloc>().add(const DisconnectBleDevice());
              },
              child: const Text('Disconnect', style: TextStyle(fontSize: 11)),
            )
          else
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF004D40),
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
              ),
              onPressed: () => _showDeviceSelector(context, state),
              icon: const Icon(Icons.bluetooth_searching, size: 14),
              label: Text(
                isUrdu ? 'تلاش کریں' : 'Scan BLE',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildClinicalAdvisoryCard(
    IotVitalsState state,
    IotTelemetryEntity telemetry,
    bool isUrdu,
  ) {
    final bool hasFinger = telemetry.finger;
    final bool isCritical = telemetry.isCritical;
    final bool hasLocked = state.hasLockedSnapshot;
    final locked = state.lockedSnapshot;

    Color cardBg = const Color(0xFFE8F5E9);
    Color borderColor = const Color(0xFFA5D6A7);
    Color iconColor = const Color(0xFF2E7D32);
    Color titleColor = const Color(0xFF1B5E20);
    Color descColor = const Color(0xFF33691E);
    IconData icon = Icons.check_circle_outline;
    String title = 'Vitals Within Normal Physiological Baseline';
    String description =
        'Heart rate, SpO₂ saturation, and peripheral body temperature are stable with normal hemodynamics.';

    if (!hasFinger && hasLocked) {
      cardBg = const Color(0xFFE8F5E9);
      borderColor = const Color(0xFF81C784);
      iconColor = const Color(0xFF2E7D32);
      titleColor = const Color(0xFF1B5E20);
      descColor = const Color(0xFF2E7D32);
      icon = Icons.lock_clock;
      title = 'Session Captured & Locked';
      description =
          'Clinical vitals securely frozen at ${locked!.formattedCaptureTime} (${locked.heartRate} BPM, ${locked.spo2}% SpO₂, ${locked.temperature.toStringAsFixed(1)}°C). Ready to attach to clinical record.';
    } else if (!hasFinger) {
      cardBg = const Color(0xFFE0F2F1);
      borderColor = const Color(0xFF80CBC4);
      iconColor = const Color(0xFF00695C);
      titleColor = const Color(0xFF004D40);
      descColor = const Color(0xFF004D40).withValues(alpha: 0.85);
      icon = Icons.info_outline;
      title = 'Biometric Scanner Standby';
      description = 'Place finger gently on the biometric scanner. Real-time telemetry evaluates vitals every 500ms.';
    } else if (isCritical) {
      cardBg = const Color(0xFFFFEBEE);
      borderColor = const Color(0xFFEF9A9A);
      iconColor = const Color(0xFFC62828);
      titleColor = const Color(0xFFB71C1C);
      descColor = const Color(0xFFC62828);
      icon = Icons.warning_amber_rounded;
      title = 'Clinical Vitals Advisory Warning';

      final issues = <String>[];
      if (telemetry.isHypoxic)
        issues.add('Low Blood Oxygen (${telemetry.spo2}%)');
      if (telemetry.isTachycardic)
        issues.add('Elevated Heart Rate (${telemetry.bpm} BPM)');
      if (telemetry.isBradycardic)
        issues.add('Low Heart Rate (${telemetry.bpm} BPM)');
      if (telemetry.isFebrile)
        issues.add('Elevated Temperature (${telemetry.temp}°C)');
      if (telemetry.isPeripheralHypothermia)
        issues.add(
          'Severe Peripheral Cold / Hypothermia (${telemetry.temp}°C)',
        );
      description =
          'Detected abnormalities: ${issues.join(", ")}. Immediate medical attention recommended.';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: descColor,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
