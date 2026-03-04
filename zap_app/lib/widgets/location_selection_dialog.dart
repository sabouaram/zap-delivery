import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'dart:async';
import '../providers/address_provider.dart';
import '../providers/location_provider.dart';
import '../providers/restaurant_provider.dart';
import '../utils/colors.dart';
import '../utils/helpers.dart';

class LocationSelectionDialog extends StatefulWidget {
  const LocationSelectionDialog({Key? key}) : super(key: key);

  @override
  State<LocationSelectionDialog> createState() =>
      _LocationSelectionDialogState();
}

class _LocationSelectionDialogState extends State<LocationSelectionDialog>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoadingAddresses = false;
  GoogleMapController? _mapController;
  late LatLng _currentMapPosition;
  bool _isInitializingLocation = false;
  bool _isLocatingMe = false;
  Timer? _locationUpdateTimer;
  bool _isUpdatingBackend = false;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    final locationProvider = Provider.of<LocationProvider>(
      context,
      listen: false,
    );
    _currentMapPosition = LatLng(
      locationProvider.latitude ?? 0,
      locationProvider.longitude ?? 0,
    );

    _initializeLocation();
    _loadAddresses();
  }

  Future<void> _initializeLocation() async {
    final locationProvider = Provider.of<LocationProvider>(
      context,
      listen: false,
    );

    if (locationProvider.latitude == null ||
        locationProvider.longitude == null ||
        (locationProvider.latitude == 0 && locationProvider.longitude == 0)) {
      _isInitializingLocation = true;

      try {
        final success = await locationProvider.getCurrentLocation();
        if (success && mounted) {
          final newLat = locationProvider.latitude;
          final newLng = locationProvider.longitude;

          if (newLat != null && newLng != null) {
            setState(() {
              _currentMapPosition = LatLng(newLat, newLng);
              _isInitializingLocation = false;
            });

            if (_mapController != null && mounted) {
              await _mapController!.animateCamera(
                CameraUpdate.newCameraPosition(
                  CameraPosition(target: LatLng(newLat, newLng), zoom: 16),
                ),
              );
            }
          } else {
            if (mounted) {
              setState(() => _isInitializingLocation = false);
            }
          }
        } else {
          if (mounted) {
            setState(() => _isInitializingLocation = false);
          }
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isInitializingLocation = false);
        }
      }
    }
  }

  void _loadAddresses() async {
    setState(() => _isLoadingAddresses = true);
    final addressProvider = Provider.of<AddressProvider>(
      context,
      listen: false,
    );
    await addressProvider.fetchAddresses();
    setState(() => _isLoadingAddresses = false);
  }

  void _updateBackendLocationDebounced() {
    _locationUpdateTimer?.cancel();

    _locationUpdateTimer = Timer(const Duration(milliseconds: 800), () async {
      if (!mounted || _isUpdatingBackend) return;

      final locationProvider = Provider.of<LocationProvider>(
        context,
        listen: false,
      );

      setState(() => _isUpdatingBackend = true);

      try {
        await locationProvider.updateLocationOnBackend();

        final restaurantProvider = Provider.of<RestaurantProvider>(
          context,
          listen: false,
        );
        try {
          await restaurantProvider.fetchNearbyRestaurants();
        } catch (_) {}

        if (mounted) {
          setState(() => _isUpdatingBackend = false);
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isUpdatingBackend = false);
          Helpers.showSnackBar(
            context,
            'Failed to update location on backend',
            isError: true,
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _mapController?.dispose();
    _locationUpdateTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.all(20),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Select Delivery Location',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
              ),

              TabBar(
                controller: _tabController,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                indicatorColor: AppColors.primary,
                tabs: const [
                  Tab(text: 'Saved Addresses'),
                  Tab(text: 'Current Location'),
                ],
              ),

              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildSavedAddressesTab(),
                    _buildCurrentLocationTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSavedAddressesTab() {
    return Consumer<AddressProvider>(
      builder: (context, addressProvider, _) {
        if (_isLoadingAddresses) {
          return const Center(child: CircularProgressIndicator());
        }

        if (addressProvider.addresses.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.location_off_outlined,
                    size: 60,
                    color: AppColors.textHint,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No saved addresses',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Save a location to quickly reuse it',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: addressProvider.addresses.length,
          separatorBuilder: (_, __) => const Divider(),
          itemBuilder: (context, index) {
            final address = addressProvider.addresses[index];

            return Consumer<LocationProvider>(
              builder: (context, locationProvider, _) {
                final isSelected =
                    locationProvider.selectedAddress?.id == address.id;

                final canDelete = !isSelected;

                return ListTile(
                  key: ValueKey(address.id),
                  leading: Icon(
                    Icons.location_on_outlined,
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                  title: Text(
                    address.label.isNotEmpty ? address.label : 'Address',
                    style: TextStyle(
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    address.address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isSelected)
                        const Icon(
                          Icons.check_circle,
                          color: AppColors.primary,
                        ),

                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        color: canDelete
                            ? Colors.redAccent
                            : AppColors.textHint,
                        tooltip: canDelete
                            ? 'Delete address'
                            : 'Selected address cannot be deleted',
                        onPressed: canDelete
                            ? () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (_) => AlertDialog(
                                    title: const Text('Delete address'),
                                    content: const Text(
                                      'Are you sure you want to delete this address?',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, false),
                                        child: const Text('Cancel'),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, true),
                                        child: const Text(
                                          'Delete',
                                          style: TextStyle(color: Colors.red),
                                        ),
                                      ),
                                    ],
                                  ),
                                );

                                if (confirm != true) return;

                                final success = await addressProvider
                                    .deleteAddress(address.id);

                                if (!mounted) return;

                                Helpers.showSnackBar(
                                  Navigator.of(context).overlay!.context,
                                  success
                                      ? 'Address deleted'
                                      : 'Failed to delete address',
                                  isError: !success,
                                );
                              }
                            : null,
                      ),
                    ],
                  ),
                  onTap: () async {
                    final success = await addressProvider
                        .selectAndUpdateLocation(address.id, locationProvider);

                    if (!mounted) return;

                    if (success) {
                      final restaurantProvider =
                          Provider.of<RestaurantProvider>(
                            context,
                            listen: false,
                          );
                      try {
                        await restaurantProvider.fetchNearbyRestaurants();
                      } catch (_) {}

                      Helpers.showSnackBar(
                        context,
                        'Location updated to ${address.label}',
                      );
                      Navigator.pop(context, true);
                    } else {
                      Helpers.showSnackBar(
                        context,
                        'Failed to update location',
                        isError: true,
                      );
                    }
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildCurrentLocationTab() {
    final locationProvider = Provider.of<LocationProvider>(context);

    if (_isInitializingLocation) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(
              'Getting your current location...',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    if (locationProvider.currentPosition == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.location_off_outlined,
                size: 60,
                color: AppColors.textHint,
              ),
              const SizedBox(height: 16),
              const Text(
                'Enable location services',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  final success = await locationProvider.getCurrentLocation();
                  if (mounted) {
                    if (!success) {
                      Helpers.showSnackBar(
                        context,
                        'Unable to get location. Please enable location services.',
                        isError: true,
                      );
                    } else {
                      setState(() {});
                    }
                  }
                },
                child: const Text('Get My Location'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              Stack(
                children: [
                  AbsorbPointer(
                    absorbing: _isUpdatingBackend,
                    child: GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: _isInitializingLocation
                            ? const LatLng(40.7128, -74.0060)
                            : LatLng(
                                locationProvider.latitude ?? 40.7128,
                                locationProvider.longitude ?? -74.0060,
                              ),
                        zoom: 15,
                      ),
                      myLocationEnabled: true,
                      myLocationButtonEnabled: true,
                      onMapCreated: (controller) {
                        _mapController = controller;
                        if (!_isInitializingLocation &&
                            locationProvider.latitude != null &&
                            locationProvider.longitude != null &&
                            _currentMapPosition.latitude != 0 &&
                            _currentMapPosition.longitude != 0) {
                          controller.animateCamera(
                            CameraUpdate.newCameraPosition(
                              CameraPosition(
                                target: _currentMapPosition,
                                zoom: 16,
                              ),
                            ),
                          );
                        }
                      },
                      onCameraMove: (CameraPosition position) {
                        _currentMapPosition = position.target;
                        if (!_isDragging) setState(() => _isDragging = true);
                      },
                      onCameraIdle: () {
                        if (_isDragging) setState(() => _isDragging = false);
                        locationProvider.setManualLocation(
                          _currentMapPosition.latitude,
                          _currentMapPosition.longitude,
                        );
                        _updateBackendLocationDebounced();
                      },
                      onTap: (LatLng tappedPoint) {
                        _currentMapPosition = tappedPoint;
                        if (_mapController != null) {
                          _mapController!.animateCamera(
                            CameraUpdate.newCameraPosition(
                              CameraPosition(target: tappedPoint, zoom: 16),
                            ),
                          );
                        }
                      },
                      padding: const EdgeInsets.only(bottom: 120),
                      zoomGesturesEnabled: true,
                      scrollGesturesEnabled: true,
                      rotateGesturesEnabled: true,
                      tiltGesturesEnabled: true,
                    ),
                  ),
                  if (_isUpdatingBackend)
                    const Center(child: CircularProgressIndicator()),
                ],
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                bottom: 0,
                child: Align(
                  alignment: Alignment.center,
                  child: IgnorePointer(
                    child: AnimatedSlide(
                      offset: _isDragging
                          ? const Offset(0, -0.3)
                          : Offset.zero,
                      duration: const Duration(milliseconds: 120),
                      curve: Curves.easeOut,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 50,
                            color: AppColors.primary,
                            shadows: const [
                              Shadow(
                                color: Colors.black26,
                                blurRadius: 8,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          AnimatedOpacity(
                            opacity: _isDragging ? 0.5 : 0.8,
                            duration: const Duration(milliseconds: 120),
                            child: Container(
                              width: 14,
                              height: 6,
                              decoration: BoxDecoration(
                                color: Colors.black38,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom:
                    MediaQuery.of(context).viewInsets.bottom +
                    MediaQuery.of(context).size.height * 0.13,
                left: 0,
                right: 0,
                child: Align(
                  alignment: Alignment.center,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Text(
                        _isDragging
                            ? 'Release to set location'
                            : 'Drag map to select location',
                        key: ValueKey(_isDragging),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Current Location',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 4),
              Text(
                locationProvider.currentAddress,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  icon: _isLocatingMe
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location),
                  onPressed: _isLocatingMe
                      ? null
                      : () async {
                          setState(() => _isLocatingMe = true);
                          final success = await locationProvider
                              .getCurrentLocation();
                          if (mounted) {
                            if (success) {
                              Helpers.showLoadingDialog(context);
                              try {
                                await locationProvider
                                    .updateLocationOnBackend();
                                final restaurantProvider =
                                    Provider.of<RestaurantProvider>(
                                      context,
                                      listen: false,
                                    );
                                try {
                                  await restaurantProvider
                                      .fetchNearbyRestaurants();
                                } catch (_) {}
                                if (mounted) {
                                  Helpers.hideLoadingDialog(context);
                                  setState(() {
                                    _currentMapPosition = LatLng(
                                      locationProvider.latitude!,
                                      locationProvider.longitude!,
                                    );
                                  });
                                  if (_mapController != null) {
                                    await _mapController!.animateCamera(
                                      CameraUpdate.newCameraPosition(
                                        CameraPosition(
                                          target: LatLng(
                                            locationProvider.latitude!,
                                            locationProvider.longitude!,
                                          ),
                                          zoom: 16,
                                        ),
                                      ),
                                    );
                                  }
                                  Helpers.showSnackBar(
                                    context,
                                    'Location set to current position',
                                  );
                                }
                              } catch (e) {
                                if (mounted) {
                                  Helpers.hideLoadingDialog(context);
                                  Helpers.showSnackBar(
                                    context,
                                    'Failed to update location: \\${e.toString()}',
                                    isError: true,
                                  );
                                }
                              }
                            } else {
                              Helpers.showSnackBar(
                                context,
                                'Unable to get location. Please enable location services.',
                                isError: true,
                              );
                            }
                            setState(() => _isLocatingMe = false);
                          }
                        },
                  label: _isLocatingMe
                      ? const Text('Locating...')
                      : const Text('Locate Me'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.bookmark_outline),
                  onPressed: () =>
                      _showSaveLocationDialog(context, locationProvider),
                  label: const Text('Save This Location'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showSaveLocationDialog(
    BuildContext context,
    LocationProvider locationProvider,
  ) {
    final labelCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (saveDialogContext) => AlertDialog(
        title: const Text('Save This Location'),
        content: TextField(
          controller: labelCtrl,
          decoration: InputDecoration(
            hintText: 'e.g., Home, Work, Apartment',
            prefixIcon: const Icon(Icons.label_outline),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(saveDialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final label = labelCtrl.text.trim();
              if (label.isEmpty) {
                Helpers.showSnackBar(
                  saveDialogContext,
                  'Please enter a label',
                  isError: true,
                );
                return;
              }

              final addressProvider = Provider.of<AddressProvider>(
                saveDialogContext,
                listen: false,
              );
              final restaurantProvider = Provider.of<RestaurantProvider>(
                saveDialogContext,
                listen: false,
              );

              if (!addressProvider.canAddAddress) {
                Helpers.showSnackBar(
                  context,
                  'You can only save up to 3 addresses. Delete one to add a new address.',
                  isError: true,
                );
                return;
              }

              final newAddressId = await addressProvider.createAddress(
                label: label,
                address: locationProvider.currentAddress,
                latitude: locationProvider.latitude!,
                longitude: locationProvider.longitude!,
              );

              if (mounted) {
                Navigator.pop(saveDialogContext);

                if (newAddressId != null) {
                  final selectSuccess = await addressProvider
                      .selectAndUpdateLocation(newAddressId, locationProvider);

                  if (selectSuccess) {
                    try {
                      await restaurantProvider.fetchNearbyRestaurants();
                    } catch (_) {}

                    Helpers.showSnackBar(
                      context,
                      'Location saved and set as delivery address',
                    );
                    if (mounted) {
                      Navigator.pop(context, true);
                    }
                  } else {
                    Helpers.showSnackBar(
                      context,
                      'Location saved but failed to set as delivery address',
                      isError: true,
                    );
                  }
                } else {
                  Helpers.showSnackBar(
                    context,
                    'Failed to save location',
                    isError: true,
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
