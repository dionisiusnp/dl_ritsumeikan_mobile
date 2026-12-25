import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../core/api_client.dart';
import '../../providers/campus_providers.dart';
import '../../models/zone.dart';

const _tokenKey = 'collector_sanctum_token';
const _secureStorage = FlutterSecureStorage();

/// Field-data collector flow: sign in with a provisioned collector account
/// and submit a parking photo. The backend runs YOLO counting and stores the
/// result for human review — an upload never becomes occupancy data directly.
class CollectorScreen extends ConsumerStatefulWidget {
  const CollectorScreen({super.key});

  @override
  ConsumerState<CollectorScreen> createState() => _CollectorScreenState();
}

class _CollectorScreenState extends ConsumerState<CollectorScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _picker = ImagePicker();

  String? _token;
  String? _userLabel;
  bool _busy = false;
  String? _error;
  String? _result;
  int? _campusId;
  String _vehicleType = 'bicycle';
  int? _zoneId;
  DateTime _takenAt = DateTime.now();
  XFile? _image;

  @override
  void initState() {
    super.initState();
    _loadToken();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadToken() async {
    try {
      final token = await _secureStorage.read(key: _tokenKey);
      if (!mounted) return;
      setState(() => _token = token);
    } catch (_) {
      // No secure store available (e.g. tests): stay on the login form.
    }
  }

  Future<void> _login() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final dio = ref.read(dioProvider);
      final resp = await dio.post('/auth/collector-login', data: {
        'email': _emailController.text.trim(),
        'password': _passwordController.text,
      });
      final data = resp.data as Map<String, dynamic>;
      final token = data['token'] as String;
      await _secureStorage.write(key: _tokenKey, value: token);
      if (!mounted) return;
      setState(() {
        _token = token;
        _userLabel = (data['user'] as Map<String, dynamic>?)?['email'] as String?;
        _busy = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _serverMessage(e) ?? 'Login failed. Check your connection.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Login failed. Please try again.';
      });
    }
  }

  Future<void> _logout() async {
    try {
      await _secureStorage.delete(key: _tokenKey);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _token = null;
      _userLabel = null;
      _result = null;
      _image = null;
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1920,
    );
    if (picked == null || !mounted) return;
    setState(() => _image = picked);
  }

  Future<void> _pickTakenAt() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _takenAt,
      firstDate: DateTime.now().subtract(const Duration(days: 7)),
      lastDate: DateTime.now().add(const Duration(hours: 1)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_takenAt),
    );
    if (time == null || !mounted) return;
    setState(() {
      _takenAt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _upload(List<Zone> zones) async {
    final zone = zones.where((z) => z.id == _zoneId).firstOrNull;
    final image = _image;
    if (zone == null || image == null || _token == null) return;

    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    try {
      final dio = ref.read(dioProvider);
      final form = FormData.fromMap({
        'zone_id': zone.id,
        'taken_at': _takenAt.toUtc().toIso8601String(),
        'vehicle_type': zone.vehicleType,
        'image': await MultipartFile.fromFile(image.path, filename: image.name),
      });
      final resp = await dio.post(
        '/photos',
        data: form,
        options: Options(headers: {'Authorization': 'Bearer $_token'}),
      );
      final data = (resp.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _busy = false;
        _result =
            'Saved for review — YOLO counted ${data['bicycle_count']} bicycles and '
            '${data['motorcycle_count']} motorcycles. A human review is needed before '
            'this becomes occupancy data.';
        _image = null;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _serverMessage(e) ?? 'Upload failed. Check your connection and try again.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Upload failed. Please try again.';
      });
    }
  }

  String? _serverMessage(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final message = data['message'];
      if (message is String && message.isNotEmpty) return message;
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) return first.first.toString();
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Collector Photo Upload')),
      body: _token == null ? _buildLogin() : _buildUpload(),
    );
  }

  Widget _buildLogin() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Data collectors sign in with the account provisioned by the team '
            '(admin or data_collector role).',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder()),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _login,
            child: _busy
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Sign in'),
          ),
        ],
      ),
    );
  }

  Widget _buildUpload() {
    final campusesAsync = ref.watch(campusesProvider);
    final campuses = campusesAsync.valueOrNull ?? fallbackCampuses;
    final campus = campuses.where((c) => c.id == _campusId).firstOrNull ?? campuses.firstOrNull;
    final zonesAsync = ref.watch(
      zonesProvider((campusId: campus?.id, vehicleType: _vehicleType)),
    );
    final zones = zonesAsync.valueOrNull ?? const <Zone>[];
    final zone = zones.where((z) => z.id == _zoneId).firstOrNull;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _userLabel != null ? 'Signed in as $_userLabel' : 'Signed in',
                  style: const TextStyle(color: Colors.black54),
                ),
              ),
              TextButton(onPressed: _busy ? null : _logout, child: const Text('Sign out')),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Campus', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: campuses
                .map(
                  (c) => ChoiceChip(
                    label: Text(c.name),
                    selected: c.id == campus?.id,
                    onSelected: (_) => setState(() {
                      _campusId = c.id;
                      _zoneId = null;
                      final vehicles = c.vehicleTypes;
                      if (vehicles.isNotEmpty && !vehicles.contains(_vehicleType)) {
                        _vehicleType = vehicles.first;
                      }
                    }),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 16),
          const Text('Vehicle', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'bicycle', label: Text('Bicycle'), icon: Icon(Icons.pedal_bike_rounded)),
              ButtonSegment(value: 'motorcycle', label: Text('Motorcycle'), icon: Icon(Icons.two_wheeler_rounded)),
            ],
            selected: {_vehicleType},
            onSelectionChanged: (selection) => setState(() {
              _vehicleType = selection.first;
              _zoneId = null;
            }),
          ),
          const SizedBox(height: 16),
          const Text('Zone', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (zonesAsync.isLoading)
            const LinearProgressIndicator(minHeight: 2)
          else if (zones.isEmpty)
            const Text('No zones for this campus/vehicle yet.', style: TextStyle(color: Colors.black54))
          else
            DropdownButtonFormField<int>(
              initialValue: zone?.id,
              decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Parking zone'),
              items: zones
                  .map((z) => DropdownMenuItem(value: z.id, child: Text('${z.code} — ${z.name}')))
                  .toList(),
              onChanged: (value) => setState(() => _zoneId = value),
            ),
          const SizedBox(height: 16),
          const Text('Taken at', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : _pickTakenAt,
            icon: const Icon(Icons.access_time_rounded),
            label: Text(DateFormat('EEE, MMM d · HH:mm').format(_takenAt)),
          ),
          const SizedBox(height: 16),
          const Text('Photo', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_rounded),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded),
                  label: const Text('Gallery'),
                ),
              ),
            ],
          ),
          if (_image != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(File(_image!.path), height: 180, fit: BoxFit.cover),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          if (_result != null) ...[
            const SizedBox(height: 12),
            Text(_result!, style: const TextStyle(color: Colors.green)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: (_busy || zone == null || _image == null) ? null : () => _upload(zones),
            child: _busy
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Upload for YOLO counting'),
          ),
        ],
      ),
    );
  }
}
