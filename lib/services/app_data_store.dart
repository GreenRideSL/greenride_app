import 'package:flutter/foundation.dart';

import '../models/auth_user.dart';
import 'greenride_api.dart';

/// Session-scoped data cache. Screens read this cache first so authenticated
/// values are available before their first frame after navigation.
class AppDataStore {
  AppDataStore._();

  static final instance = AppDataStore._();

  final _api = GreenRideApi();
  final _profile = ValueNotifier<Map<String, dynamic>?>(null);
  int _profileRevision = 0;

  Map<String, dynamic>? get profileData => _profile.value;
  set profileData(Map<String, dynamic>? value) {
    _profileRevision++;
    _profile.value = value;
  }

  ValueListenable<Map<String, dynamic>?> get profileListenable => _profile;
  Map<String, dynamic>? dashboardData;
  List<Map<String, dynamic>>? goalsData;
  List<Map<String, dynamic>>? achievementsData;
  List<Map<String, dynamic>>? emergencyContactsData;
  List<Map<String, dynamic>>? ridesData;
  List<Map<String, dynamic>>? rentalShopsData;
  List<Map<String, dynamic>>? rentalBikesData;
  Map<String, dynamic>? myShopData;
  List<Map<String, dynamic>>? upcomingReservationsData;
  List<Map<String, dynamic>>? pastReservationsData;
  List<Map<String, dynamic>>? cancelledReservationsData;
  Map<String, dynamic>? reservationCounts;
  Map<String, dynamic>? managedReservationCounts;

  UserRole get currentRole => UserRole.fromApi(profileData?['role']);

  void seedUser(AuthUser user) {
    final current = profileData ?? <String, dynamic>{};
    profileData = {
      ...current,
      'name': user.name,
      'id': user.id,
      'email': user.email,
      'role': user.role.apiValue,
      'avatar_url': user.avatarUrl,
    };
  }

  Future<void> preload() async {
    // Warm the home screen only; other screens fetch data when opened.
    await Future.wait<void>([_loadProfile(), _loadDashboard()])
        .timeout(const Duration(seconds: 5), onTimeout: () => <void>[]);
  }

  Future<Map<String, dynamic>?> loadProfile({bool refresh = false}) async {
    if (!refresh && profileData != null) return profileData;
    await _loadProfile();
    return profileData;
  }

  Future<Map<String, dynamic>?> loadDashboard({bool refresh = false}) async {
    if (!refresh && dashboardData != null) return dashboardData;
    await _loadDashboard();
    return dashboardData;
  }

  Future<List<Map<String, dynamic>>> loadGoals() async {
    if (goalsData != null) return goalsData!;
    await _loadGoals();
    return goalsData ?? const [];
  }

  Future<List<Map<String, dynamic>>> loadAchievements() async {
    if (achievementsData != null) return achievementsData!;
    await _loadAchievements();
    return achievementsData ?? const [];
  }

  Future<List<Map<String, dynamic>>> loadEmergencyContacts() async {
    if (emergencyContactsData != null) return emergencyContactsData!;
    await _loadEmergencyContacts();
    return emergencyContactsData ?? const [];
  }

  Future<List<Map<String, dynamic>>> loadRides() async {
    if (ridesData != null) return ridesData!;
    await _loadRides();
    return ridesData ?? const [];
  }

  Future<List<Map<String, dynamic>>> loadRentalShops() async {
    if (rentalShopsData != null) return rentalShopsData!;
    await _loadRentalShops();
    return rentalShopsData ?? const [];
  }

  Future<List<Map<String, dynamic>>> loadRentalBikes() async {
    if (rentalBikesData != null) return rentalBikesData!;
    await _loadRentalBikes();
    return rentalBikesData ?? const [];
  }

  Future<List<Map<String, dynamic>>> loadReservations(String tab) async {
    final cached = _reservationsFor(tab);
    if (cached != null) return cached;
    await _loadReservations(tab);
    return _reservationsFor(tab) ?? const [];
  }

