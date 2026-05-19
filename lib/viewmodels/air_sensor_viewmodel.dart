import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../repositories/smart_home_repository.dart';
import '../utils/ui_state.dart';

class AirSensorViewModel extends ChangeNotifier {
  final SmartHomeRepository _repository = SmartHomeRepository();

  final String nodeId;
  AirSensorViewModel({required this.nodeId});

  UiState<AirSensorState> _state = UiState.loading();
  UiState<AirSensorState> get state => _state;

  bool _useFahrenheit = false;
  bool get useFahrenheit => _useFahrenheit;

  void toggleTemperatureUnit() {
    _useFahrenheit = !_useFahrenheit;
    notifyListeners();
  }

  Future<void> load() async {
    _state = UiState.loading();
    notifyListeners();
    try {
      final sensorState = await _repository.getAirSensorState(nodeId);
      if (sensorState != null) {
        _state = UiState.success(sensorState);
      } else {
        _state = UiState.error('Could not load air sensor');
      }
    } catch (e) {
      _state = UiState.error(e.toString());
    }
    notifyListeners();
  }
}
