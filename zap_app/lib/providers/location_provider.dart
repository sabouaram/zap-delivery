import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../services/location_service.dart';
import '../models/api_response.dart';
import '../models/address.dart';

class LocationProvider with ChangeNotifier {
  final LocationService _locationService = LocationService();

  bool _isLoading = false;
  String? _error;
  Position? _currentPosition;
  String _currentAddress = '';
  Address? _selectedAddress;

  bool get isLoading => _isLoading;
  String? get error => _error;
  Position? get currentPosition => _currentPosition;
  String get currentAddress => _currentAddress;
  Address? get selectedAddress => _selectedAddress;

  double? get latitude => _currentPosition?.latitude;
  double? get longitude => _currentPosition?.longitude;

  Future<bool> getCurrentLocation() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final position = await _locationService.getCurrentLocation();

      if (position != null) {
        _currentPosition = position;
        _currentAddress = await _locationService.getAddressFromCoordinates(
          position.latitude,
          position.longitude,
        );
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = 'Unable to get location. Please enable location services.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (_) {
      _error =
          'Unable to get location. Please check your internet or enable location services.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<ApiResponse<String>> updateLocationOnBackend() async {
    if (_currentPosition == null) {
      return ApiResponse.error('No location available');
    }

    _isLoading = true;
    notifyListeners();

    try {
      final response = await _locationService.updateLocationOnBackend(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
      );

      if (!response.success) {
        _error =
            'Unable to update your location. Please check your internet connection.';
        return ApiResponse.error(_error!);
      }

      _error = null;
      return response;
    } catch (_) {
      _error =
          'Unable to update your location. Please check your internet connection.';
      return ApiResponse.error(_error!);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setManualLocation(double latitude, double longitude) async {
    _currentPosition = Position(
      latitude: latitude,
      longitude: longitude,
      timestamp: DateTime.now(),
      accuracy: 0,
      altitude: 0,
      heading: 0,
      speed: 0,
      speedAccuracy: 0,
      altitudeAccuracy: 0,
      headingAccuracy: 0,
    );

    _currentAddress = await _locationService.getAddressFromCoordinates(
      latitude,
      longitude,
    );

    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<bool> setLocationFromAddress(Address address) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      setManualLocation(address.latitude, address.longitude);
      _selectedAddress = address;

      final response = await _locationService.updateLocationOnBackend(
        address.latitude,
        address.longitude,
      );

      if (response.success) {
        _error = null;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = response.error ?? 'Failed to update location';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Error setting location from address: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void selectAddress(Address address) {
    _selectedAddress = address;
    setManualLocation(address.latitude, address.longitude);
  }

  void clearSelectedAddress() {
    _selectedAddress = null;
  }
}
