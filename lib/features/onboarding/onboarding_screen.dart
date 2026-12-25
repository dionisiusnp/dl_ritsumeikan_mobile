import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/campus_time.dart';
import '../../models/campus.dart';
import '../../models/recommendation_request.dart';
import '../../providers/campus_providers.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int? _campusId;
  String _campusName = 'Ritsumeikan University';
  String? _campusTimezone = 'Asia/Tokyo';
  String _vehicleType = 'bicycle';
  int? _buildingId;
  String? _buildingName;
  bool _campusInitialized = false;

  /// Campus-local calendar date (time component is always 00:00).
  late DateTime _slotDate = _campusToday('Asia/Tokyo');
  String _selectedSlot = '08:00';

  static DateTime _campusToday(String? timezone) {
    final now = nowAtCampus(timezone);
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _campusId = prefs.getInt('campus_id');
        _vehicleType = prefs.getString('vehicle_type') ?? _vehicleType;
      });
    } catch (_) {
      // Persistence is a convenience only; defaults above are fine without it.
    }
  }

  Future<void> _savePreferences(RecommendationRequest query) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (query.campusId != null) await prefs.setInt('campus_id', query.campusId!);
      await prefs.setString('vehicle_type', query.vehicleType);
    } catch (_) {
      // Ignore: selection still applies for this session.
    }
  }

  void _selectCampus(Campus campus) {
    setState(() {
      _campusId = campus.id;
      _campusName = campus.name;
      _campusTimezone = campus.timezone;
      _slotDate = _campusToday(campus.timezone);
      _buildingId = null;
      _buildingName = null;
      final campusVehicles = campus.vehicleTypes;
      if (campusVehicles.isNotEmpty && !campusVehicles.contains(_vehicleType)) {
        _vehicleType = campusVehicles.first;
      }
    });
  }

  void _applyCampusDefaults(List<Campus> campuses) {
    final selected = campuses.where((c) => c.id == _campusId).firstOrNull ??
        campuses.firstOrNull;
    if (selected == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _campusInitialized) return;
      setState(() {
        _campusInitialized = true;
        _campusId = selected.id;
        _campusName = selected.name;
        _campusTimezone = selected.timezone;
        _slotDate = _campusToday(selected.timezone);
        final vehicles = selected.vehicleTypes;
        if (vehicles.isNotEmpty && !vehicles.contains(_vehicleType)) {
          _vehicleType = vehicles.first;
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final campusesAsync = ref.watch(campusesProvider);
    final slotsAsync = ref.watch(forecastSlotsProvider);

    final campuses = campusesAsync.valueOrNull ?? fallbackCampuses;
    _applyCampusDefaults(campuses);
    final selectedCampus =
        campuses.where((c) => c.id == _campusId).firstOrNull ?? campuses.firstOrNull;
    final timezone = selectedCampus?.timezone ?? _campusTimezone;
    final tzAbbr = campusTimezoneAbbr(timezone);
    final slots = slotsAsync.valueOrNull ?? fallbackForecastSlots;
    final validSlot = slots.contains(_selectedSlot);
    final activeSlot = validSlot ? _selectedSlot : slots.first;
    final buildingsAsync = ref.watch(buildingsProvider(_campusId));
    final vehicles = selectedCampus?.vehicleTypes.isNotEmpty == true
        ? selectedCampus!.vehicleTypes.toList()
        : ['bicycle', 'motorcycle'];

    // Seven campus-local days match the backend's 7-day forecast horizon.
    final campusToday = _campusToday(timezone);
    final dates = List.generate(7, (i) => DateTime(
          campusToday.year,
          campusToday.month,
          campusToday.day + i,
        ));
    final activeDate = dates.any((d) => d == _slotDate) ? _slotDate : dates.first;
    final arrival = arrivalFromCampusSlot(activeDate, activeSlot, timezone);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              Text(
                'BikePark AI',
                style: theme.textTheme.displaySmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Parking availability prediction',
                style: theme.textTheme.titleMedium?.copyWith(color: Colors.black54),
              ),
              const SizedBox(height: 36),
              Text(
                'Campus',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: campuses.map((campus) {
                  final selected = campus.id == (selectedCampus?.id ?? _campusId);
                  return ChoiceChip(
                    label: Text(campus.name),
                    selected: selected,
                    onSelected: (_) => _selectCampus(campus),
                  );
                }).toList(),
              ),
              if (campusesAsync.isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              const SizedBox(height: 20),
              Text(
                'Vehicle',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: vehicles
                    .map(
                      (v) => ButtonSegment(
                        value: v,
                        label: Text(v == 'motorcycle' ? 'Motorcycle' : 'Bicycle'),
                        icon: Icon(v == 'motorcycle' ? Icons.two_wheeler_rounded : Icons.pedal_bike_rounded),
                      ),
                    )
                    .toList(),
                selected: {_vehicleType},
                onSelectionChanged: (selection) {
                  setState(() => _vehicleType = selection.first);
                },
              ),
              const SizedBox(height: 20),
              Text(
                'Destination building (optional)',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              buildingsAsync.when(
                loading: () => const LinearProgressIndicator(minHeight: 2),
                error: (_, _) => const Text('Buildings unavailable — showing all zones.'),
                data: (buildings) => DropdownButtonFormField<int?>(
                  initialValue: _buildingId,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'Walk to',
                  ),
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('Anywhere on campus')),
                    ...buildings.map(
                      (b) => DropdownMenuItem<int?>(value: b.id, child: Text(b.name)),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _buildingId = value;
                      _buildingName = buildings.where((b) => b.id == value).firstOrNull?.name;
                    });
                  },
                ),
              ),
              const SizedBox(height: 28),
              Text(
                'When do you arrive?',
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Forecasts are generated at ${slots.join(', ')} $tzAbbr (campus local time).',
                style: theme.textTheme.bodySmall?.copyWith(color: Colors.black54),
              ),
              const SizedBox(height: 16),
              Text('Day', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: dates.asMap().entries.map((entry) {
                  final i = entry.key;
                  final d = entry.value;
                  final label = i == 0 ? 'Today' : DateFormat('EEE d/M').format(d);
                  return ChoiceChip(
                    label: Text(label),
                    selected: d == activeDate,
                    onSelected: (_) => setState(() => _slotDate = d),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text('Arrival slot ($tzAbbr)', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: slots.map((slot) {
                  return ChoiceChip(
                    label: Text(slot),
                    selected: slot == activeSlot,
                    onSelected: (_) => setState(() => _selectedSlot = slot),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              _ArrivalCard(
                date: formatCampusDate(activeDate),
                time: '$activeSlot $tzAbbr',
              ),
              const SizedBox(height: 28),
              FilledButton(
                onPressed: () async {
                  final query = RecommendationRequest(
                    arrival: arrival,
                    campusId: selectedCampus?.id ?? _campusId,
                    campusName: selectedCampus?.name ?? _campusName,
                    campusTimezone: timezone,
                    vehicleType: _vehicleType,
                    buildingId: _buildingId,
                    buildingName: _buildingName,
                  );
                  _savePreferences(query);
                  context.go('/home', extra: query);
                },
                child: const Text('Check Availability'),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Predictions update every 30 minutes',
                  style: theme.textTheme.bodySmall?.copyWith(color: Colors.black38),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArrivalCard extends StatelessWidget {
  const _ArrivalCard({required this.date, required this.time});

  final String date;
  final String time;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.primary, width: 1.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.access_time_rounded, color: theme.colorScheme.primary, size: 28),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(date, style: theme.textTheme.bodySmall?.copyWith(color: Colors.black54)),
              const SizedBox(height: 2),
              Text(
                time,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
