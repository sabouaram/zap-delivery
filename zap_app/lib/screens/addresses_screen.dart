import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:zap_app/utils/colors.dart';
import '../../providers/address_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/restaurant_provider.dart';
import '../../utils/helpers.dart';

class AddressesScreen extends StatefulWidget {
  const AddressesScreen({super.key});

  @override
  State<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends State<AddressesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AddressProvider>(context, listen: false).fetchAddresses();
    });
  }

  Future<void> _openMapPicker() async {
    final locationProvider = Provider.of<LocationProvider>(
      context,
      listen: false,
    );
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _AddAddressPicker(
          initialLat: locationProvider.latitude,
          initialLng: locationProvider.longitude,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Delivery Addresses'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 1,
      ),
      body: Consumer<AddressProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.addresses.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.location_off_outlined,
                      size: 80,
                      color: AppColors.textHint,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No saved addresses',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Add your first address to get started',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: _openMapPicker,
                      icon: const Icon(Icons.add_location_alt_outlined),
                      label: const Text('Add Address'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: provider.addresses.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final a = provider.addresses[i];
              final locationProvider = Provider.of<LocationProvider>(
                context,
                listen: false,
              );
              final isSelected = locationProvider.selectedAddress?.id == a.id;

              return Container(
                decoration: BoxDecoration(
                  color: isSelected
                      // ignore: deprecated_member_use
                      ? AppColors.primary.withOpacity(0.05)
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: Icon(
                    Icons.location_on_outlined,
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          a.label.isNotEmpty ? a.label : 'Address',
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w600,
                            fontSize: 14,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      a.address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      switch (value) {
                        case 'select':
                          final success = await provider
                              .selectAndUpdateLocation(a.id, locationProvider);
                          if (mounted) {
                            if (success) {
                              final restaurantProvider =
                                  Provider.of<RestaurantProvider>(
                                    // ignore: use_build_context_synchronously
                                    context,
                                    listen: false,
                                  );
                              try {
                                await restaurantProvider
                                    .fetchNearbyRestaurants();
                              } catch (_) {}

                              // ignore: use_build_context_synchronously
                              Helpers.showSnackBar(context, 'Location updated');
                            } else {
                              Helpers.showSnackBar(
                                // ignore: use_build_context_synchronously
                                context,
                                'Failed to update location',
                                isError: true,
                              );
                            }
                          }
                          break;
                        case 'delete':
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('Delete Address'),
                              content: const Text(
                                'Are you sure you want to delete this address?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.error,
                                  ),
                                  child: const Text(
                                    'Delete',
                                    style: TextStyle(color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true) {
                            final ok = await provider.deleteAddress(a.id);
                            if (mounted) {
                              if (ok) {
                                Helpers.showSnackBar(
                                  // ignore: use_build_context_synchronously
                                  context,
                                  'Address deleted',
                                );
                              }
                            }
                          }
                          break;
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'select',
                        child: Row(
                          children: [
                            Icon(Icons.location_on_outlined),
                            SizedBox(width: 8),
                            Text('Use this location'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline),
                            SizedBox(width: 8),
                            Text('Delete'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openMapPicker,
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _AddAddressPicker extends StatefulWidget {
  final double? initialLat;
  final double? initialLng;

  const _AddAddressPicker({this.initialLat, this.initialLng});

  @override
  State<_AddAddressPicker> createState() => _AddAddressPickerState();
}

class _AddAddressPickerState extends State<_AddAddressPicker>
    with SingleTickerProviderStateMixin {
  final _labelCtrl = TextEditingController();
  GoogleMapController? _mapController;

  late LatLng _pickedLatLng;
  String _pickedAddress = '';
  bool _isDragging = false;
  bool _isLoadingAddress = false;
  bool _isSaving = false;
  double _currentZoom = 16.0;

  late AnimationController _pinCtrl;
  late Animation<double> _pinAnim;

  Timer? _nudgeTimer;
  Timer? _zoomTimer;

  static const _defaultLatLng = LatLng(33.8938, 35.5018);

  @override
  void initState() {
    super.initState();
    _pinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      reverseDuration: const Duration(milliseconds: 350),
    );
    _pinAnim = CurvedAnimation(
      parent: _pinCtrl,
      curve: Curves.easeOut,
      reverseCurve: Curves.elasticOut,
    );
    _pickedLatLng = (widget.initialLat != null && widget.initialLng != null)
        ? LatLng(widget.initialLat!, widget.initialLng!)
        : _defaultLatLng;
    _reverseGeocode();
  }

  @override
  void dispose() {
    _nudgeTimer?.cancel();
    _zoomTimer?.cancel();
    _pinCtrl.dispose();
    _labelCtrl.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _reverseGeocode() async {
    if (!mounted) return;
    setState(() => _isLoadingAddress = true);
    try {
      final placemarks = await placemarkFromCoordinates(
        _pickedLatLng.latitude,
        _pickedLatLng.longitude,
      );
      if (mounted) {
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          final parts = [
            p.street,
            p.subLocality,
            p.locality,
            p.country,
          ].where((e) => e != null && e.isNotEmpty).toList();
          setState(() {
            _pickedAddress = parts.join(', ');
            _isLoadingAddress = false;
          });
        } else {
          setState(() {
            _pickedAddress =
                '${_pickedLatLng.latitude.toStringAsFixed(5)}, '
                '${_pickedLatLng.longitude.toStringAsFixed(5)}';
            _isLoadingAddress = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _pickedAddress =
              '${_pickedLatLng.latitude.toStringAsFixed(5)}, '
              '${_pickedLatLng.longitude.toStringAsFixed(5)}';
          _isLoadingAddress = false;
        });
      }
    }
  }

  Future<void> _locateMe() async {
    final locationProvider = Provider.of<LocationProvider>(
      context,
      listen: false,
    );
    final success = await locationProvider.getCurrentLocation();
    if (!mounted) return;
    if (success &&
        locationProvider.latitude != null &&
        locationProvider.longitude != null) {
      final target = LatLng(
        locationProvider.latitude!,
        locationProvider.longitude!,
      );
      setState(() => _pickedLatLng = target);
      await _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: target, zoom: 16),
        ),
      );
    } else {
      Helpers.showSnackBar(context, 'Unable to get location', isError: true);
    }
  }

  Future<void> _save() async {
    final label = _labelCtrl.text.trim();
    if (label.isEmpty) {
      Helpers.showSnackBar(context, 'Please enter a label', isError: true);
      return;
    }
    if (_pickedAddress.isEmpty || _isLoadingAddress) {
      Helpers.showSnackBar(
        context,
        'Please wait for address to load',
        isError: true,
      );
      return;
    }

    setState(() => _isSaving = true);
    if (!mounted) return;

    final ok = await Provider.of<AddressProvider>(context, listen: false)
        .createAddress(
          label: label,
          address: _pickedAddress,
          latitude: _pickedLatLng.latitude,
          longitude: _pickedLatLng.longitude,
        );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (ok != null) {
      Helpers.showSnackBar(context, 'Address saved');
      Navigator.pop(context, true);
    } else {
      Helpers.showSnackBar(context, 'Failed to save address', isError: true);
    }
  }

  void _zoom(double delta) =>
      _mapController?.animateCamera(CameraUpdate.zoomBy(delta));

  void _startZoom(double delta) {
    HapticFeedback.selectionClick();
    _zoom(delta);
    _zoomTimer?.cancel();
    _zoomTimer = Timer(const Duration(milliseconds: 380), () {
      _zoomTimer = Timer.periodic(const Duration(milliseconds: 220), (_) {
        _zoom(delta);
      });
    });
  }

  void _stopZoom() {
    _zoomTimer?.cancel();
    _zoomTimer = null;
  }

  void _doNudge(double dlat, double dlng) {
    final zoomInt = _currentZoom.round().clamp(8, 22);
    final step = 0.00002 / (1 << (zoomInt - 14).clamp(0, 8));
    final target = LatLng(
      _pickedLatLng.latitude + dlat * step,
      _pickedLatLng.longitude + dlng * step,
    );
    _mapController?.moveCamera(CameraUpdate.newLatLng(target));
  }

  void _startNudge(double dlat, double dlng) {
    HapticFeedback.selectionClick();
    _doNudge(dlat, dlng);
    _nudgeTimer?.cancel();
    _nudgeTimer = Timer(const Duration(milliseconds: 380), () {
      _nudgeTimer = Timer.periodic(const Duration(milliseconds: 85), (_) {
        _doNudge(dlat, dlng);
      });
    });
  }

  void _stopNudge() {
    _nudgeTimer?.cancel();
    _nudgeTimer = null;
  }

  Widget _buildZoomControls() {
    Widget btn(IconData icon, double delta) => Listener(
      onPointerDown: (_) => _startZoom(delta),
      onPointerUp: (_) => _stopZoom(),
      onPointerCancel: (_) => _stopZoom(),
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 4,
        shadowColor: Colors.black26,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {},
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 22, color: Colors.black87),
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.add, 1),
          const SizedBox(height: 6),
          btn(Icons.remove, -1),
        ],
      ),
    );
  }

  Widget _buildDPad() {
    Widget btn(IconData icon, double dlat, double dlng) => Listener(
      onPointerDown: (_) => _startNudge(dlat, dlng),
      onPointerUp: (_) => _stopNudge(),
      onPointerCancel: (_) => _stopNudge(),
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 4,
        shadowColor: Colors.black26,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {},
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 24, color: Colors.black87),
          ),
        ),
      ),
    );

    const center = SizedBox(
      width: 44,
      height: 44,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white54,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.location_searching, size: 17, color: Colors.black38),
      ),
    );

    const gap = 6.0;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.keyboard_arrow_up, 1, 0),
          SizedBox(height: gap),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              btn(Icons.keyboard_arrow_left, 0, -1),
              const SizedBox(width: gap),
              center,
              const SizedBox(width: gap),
              btn(Icons.keyboard_arrow_right, 0, 1),
            ],
          ),
          SizedBox(height: gap),
          btn(Icons.keyboard_arrow_down, -1, 0),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Pick Location'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 1,
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            tooltip: 'Use my location',
            onPressed: _locateMe,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _pickedLatLng,
                    zoom: 16,
                  ),
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  onMapCreated: (c) => _mapController = c,
                  onCameraMove: (position) {
                    setState(() {
                      _pickedLatLng = position.target;
                      _currentZoom = position.zoom;
                      _isDragging = true;
                    });
                    _pinCtrl.forward();
                  },
                  onCameraIdle: () {
                    setState(() => _isDragging = false);
                    _pinCtrl.reverse();
                    _reverseGeocode();
                  },
                ),
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _pinAnim,
                    builder: (_, _) => CustomPaint(
                      painter: _CrosshairPainter(
                        _pinAnim.value.clamp(0.0, 1.0),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
                Center(
                  child: AnimatedBuilder(
                    animation: _pinAnim,
                    builder: (_, _) {
                      final t = _pinAnim.value.clamp(0.0, 1.0);
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Transform.translate(
                            offset: Offset(0, -t * 20),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.3 + t * 0.25,
                                    ),
                                    blurRadius: 6 + t * 12,
                                    spreadRadius: t * 3,
                                    offset: Offset(0, 4 + t * 6),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.location_pin,
                                size: 52,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          Transform.scale(
                            scale: 1.0 - t * 0.65,
                            child: Opacity(
                              opacity: 1.0 - t * 0.7,
                              child: Container(
                                width: 14,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.28),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: _isDragging ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 150),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${_pickedLatLng.latitude.toStringAsFixed(6)}'
                            ',  ${_pickedLatLng.longitude.toStringAsFixed(6)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(right: 12, bottom: 16, child: _buildZoomControls()),
                Positioned(left: 12, bottom: 16, child: _buildDPad()),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            decoration: BoxDecoration(
              color: AppColors.surface,
              boxShadow: [
                BoxShadow(
                  // ignore: deprecated_member_use
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.location_pin,
                      size: 18,
                      color: _isDragging
                          ? AppColors.textHint
                          : AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: _isDragging
                            ? const Text(
                                'Drag the pin to adjust…',
                                key: ValueKey('dragging'),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textHint,
                                  fontStyle: FontStyle.italic,
                                ),
                              )
                            : _isLoadingAddress
                            ? const Text(
                                'Finding address…',
                                key: ValueKey('loading'),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              )
                            : Text(
                                _pickedAddress.isEmpty
                                    ? 'No address found'
                                    : _pickedAddress,
                                key: ValueKey(_pickedAddress),
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _labelCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Label',
                    hintText: 'e.g., Home, Work, Apartment',
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    prefixIcon: const Icon(Icons.label_outline, size: 20),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: (_isSaving || _isLoadingAddress || _isDragging)
                        ? null
                        : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      // ignore: deprecated_member_use
                      disabledBackgroundColor: AppColors.primary.withOpacity(
                        0.4,
                      ),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'Save Address',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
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

class _CrosshairPainter extends CustomPainter {
  final double opacity;
  const _CrosshairPainter(this.opacity);

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0) return;
    final cx = size.width / 2;
    final cy = size.height / 2;
    final paint = Paint()
      ..strokeWidth = 1.0
      ..color = Colors.white.withValues(alpha: opacity * 0.6);
    canvas.drawLine(Offset(0, cy), Offset(size.width, cy), paint);
    canvas.drawLine(Offset(cx, 0), Offset(cx, size.height), paint);
    canvas.drawCircle(
      Offset(cx, cy),
      3,
      paint..color = Colors.white.withValues(alpha: opacity * 0.85),
    );
  }

  @override
  bool shouldRepaint(_CrosshairPainter old) => old.opacity != opacity;
}