  List<Map<String, dynamic>>? _reservationsFor(String tab) => switch (tab) {
    'past' => pastReservationsData,
    'cancelled' => cancelledReservationsData,
    _ => upcomingReservationsData,
  };

  Future<void> _loadProfile() async {
    final revision = _profileRevision;
    try {
      final response = await _api.profile();
      final data = response['data'];
      if (revision == _profileRevision &&
          data is Map<String, dynamic> &&
          data['profile'] is Map<String, dynamic>) {
        profileData = data['profile'] as Map<String, dynamic>;
      }
    } on ApiException {
      // The seeded authenticated user remains usable while the profile loads.
    }
  }

  Future<void> _loadDashboard() async {
    try {
      final response = await _api.dashboard();
      final data = response['data'];
      if (data is Map<String, dynamic>) dashboardData = data;
    } on ApiException {
      // The dashboard is optional until the feature endpoint is reachable.
    }
  }

  Future<void> _loadGoals() async {
    try {
      final raw = (await _api.goals())['data'];
      if (raw is List) {
        goalsData = raw.whereType<Map<String, dynamic>>().toList();
      }
    } on ApiException {
      // Keep the cache empty when the API is unavailable.
    }
  }

  Future<void> _loadAchievements() async {
    try {
      final data = (await _api.achievements())['data'];
      final raw = data is Map<String, dynamic> ? data['achievements'] : null;
      if (raw is List) {
        achievementsData = raw.whereType<Map<String, dynamic>>().toList();
      }
    } on ApiException {
      // Keep the cache empty when the API is unavailable.
    }
  }

  Future<void> _loadEmergencyContacts() async {
    try {
      final raw = (await _api.emergencyContacts())['data'];
      if (raw is List) {
        emergencyContactsData = raw.whereType<Map<String, dynamic>>().toList();
      }
    } on ApiException {
      // Keep the cache empty when the API is unavailable.
    }
  }

  Future<void> _loadRides() async {
    try {
      final raw = (await _api.rides())['data'];
      if (raw is List) {
        ridesData = raw.whereType<Map<String, dynamic>>().toList();
      }
    } on ApiException {
      // Keep the cache empty when the API is unavailable.
    }
  }

  Future<void> _loadRentalShops() async {
    try {
      final raw = (await _api.rentalShops())['data'];
      if (raw is List) {
        rentalShopsData = raw.whereType<Map<String, dynamic>>().toList();
      }
    } on ApiException {
      // Keep the cache empty when the API is unavailable.
    }
  }

  Future<void> _loadRentalBikes() async {
    try {
      final raw = (await _api.rentalBikes())['data'];
      if (raw is List) {
        rentalBikesData = raw.whereType<Map<String, dynamic>>().toList();
      }
    } on ApiException {
      // Keep the cache empty when the API is unavailable.
    }
  }

  Future<void> _loadReservations(String tab) async {
    try {
      final raw = (await _api.reservations(tab: tab))['data'];
      final data = raw is List
          ? raw.whereType<Map<String, dynamic>>().toList()
          : <Map<String, dynamic>>[];
      switch (tab) {
        case 'past':
          pastReservationsData = data;
        case 'cancelled':
          cancelledReservationsData = data;
        default:
          upcomingReservationsData = data;
      }
    } on ApiException {
      // Keep the cache empty when the API is unavailable.
    }
  }

  void clear() {
    GreenRideApi.resetConnections();
    profileData = null;
    dashboardData = null;
    goalsData = null;
    achievementsData = null;
    emergencyContactsData = null;
    ridesData = null;
    rentalShopsData = null;
    rentalBikesData = null;
    myShopData = null;
    upcomingReservationsData = null;
    pastReservationsData = null;
    cancelledReservationsData = null;
    reservationCounts = null;
    managedReservationCounts = null;
  }
}
