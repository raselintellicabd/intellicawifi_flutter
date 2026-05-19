import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../utils/ui_state.dart';
import '../viewmodels/air_sensor_viewmodel.dart';
import '../viewmodels/smart_home_viewmodel.dart';

class AirSensorControlScreen extends StatelessWidget {
  final SmartDevice device;

  const AirSensorControlScreen({super.key, required this.device});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AirSensorViewModel(nodeId: device.nodeId),
      child: _AirSensorControlBody(device: device),
    );
  }
}

class _AirSensorControlBody extends StatefulWidget {
  final SmartDevice device;

  const _AirSensorControlBody({required this.device});

  @override
  State<_AirSensorControlBody> createState() => _AirSensorControlBodyState();
}

class _AirSensorControlBodyState extends State<_AirSensorControlBody> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AirSensorViewModel>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Consumer<AirSensorViewModel>(
      builder: (context, vm, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(widget.device.label),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              TextButton(
                onPressed: vm.toggleTemperatureUnit,
                child: Text(
                  vm.useFahrenheit ? '°F' : '°C',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _confirmRemove(context),
              ),
            ],
          ),
          body: _buildBody(context, vm, primary),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, AirSensorViewModel vm, Color primary) {
    if (vm.state.status == UiStatus.loading && vm.state.data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.state.status == UiStatus.error) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Error: ${vm.state.message}', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => vm.load(),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final sensor = vm.state.data!;
    final tempDisplay = _formatTemperature(sensor, vm.useFahrenheit);
    final unit = vm.useFahrenheit ? '°F' : '°C';

    return RefreshIndicator(
      onRefresh: vm.load,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Node ID: ${widget.device.nodeId}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            Text(
              'Driver: ${widget.device.driver.isEmpty ? "N/A" : widget.device.driver}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 28),
            Center(
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: primary.withValues(alpha: 0.35),
                    width: 6,
                  ),
                  color: primary.withValues(alpha: 0.08),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Temperature',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.grey.shade700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tempDisplay,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                    ),
                    Text(
                      unit,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            _MetricRow(
              label: 'Relative humidity',
              value: _formatPercent(sensor.relativeHumidityPercent),
              icon: Icons.water_drop_outlined,
            ),
            const SizedBox(height: 12),
            _MetricRow(
              label: 'PM2.5',
              value: _formatConcentration(sensor.pm25Concentration),
              icon: Icons.blur_on,
            ),
            const SizedBox(height: 12),
            _MetricRow(
              label: 'PM10',
              value: _formatConcentration(sensor.pm10Concentration),
              icon: Icons.blur_circular_outlined,
            ),
          ],
        ),
      ),
    );
  }

  String _formatTemperature(AirSensorState sensor, bool useFahrenheit) {
    final value = useFahrenheit ? sensor.temperatureF : sensor.temperatureC;
    if (value == null) return '—';
    return value.toStringAsFixed(1);
  }

  String _formatPercent(double? value) {
    if (value == null) return '—';
    return '${value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 1)} %';
  }

  String _formatConcentration(double? value) {
    if (value == null) return '—';
    return value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 1);
  }

  void _confirmRemove(BuildContext context) {
    final vm = context.read<SmartHomeViewModel>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove device'),
        content: const Text('Remove this device from your smart home?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              vm.removeMatterDevice(widget.device.nodeId);
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetricRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.primary, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
