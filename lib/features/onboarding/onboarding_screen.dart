import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/campus.dart';
import '../../models/recommendation_request.dart';
import '../../providers/campus_providers.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  DateTime _arrival = _defaultArrival();
  int? _campusId;
  String _campusName = 'Ritsumeikan University';
  String _vehicleType = 'bicycle';
  int? _buildingId;
  String? _buildingName;
  bool _campusInitialized = false;

  static DateTime _defaultArrival() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, now.hour + 1, 0);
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

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _arrival,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 7)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_arrival),
    );
    if (time == null || !mounted) return;
    setState(() {
      _arrival = DateTime(date.year, date.month, date.day, time.hour, time.minute);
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
    final dateFmt = DateFormat('EEE, MMM d');
    final timeFmt = DateFormat('HH:mm');
    final campusesAsync = ref.watch(campusesProvider);
    final buildingsAsync = ref.watch(buildingsProvider(_campusId));

    final campuses = campusesAsync.valueOrNull ?? fallbackCampuses;
    _applyCampusDefaults(campuses);
    final selectedCampus =
        campuses.where((c) => c.id == _campusId).firstOrNull ?? campuses.firstOrNull;
    final vehicles = selectedCampus?.vehicleTypes.isNotEmpty == true
        ? selectedCampus!.vehicleTypes.toList()
        : ['bicycle', 'motorcycle'];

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
                    onSelected: (_) {
                      setState(() {
                        _campusId = campus.id;
                        _campusName = campus.name;
                        _buildingId = null;
                        _buildingName = null;
                        final campusVehicles = campus.vehicleTypes;
                        if (campusVehicles.isNotEmpty &&
                            !campusVehicles.contains(_vehicleType)) {
                          _vehicleType = campusVehicles.first;
                        }
                      });
                    },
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
              const SizedBox(height: 8),
              Text(
                'We\'ll predict which parking zone will have space.',
                style: theme.textTheme.bodyMedium?.copyWith(color: Colors.black54),
              ),
              const SizedBox(height: 16),
              _ArrivalCard(
                date: dateFmt.format(_arrival),
                time: timeFmt.format(_arrival),
                onTap: _pickDate,
              ),
              const SizedBox(height: 28),
              FilledButton(
                onPressed: () async {
                  final query = RecommendationRequest(
                    arrival: _arrival,
                    campusId: selectedCampus?.id ?? _campusId,
                    campusName: selectedCampus?.name ?? _campusName,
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
  const _ArrivalCard({
    required this.date,
    required this.time,
    required this.onTap,
  });

  final String date;
  final String time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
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
            const Spacer(),
            Icon(Icons.edit_rounded, color: Colors.black38, size: 20),
          ],
        ),
      ),
    );
  }
}
