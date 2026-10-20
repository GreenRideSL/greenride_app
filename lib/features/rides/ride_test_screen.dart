import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../services/app_data_store.dart';
import '../../services/greenride_api.dart';

/// Temporary developer screen for creating completed rides without GPS.
/// Remove this screen and its More Options entry after API testing.
class RideTestScreen extends StatefulWidget {
  const RideTestScreen({super.key});

  @override
  State<RideTestScreen> createState() => _RideTestScreenState();
}

class _RideTestScreenState extends State<RideTestScreen> {
  final _payloadController = TextEditingController();
  final _api = GreenRideApi();
  bool _saving = false;
  String? _message;
  bool _success = false;

  @override
  void initState() {
    super.initState();
    _resetPayload();
  }

  @override
  void dispose() {
    _payloadController.dispose();
    super.dispose();
  }

  String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((value) => value.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }

  void _resetPayload() {
    final endedAt = DateTime.now().toUtc().subtract(const Duration(minutes: 1));
    final startedAt = endedAt.subtract(const Duration(minutes: 10));
    final payload = <String, dynamic>{
      'client_ride_id': _uuid(),
      'purpose': 'replaced_trip',
      'replaced_transport': 'car',
      'started_at': startedAt.toIso8601String(),
      'ended_at': endedAt.toIso8601String(),
      'distance_m': 1100,
      'moving_seconds': 600,
      'paused_seconds': 0,
      'elevation_gain_m': 10,
      'route': [
        [
          [79.8612, 6.9271],
          [79.8712, 6.9271],
        ],
      ],
    };
    _payloadController.text = JsonEncoder.withIndent('  ').convert(payload);
    if (mounted) {
      setState(() {
        _message = null;
        _success = false;
      });
    }
  }

  String _apiError(ApiException error) {
    if (error.message != null && error.message!.isNotEmpty) {
      return error.message!;
    }
    final errors = error.body['errors'];
    return errors == null ? jsonEncode(error.body) : jsonEncode(errors);
  }

  void _matchRouteToDistance() {
    try {
      final decoded = jsonDecode(_payloadController.text);
      if (decoded is! Map) {
        throw const FormatException('Payload must be a JSON object.');
      }
      final payload = Map<String, dynamic>.from(decoded);
      final distance = payload['distance_m'];
      if (distance is! num || distance <= 0) {
        throw const FormatException('distance_m must be greater than zero.');
      }

      var longitude = 79.8612;
      var latitude = 6.9271;
      final route = payload['route'];
      if (route is List && route.isNotEmpty && route.first is List) {
        final segment = route.first as List;
        if (segment.isNotEmpty && segment.first is List) {
          final first = segment.first as List;
          if (first.length >= 2 && first[0] is num && first[1] is num) {
            longitude = (first[0] as num).toDouble();
            latitude = (first[1] as num).toDouble();
          }
        }
      }

      // Approximate a straight eastbound route at the selected latitude.
      final longitudeDelta = distance.toDouble() /
          (111320 * cos(latitude * pi / 180)) *
          1.01; // leave a small margin for the haversine calculation
      payload['route'] = [
        [
          [longitude, latitude],
          [longitude + longitudeDelta, latitude],
        ],
      ];
      _payloadController.text = JsonEncoder.withIndent('  ').convert(payload);
      setState(() {
        _message = 'Route updated to approximately ${distance.round()} m. '
            'The server can now award points for that distance.';
        _success = true;
      });
    } on FormatException catch (error) {
      setState(() {
        _message = error.message;
        _success = false;
      });
    } on TypeError {
      setState(() {
        _message = 'JSON object keys must be strings.';
        _success = false;
      });
    }
  }

  Future<void> _createRide() async {
    Map<String, dynamic> payload;
    try {
      final decoded = jsonDecode(_payloadController.text);
      if (decoded is! Map) {
        throw const FormatException('Payload must be a JSON object.');
      }
      payload = Map<String, dynamic>.from(decoded);
    } on FormatException catch (error) {
      setState(() {
        _message = error.message;
        _success = false;
      });
      return;
    } on TypeError {
      setState(() {
        _message = 'JSON object keys must be strings.';
        _success = false;
      });
      return;
    }

    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      final response = await _api.createRide(payload);
      final data = response['data'];
      final ride = data is Map ? data['ride'] : null;
      if (ride is! Map) {
        throw const ApiException(
          0,
          {},
          message: 'The API did not return a created ride.',
        );
      }
      AppDataStore.instance
        ..ridesData = null
        ..dashboardData = null
        ..goalsData = null
        ..achievementsData = null;
      if (!mounted) return;
      setState(() {
        _message = 'Created ride #${ride['id']} '
            '(${ride['green_points'] ?? 0} Green Points, '
            '${ride['distance_m'] ?? 0} m stored).';
        _success = true;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _message = _apiError(error);
        _success = false;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(
      backgroundColor: AppColors.white,
      foregroundColor: AppColors.darkText,
      title: const Text(
        'Test Ride',
        style: TextStyle(color: AppColors.darkText),
      ),
      actions: [
        IconButton(
          onPressed: _saving ? null : _resetPayload,
          tooltip: 'Reset sample payload',
          icon: const Icon(Icons.restart_alt_rounded),
        ),
      ],
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Temporary developer tool. The authenticated account owns the ride.',
              style: TextStyle(color: AppColors.greyText, fontSize: 12),
            ),
            const SizedBox(height: 10),
            const Text(
              'Edit the complete POST /rides JSON payload:',
              style: TextStyle(
                color: AppColors.darkText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _payloadController,
              minLines: 18,
              maxLines: 32,
              enabled: !_saving,
              keyboardType: TextInputType.multiline,
              cursorColor: AppColors.primaryGreen,
              style: const TextStyle(
                color: AppColors.darkText,
                fontFamily: 'monospace',
                fontSize: 12,
              ),
              decoration: const InputDecoration(
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
                filled: true,
                fillColor: AppColors.white,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _saving ? null : _matchRouteToDistance,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryGreen,
              ),
              icon: const Icon(Icons.route_rounded),
              label: const Text('Match route to distance_m'),
            ),
            const SizedBox(height: 8),
            const Text(
              'The API will cap distance to the submitted route. This helper keeps the route length aligned with distance_m.',
              style: TextStyle(color: AppColors.greyText, fontSize: 11),
            ),
            const Text(
              'Current policy is 5 Green Points per km, so 12,000 m awards 60 points.',
              style: TextStyle(color: AppColors.greyText, fontSize: 11),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _saving ? null : _resetPayload,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryGreen,
                    ),
                    icon: const Icon(Icons.restart_alt_rounded),
                    label: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _createRide,
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.cloud_upload_outlined),
                    label: Text(_saving ? 'Creating...' : 'Create Ride'),
                  ),
                ),
              ],
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              SelectableText(
                _message!,
                style: TextStyle(
                  color: _success ? AppColors.primaryGreen : AppColors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
