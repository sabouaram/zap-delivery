import 'package:flutter/foundation.dart';
import '../models/address.dart';
import '../services/api_service.dart';
import '../providers/location_provider.dart';

class AddressProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();

  bool _isLoading = false;
  String? _error;
  List<Address> _addresses = [];
  int? _selectedAddressId;

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Address> get addresses => _addresses;
  int? get selectedAddressId => _selectedAddressId;
  static const int maxAddresses = 3;
  bool get canAddAddress => _addresses.length < maxAddresses;
  int get remainingSlots => maxAddresses - _addresses.length;

  Future<void> fetchAddresses() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final res = await _apiService.getAddresses();
    if (res.success && res.data != null) {
      _addresses.clear();
      final newAddresses = (res.data as List)
          .map((j) => Address.fromJson(j as Map<String, dynamic>))
          .toList();
      _addresses = newAddresses;
    } else {
      _error = res.error ?? 'Failed to fetch addresses';
      _addresses.clear();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<int?> createAddress({
    required String label,
    required String address,
    required double latitude,
    required double longitude,
    bool isPrimary = false,
  }) async {
    if (_addresses.length >= maxAddresses) {
      _error = 'You can only save up to $maxAddresses addresses.';
      notifyListeners();
      return null;
    }

    final res = await _apiService.createAddress(
      label: label,
      address: address,
      latitude: latitude,
      longitude: longitude,
      isPrimary: isPrimary,
    );

    if (res.success && res.data != null) {
      final id = res.data?['id'];
      if (id != null) {
        final newAddr = Address(
          id: id as int,
          accountId: 0,
          label: label,
          address: address,
          latitude: latitude,
          longitude: longitude,
          isPrimary: isPrimary,
          createdAt: DateTime.now().toIso8601String(),
        );
        _addresses.add(newAddr);
        notifyListeners();
        return id;
      }
    }

    _error = res.error;
    notifyListeners();
    return null;
  }

  Future<bool> deleteAddress(int id) async {
    final res = await _apiService.deleteAddress(id);
    if (res.success) {
      await fetchAddresses();
      return true;
    }

    _error = res.error;
    notifyListeners();
    return false;
  }

  void selectAddress(int id, LocationProvider locationProvider) {
    final addr = _addresses.firstWhere(
      (a) => a.id == id,
      orElse: () => _addresses.isNotEmpty
          ? _addresses.first
          : throw Exception('no addresses'),
    );
    _selectedAddressId = addr.id;
    locationProvider.selectAddress(addr);
    notifyListeners();
  }

  Future<bool> selectAndUpdateLocation(
    int id,
    LocationProvider locationProvider,
  ) async {
    final addr = _addresses.firstWhere(
      (a) => a.id == id,
      orElse: () => throw Exception('no addresses'),
    );
    _selectedAddressId = addr.id;
    final success = await locationProvider.setLocationFromAddress(addr);
    notifyListeners();
    return success;
  }
}
