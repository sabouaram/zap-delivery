import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:zap_app/models/banner.dart';
import '../utils/constants.dart';
import '../services/session_manager.dart';

class BannerProvider extends ChangeNotifier {
  List<BannerModel> _banners = [];
  Timer? _refreshTimer;

  List<BannerModel> get banners => _banners;
  bool get hasBanners => _banners.isNotEmpty;

  Future<void> fetchBanners() async {
    try {
      final token = await SessionManager().getToken();
      final response = await http
          .get(
            Uri.parse('${AppConstants.baseUrl}/banners'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        _banners = data.map((j) => BannerModel.fromJson(j)).toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  void startAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => fetchBanners(),
    );
  }

  void stopAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }
}
