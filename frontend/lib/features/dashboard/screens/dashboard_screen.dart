import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:poultry_ai/l10n/app_localizations.dart';
import 'dart:async';
import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:animate_do/animate_do.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_html_to_pdf/flutter_html_to_pdf.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../settings/providers/locale_provider.dart';
import 'package:http/http.dart' as http;
import '../../../core/constants/colors.dart';
import '../../../widgets/animated_background.dart';
import '../../../widgets/glass_card.dart';
import '../../../widgets/neon_button.dart';
import '../../../widgets/gradient_button.dart';
import '../../../widgets/dashboard_bottom_nav.dart';
import '../../../core/services/notification_service.dart';
import '../../business_planner/screens/planner_form_screen.dart';
import '../../subscription/screens/subscription_screen.dart';
import '../../subscription/providers/subscription_provider.dart';
import '../../subscription/services/payment_service.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _currentIndex = 0;
  Map<String, dynamic>? _dashboardData;
  Uint8List? _profileImageBytes;
  String? _profileImageUrl;
  String _profileName = '';
  Timer? _bgTimer;
  int _bgIndex = 0;
  final List<String> _bgImages = [
    "https://images.unsplash.com/photo-1548848221-0c2e497ed557?q=80&w=1000&auto=format&fit=crop",
    "https://images.unsplash.com/photo-1582281561073-8a3c8e9d997d?q=80&w=1000&auto=format&fit=crop",
    "https://images.unsplash.com/photo-1563804860088-3eb28114c0f8?q=80&w=1000&auto=format&fit=crop",
  ];
  List<Map<String, dynamic>> _dailyLogsHistory = [];
  List<Map<String, dynamic>> _feedArrivals = [];
  List<Map<String, dynamic>> _feedDistributions = [];
  List<Map<String, dynamic>> _recycledLogs = [];
  List<Map<String, dynamic>> _recycledFeedLogs = [];

  // Profile Options State
  String _farmLocation = "Pune, Maharashtra";
  double _farmSize = 2.5;
  String _farmSizeUnit = "Acres";
  int _farmCapacity = 5000;
  String _farmingType = "Broiler";

  final Map<String, int> _feedInventory = {
    'Pre-starter': 45,
    'Starter': 120,
    'Grower': 75,
    'Finisher': 90,
  };
  final Map<String, int> _medicineInventory = {
    'Dewormer': 12,
    'Vitamin Premix': 15,
    'Sanitizer': 5,
  };

  List<Map<String, String>> _aiVetMessages = [
    {'sender': 'bot', 'text': 'Hi! I am your Flock AI Vet assistant. How can I help you with your birds today? (You can ask about cough/respiratory, diarrhea/loose motions, low feed intake, sudden mortality, or heat stress)'},
  ];

  bool _alertMortality = true;
  bool _alertFeed = true;
  bool _alertVaccine = true;
  bool _alertDailyReport = false;

  bool get _isPremium => ref.watch(subscriptionProvider).value?.isActive ?? false;

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
    _loadProfileImage();
    _loadRecycledLogs();
    _loadFarmDetails();
    _bgTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted) {
        setState(() {
          _bgIndex = (_bgIndex + 1) % _bgImages.length;
        });
      }
    });
  }

  @override
  void dispose() {
    _bgTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadProfileImage() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      final prefs = await SharedPreferences.getInstance();
      final imageBase64 = prefs.getString('profile_image_base64');
      
      final savedName = prefs.getString('profile_name');
      String loadedName = '';
      if (savedName != null && savedName.isNotEmpty) {
        loadedName = savedName;
      } else if (user != null && user.userMetadata != null && user.userMetadata!['full_name'] != null) {
        loadedName = user.userMetadata!['full_name'];
      } else {
        final email = user?.email ?? user?.phone ?? 'User';
        loadedName = email.split('@')[0].toUpperCase();
      }
      
      debugPrint("USER METADATA: ${user?.userMetadata}");
      
      setState(() {
        _profileName = loadedName;
        if (imageBase64 == 'removed') {
          _profileImageBytes = null;
          _profileImageUrl = null;
        } else if (imageBase64 != null && imageBase64.isNotEmpty) {
          _profileImageBytes = base64Decode(imageBase64);
          _profileImageUrl = null;
        } else if (user != null && user.userMetadata != null) {
          _profileImageUrl = user.userMetadata!['avatar_url'] ?? user.userMetadata!['picture'];
        }
      });
    } catch (e) {
      debugPrint("Error loading profile details: $e");
    }
  }

  Future<void> _loadFarmDetails() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _farmLocation = prefs.getString('farm_location') ?? "Pune, Maharashtra";
        _farmSize = prefs.getDouble('farm_size') ?? 2.5;
        _farmSizeUnit = prefs.getString('farm_size_unit') ?? "Acres";
        _farmCapacity = prefs.getInt('farm_capacity') ?? 5000;
        _farmingType = prefs.getString('farming_type') ?? "Broiler";
      });
    } catch (_) {}
  }

  Future<void> _saveFarmDetails() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('farm_location', _farmLocation);
      await prefs.setDouble('farm_size', _farmSize);
      await prefs.setString('farm_size_unit', _farmSizeUnit);
      await prefs.setInt('farm_capacity', _farmCapacity);
      await prefs.setString('farming_type', _farmingType);
    } catch (_) {}
  }

  Future<void> _fetchWeather(String location, ValueChanged<Map<String, dynamic>> onComplete) async {
    try {
      String queryCity = location.split(',').first.trim();
      if (queryCity.isEmpty) {
        queryCity = location;
      }
      final geoUrl = Uri.parse("https://geocoding-api.open-meteo.com/v1/search?name=${Uri.encodeComponent(queryCity)}&count=1");
      final geoResponse = await http.get(geoUrl);
      if (geoResponse.statusCode == 200) {
        final geoData = jsonDecode(geoResponse.body);
        if (geoData['results'] != null && geoData['results'].isNotEmpty) {
          final first = geoData['results'][0];
          final lat = first['latitude'];
          final lon = first['longitude'];
          
          final weatherUrl = Uri.parse("https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current_weather=true&hourly=relative_humidity_2m");
          final weatherResponse = await http.get(weatherUrl);
          if (weatherResponse.statusCode == 200) {
            final weatherData = jsonDecode(weatherResponse.body);
            if (weatherData['current_weather'] != null) {
              final current = weatherData['current_weather'];
              final temp = current['temperature'] as num;
              final wind = current['windspeed'] as num;
              
              int hum = 70;
              if (weatherData['hourly'] != null && weatherData['hourly']['relative_humidity_2m'] != null) {
                final hourlyHum = weatherData['hourly']['relative_humidity_2m'] as List;
                if (hourlyHum.isNotEmpty) {
                  hum = (hourlyHum[0] as num).toInt();
                }
              }
              
              String cond = "Clear";
              final weatherCode = current['weathercode'] as num?;
              if (weatherCode != null) {
                if (weatherCode >= 1 && weatherCode <= 3) {
                  cond = "Partly Cloudy";
                } else if (weatherCode >= 45 && weatherCode <= 48) {
                  cond = "Foggy";
                } else if (weatherCode >= 51 && weatherCode <= 67) {
                  cond = "Rainy";
                } else if (weatherCode >= 71 && weatherCode <= 86) {
                  cond = "Snowy";
                } else if (weatherCode >= 95 && weatherCode <= 99) {
                  cond = "Stormy";
                }
              }
              
              onComplete({
                "temp": temp.toDouble(),
                "wind": wind.toDouble(),
                "humidity": hum,
                "condition": cond,
                "success": true,
              });
              return;
            }
          }
        }
      }
    } catch (_) {}
    
    final hash = location.hashCode.abs();
    final mockTemp = 24.0 + (hash % 11);
    final mockHumidity = 55 + (hash % 26);
    final mockWind = 8.0 + (hash % 11);
    final List<String> conditions = ["Humid", "Dry & Sunny", "Overcast", "Windy", "Clear"];
    final cond = conditions[hash % conditions.length];
    
    onComplete({
      "temp": mockTemp,
      "wind": mockWind,
      "humidity": mockHumidity,
      "condition": cond,
      "success": false,
    });
  }

  String _getWeatherRecommendation(double temp, int humidity) {
    if (temp >= 32) {
      return "High heat and humidity detected! Birds are at high risk of heat stress. Ensure your exhaust fans are fully operational and foggers are turned on for 10 minutes every hour. Add Electrolytes & Vitamin C to drinking water.";
    } else if (temp >= 30) {
      return "Warm temperature detected. Boost ventilation rates and monitor water consumption closely. Keep water cool and clean.";
    } else if (temp <= 18) {
      return "Cold climate alert! Ensure brooder heaters are operational and curtain walls are closed to block direct cold drafts. Keep litter dry and warm to protect chick health.";
    } else {
      return "Weather is optimal for poultry growth. Maintain regular ventilation, verify feed accessibility, and keep litter moisture below 25%.";
    }
  }

  void _startPremiumPaymentFlow() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setPayState) {
          int step = 0; // 0 = checkout details, 1 = loading payment gateway, 2 = success!
          
          return AlertDialog(
            backgroundColor: const Color(0xFF0F161A),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: const BorderSide(color: Colors.white10),
            ),
            content: Container(
              width: 320,
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: step == 0 
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.payment, color: AppColors.primary, size: 40),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        "Secure Checkout",
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "Upgrade to Flock AI Pro Plan",
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("One-time Fee", style: TextStyle(color: Colors.white54, fontSize: 13)),
                            Text("₹999.00", style: TextStyle(color: AppColors.primary, fontSize: 16, fontWeight: FontWeight.w900)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.black,
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () {
                          Navigator.pop(context); // Close the mock secure checkout dialog
                          ref.read(paymentServiceProvider).startPayment(context, amount: 999.00);
                        },
                        child: const Text("PAY ₹999.00", style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text("Cancel", style: TextStyle(color: Colors.white38)),
                      ),
                    ],
                  )
                : step == 1 
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        SizedBox(height: 20),
                        CircularProgressIndicator(color: AppColors.primary),
                        SizedBox(height: 24),
                        Text(
                          "Processing Payment...",
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 8),
                        Text(
                          "Connecting to secure payment gateway",
                          style: TextStyle(color: Colors.white38, fontSize: 11),
                        ),
                        SizedBox(height: 20),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: const BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.check, color: Colors.white, size: 40),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          "Payment Successful!",
                          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Flock AI Premium has been unlocked.",
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 50),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: () {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Welcome to Flock AI Premium Pro!")),
                            );
                          },
                          child: const Text("GET STARTED", style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }

  void _showPremiumLockedDialog({required String featureName, required String featureDescription}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const SubscriptionScreen(),
    );
  }


  Future<void> _fetchDashboardData() async {
    // Initial mockup data
    setState(() {
      _dashboardData = {
        "batch_id": "B-2024-001",
        "day": 0,
        "mortality": {"today": 2, "total": 15, "percentage": 1.5},
        "feed": {"today": 45.5, "total": 520.0},
        "water": {"today": 120.0, "total": 1400.0},
        "fcr": 1.45,
        "average_weight": 450.5,
        "farm_name": "DETHE PATIL FARMING",
        "active_batch": "ALPHA-01",
        "batch_arrival": "Not Set",
        "arrival_time": "--:-- AM",
        "starting_birds": 0,
        "current_birds": 0,
        "supplier": "Venkateshwara Hatcheries",
        "supplier_phone": "",
        "est_fcr": 1.45,
        "mortality_percentage": 0.19,
        "mortality_count": 20
      };
    });

    // Fetch dynamic data from Supabase
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final response = await Supabase.instance.client
            .from('batches')
            .select()
            .eq('user_id', user.id)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();

        if (response != null && mounted) {
          setState(() {
            _dashboardData!['farm_name'] = response['farm_name'] ?? _dashboardData!['farm_name'];
            _dashboardData!['active_batch'] = response['active_batch'] ?? _dashboardData!['active_batch'];
            _dashboardData!['batch_arrival'] = response['batch_arrival'] ?? _dashboardData!['batch_arrival'];
            _dashboardData!['arrival_time'] = response['arrival_time'] ?? _dashboardData!['arrival_time'];
            _dashboardData!['starting_birds'] = response['starting_birds'] ?? _dashboardData!['starting_birds'];
            _dashboardData!['current_birds'] = response['starting_birds'] ?? _dashboardData!['current_birds'];
            _dashboardData!['supplier'] = response['supplier'] ?? _dashboardData!['supplier'];
            _dashboardData!['supplier_phone'] = response['supplier_phone'] ?? _dashboardData!['supplier_phone'];
          });
        }
        await _fetchDailyHistory();
        await _fetchFeedLogs();
      } else {
        _updateDashboardMetrics();
      }
    } catch (e) {
      debugPrint("Supabase fetch error: $e");
      _updateDashboardMetrics();
    }
  }

  Future<void> _saveBatchData() async {
    if (_dashboardData == null) return;

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final response = await Supabase.instance.client
            .from('batches')
            .select('id')
            .eq('user_id', user.id)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();

        final batchData = {
          'user_id': user.id,
          'farm_name': _dashboardData!['farm_name'],
          'active_batch': _dashboardData!['active_batch'],
          'batch_arrival': _dashboardData!['batch_arrival'],
          'arrival_time': _dashboardData!['arrival_time'],
          'starting_birds': _dashboardData!['starting_birds'],
          'supplier': _dashboardData!['supplier'],
          'supplier_phone': _dashboardData!['supplier_phone'],
        };

        if (response != null) {
          await Supabase.instance.client
              .from('batches')
              .update(batchData)
              .eq('id', response['id']);
        } else {
          await Supabase.instance.client
              .from('batches')
              .insert(batchData);
        }
      }
    } catch (e) {
      debugPrint("Supabase save error: $e");
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    DateTime initialDate = DateTime.now();
    if (_dashboardData?['batch_arrival'] != null && _dashboardData?['batch_arrival'] != "Not Set") {
      try {
        initialDate = DateTime.parse(_dashboardData!['batch_arrival']);
      } catch (_) {}
    }
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary,
              onPrimary: Colors.black,
              surface: Color(0xFF131F24),
              onSurface: Colors.white,
            ), dialogTheme: DialogThemeData(backgroundColor: const Color(0xFF0A0F12)),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() {
        final formattedDate = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
        _dashboardData?['batch_arrival'] = formattedDate;
      });
      await _saveBatchData();
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    TimeOfDay initialTime = TimeOfDay.now();
    if (_dashboardData?['arrival_time'] != null && _dashboardData?['arrival_time'] != "--:-- AM") {
      try {
        final parts = _dashboardData!['arrival_time'].toString().split(' ');
        final timeParts = parts[0].split(':');
        int hour = int.parse(timeParts[0]);
        final int minute = int.parse(timeParts[1]);
        if (parts.length > 1 && parts[1].toUpperCase() == 'PM' && hour < 12) {
          hour += 12;
        } else if (parts.length > 1 && parts[1].toUpperCase() == 'AM' && hour == 12) {
          hour = 0;
        }
        initialTime = TimeOfDay(hour: hour, minute: minute);
      } catch (_) {}
    }
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary,
              onPrimary: Colors.black,
              surface: Color(0xFF131F24),
              onSurface: Colors.white,
            ), dialogTheme: DialogThemeData(backgroundColor: const Color(0xFF0A0F12)),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() {
        final hour = picked.hourOfPeriod == 0 ? 12 : picked.hourOfPeriod;
        final period = picked.period == DayPeriod.am ? "AM" : "PM";
        final formattedTime = "${hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')} $period";
        _dashboardData?['arrival_time'] = formattedTime;
      });
      await _saveBatchData();
    }
  }

  Future<void> _editStartingBirds(BuildContext context) async {
    final currentCount = _dashboardData?['starting_birds'];
    final controller = TextEditingController(
      text: (currentCount == null || currentCount == 0) ? '' : currentCount.toString()
    );
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF131F24),
          title: Text(AppLocalizations.of(context)!.enterStartingBirds, style: TextStyle(color: Colors.white)),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
              focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
              hintText: AppLocalizations.of(context)!.enterBirdsCount,
              hintStyle: TextStyle(color: Colors.white38),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppLocalizations.of(context)!.cancelBtn, style: TextStyle(color: Colors.white54)),
            ),
            TextButton(
              onPressed: () async {
                final count = int.tryParse(controller.text) ?? 0;
                setState(() {
                  _dashboardData?['starting_birds'] = count;
                  _dashboardData?['current_birds'] = count;
                });
                Navigator.pop(context);
                await _saveBatchData();
              },
              child: Text(AppLocalizations.of(context)!.saveBtn, style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _editFarmAndBatchDetails(BuildContext context) async {
    final farmController = TextEditingController(
      text: _dashboardData?['farm_name'] ?? 'DETHE PATIL FARMING'
    );
    final batchController = TextEditingController(
      text: _dashboardData?['active_batch'] ?? 'ALPHA-01'
    );
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF131F24),
          title: Text(AppLocalizations.of(context)!.editFarmBatchTitle, style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: farmController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                  labelText: "Farm Name",
                  labelStyle: TextStyle(color: Colors.white70),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: batchController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                  labelText: "Active Batch Name",
                  labelStyle: TextStyle(color: Colors.white70),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppLocalizations.of(context)!.cancelBtn, style: TextStyle(color: Colors.white54)),
            ),
            TextButton(
              onPressed: () async {
                setState(() {
                  _dashboardData?['farm_name'] = farmController.text.trim();
                  _dashboardData?['active_batch'] = batchController.text.trim();
                });
                Navigator.pop(context);
                await _saveBatchData();
              },
              child: Text(AppLocalizations.of(context)!.saveBtn, style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _editSupplierDetails(BuildContext context) async {
    final nameController = TextEditingController(
      text: _dashboardData?['supplier'] ?? 'Venkateshwara Hatcheries'
    );
    final phoneController = TextEditingController(
      text: _dashboardData?['supplier_phone'] ?? ''
    );
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF131F24),
          title: Text(AppLocalizations.of(context)!.editSupplierDetailsTitle, style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                  labelText: "Supplier Name",
                  labelStyle: TextStyle(color: Colors.white70),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                style: const TextStyle(color: Colors.white),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                decoration: InputDecoration(
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                  labelText: "Supplier Phone Number",
                  labelStyle: TextStyle(color: Colors.white70),
                  hintText: AppLocalizations.of(context)!.validPhoneError,
                  hintStyle: TextStyle(color: Colors.white38),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppLocalizations.of(context)!.cancelBtn, style: TextStyle(color: Colors.white54)),
            ),
            TextButton(
              onPressed: () async {
                final phone = phoneController.text.trim();
                if (phone.isNotEmpty && phone.length != 10) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(AppLocalizations.of(context)!.validPhoneError),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                  return;
                }
                setState(() {
                  _dashboardData?['supplier'] = nameController.text.trim();
                  _dashboardData?['supplier_phone'] = phone;
                });
                Navigator.pop(context);
                await _saveBatchData();
              },
              child: Text(AppLocalizations.of(context)!.saveBtn, style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _callSupplier() async {
    final phone = _dashboardData?['supplier_phone'];
    if (phone == null || phone.toString().trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.addSupplierPhoneFirst),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }
    final Uri url = Uri.parse("tel:${phone.toString().trim()}");
    try {
      await launchUrl(url);
    } catch (e) {
      debugPrint("Error making call: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _showStartNewBatchDialog(BuildContext context) async {
    final farmController = TextEditingController(
      text: _dashboardData?['farm_name'] ?? 'DETHE PATIL FARMING'
    );
    final batchController = TextEditingController(
      text: ''
    );
    final birdsController = TextEditingController(
      text: ''
    );
    final supplierController = TextEditingController(
      text: 'Venkateshwara Hatcheries'
    );
    final supplierPhoneController = TextEditingController(
      text: ''
    );
    
    String selectedDate = "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}";
    String selectedTime = "08:00 AM";

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF131F24),
              title: Text(AppLocalizations.of(context)!.startNewBatchTitle, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: farmController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                        labelText: "Farm Name",
                        labelStyle: TextStyle(color: Colors.white70),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: batchController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                        labelText: "Batch Name",
                        labelStyle: TextStyle(color: Colors.white70),
                        hintText: AppLocalizations.of(context)!.egAlpha02,
                        hintStyle: TextStyle(color: Colors.white38),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: birdsController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white),
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                        labelText: "Starting Birds",
                        labelStyle: TextStyle(color: Colors.white70),
                        hintText: AppLocalizations.of(context)!.enterBirdsCount,
                        hintStyle: TextStyle(color: Colors.white38),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: supplierController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                        labelText: "Supplier / Hatchery",
                        labelStyle: TextStyle(color: Colors.white70),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: supplierPhoneController,
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(color: Colors.white),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                        labelText: "Supplier Phone",
                        labelStyle: TextStyle(color: Colors.white70),
                        hintText: AppLocalizations.of(context)!.enter10DigitNum,
                        hintStyle: TextStyle(color: Colors.white38),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(AppLocalizations.of(context)!.arrivalDateLabel, style: TextStyle(color: Colors.white70)),
                        TextButton(
                          onPressed: () async {
                            final DateTime? picked = await showDatePicker(
                              context: context,
                              initialDate: DateTime.now(),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2030),
                              builder: (context, child) {
                                return Theme(
                                  data: ThemeData.dark().copyWith(
                                    colorScheme: const ColorScheme.dark(
                                      primary: AppColors.primary,
                                      onPrimary: Colors.black,
                                      surface: Color(0xFF131F24),
                                      onSurface: Colors.white,
                                    ), dialogTheme: DialogThemeData(backgroundColor: const Color(0xFF0A0F12)),
                                  ),
                                  child: child!,
                                );
                              },
                            );
                            if (picked != null) {
                              setDialogState(() {
                                selectedDate = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
                              });
                            }
                          },
                          child: Text(selectedDate, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(AppLocalizations.of(context)!.arrivalTimeLabel, style: TextStyle(color: Colors.white70)),
                        TextButton(
                          onPressed: () async {
                            final TimeOfDay? picked = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay.now(),
                              builder: (context, child) {
                                return Theme(
                                  data: ThemeData.dark().copyWith(
                                    colorScheme: const ColorScheme.dark(
                                      primary: AppColors.primary,
                                      onPrimary: Colors.black,
                                      surface: Color(0xFF131F24),
                                      onSurface: Colors.white,
                                    ), dialogTheme: DialogThemeData(backgroundColor: const Color(0xFF0A0F12)),
                                  ),
                                  child: child!,
                                );
                              },
                            );
                            if (picked != null) {
                              setDialogState(() {
                                final hour = picked.hourOfPeriod == 0 ? 12 : picked.hourOfPeriod;
                                final period = picked.period == DayPeriod.am ? "AM" : "PM";
                                selectedTime = "${hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')} $period";
                              });
                            }
                          },
                          child: Text(selectedTime, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(AppLocalizations.of(context)!.cancelBtn, style: TextStyle(color: Colors.white54)),
                ),
                TextButton(
                  onPressed: () async {
                    final farm = farmController.text.trim();
                    final batch = batchController.text.trim();
                    final birds = int.tryParse(birdsController.text.trim()) ?? 0;
                    final supplier = supplierController.text.trim();
                    final phone = supplierPhoneController.text.trim();

                    if (farm.isEmpty || batch.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("Farm Name and Batch Name cannot be empty"),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                      return;
                    }
                    if (phone.isNotEmpty && phone.length != 10) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("Please enter a valid 10-digit phone number"),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                      return;
                    }

                    Navigator.pop(context);

                    final newBatchData = {
                      'farm_name': farm,
                      'active_batch': batch,
                      'starting_birds': birds,
                      'supplier': supplier,
                      'supplier_phone': phone,
                      'batch_arrival': selectedDate,
                      'arrival_time': selectedTime,
                    };

                    await _startNewBatch(newBatchData);
                  },
                  child: Text(AppLocalizations.of(context)!.startBtn, style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _startNewBatch(Map<String, dynamic> data) async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final newBatchData = {
          'user_id': user.id,
          'farm_name': data['farm_name'],
          'active_batch': data['active_batch'],
          'batch_arrival': data['batch_arrival'],
          'arrival_time': data['arrival_time'],
          'starting_birds': data['starting_birds'],
          'supplier': data['supplier'],
          'supplier_phone': data['supplier_phone'],
        };

        await Supabase.instance.client
            .from('batches')
            .insert(newBatchData);

        await _fetchDashboardData();

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.newBatchStarted),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    } catch (e) {
      debugPrint("Error starting new batch: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("${AppLocalizations.of(context)!.errorStartingBatch} $e"),
          backgroundColor: Colors.redAccent,
        ),
      );

      // Local fallback in case database query fails
      setState(() {
        _dashboardData?['farm_name'] = data['farm_name'];
        _dashboardData?['active_batch'] = data['active_batch'];
        _dashboardData?['batch_arrival'] = data['batch_arrival'];
        _dashboardData?['arrival_time'] = data['arrival_time'];
        _dashboardData?['starting_birds'] = data['starting_birds'];
        _dashboardData?['current_birds'] = data['starting_birds'];
        _dashboardData?['supplier'] = data['supplier'];
        _dashboardData?['supplier_phone'] = data['supplier_phone'];
      });
    }
  }

  Future<void> _fetchDailyHistory() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final response = await Supabase.instance.client
            .from('daily_logs')
            .select()
            .eq('user_id', user.id)
            .eq('batch_name', _dashboardData?['active_batch'] ?? 'ALPHA-01')
            .order('day', ascending: false);

        if (mounted) {
          setState(() {
            _dailyLogsHistory = List<Map<String, dynamic>>.from(response);
          });
          _updateDashboardMetrics();
        }
      }
    } catch (e) {
      debugPrint("Error fetching history: $e");
    }
  }

  void _updateDashboardMetrics() {
    if (_dashboardData == null) return;

    int totalMortality = 0;
    double totalFeed = 0.0;
    double totalWater = 0.0;
    double latestWeight = 0.0;
    int todayMortality = 0;
    double todayFeed = 0.0;
    double todayWater = 0.0;

    final currentDay = _calculateCurrentDay();

    for (var log in _dailyLogsHistory) {
      final logDay = log['day'] as int;
      final logMortality = (log['mortality'] ?? 0) as int;
      final logFeed = ((log['feed_qty'] ?? 0.0) as num).toDouble();
      final logWater = ((log['water_qty'] ?? 0.0) as num).toDouble();
      final logWeight = ((log['avg_weight'] ?? 0.0) as num).toDouble();

      totalMortality += logMortality;
      totalFeed += logFeed;
      totalWater += logWater;

      if (logDay == currentDay) {
        todayMortality = logMortality;
        todayFeed = logFeed;
        todayWater = logWater;
      }

      if (logDay >= 0 && logWeight > 0 && latestWeight == 0.0) {
        latestWeight = logWeight;
      }
    }

    final startingBirds = (_dashboardData!['starting_birds'] as num).toInt();
    final currentBirds = startingBirds - totalMortality;
    final mortalityPercentage = startingBirds > 0 ? (totalMortality / startingBirds * 100).toStringAsFixed(2) : "0.00";

    // Estimate FCR
    double fcr = 0.00;
    if (latestWeight > 0 && currentBirds > 0 && totalFeed > 0 && startingBirds > 0) {
      final initialBiomassKg = (40.0 * startingBirds) / 1000.0;
      final currentBiomassKg = (latestWeight * currentBirds) / 1000.0;
      final biomassGainKg = currentBiomassKg - initialBiomassKg;
      if (biomassGainKg > 0) {
        fcr = totalFeed / biomassGainKg;
      }
    }

    setState(() {
      _dashboardData!['day'] = currentDay;
      _dashboardData!['current_birds'] = currentBirds;
      _dashboardData!['mortality_count'] = totalMortality;
      _dashboardData!['mortality_percentage'] = mortalityPercentage;

      _dashboardData!['mortality']['today'] = todayMortality;
      _dashboardData!['mortality']['total'] = totalMortality;

      _dashboardData!['feed']['today'] = todayFeed;
      _dashboardData!['feed']['total'] = totalFeed;

      _dashboardData!['water']['today'] = todayWater;
      _dashboardData!['water']['total'] = totalWater;

      _dashboardData!['average_weight'] = latestWeight > 0 ? latestWeight : 450.0;
      _dashboardData!['fcr'] = double.parse(fcr.toStringAsFixed(2));
      _dashboardData!['est_fcr'] = double.parse(fcr.toStringAsFixed(2));
    });
  }

  int _calculateCurrentDay() {
    if (_dashboardData != null &&
        _dashboardData!['batch_arrival'] != null &&
        _dashboardData!['batch_arrival'] != "Not Set") {
      try {
        final arrival = DateTime.parse(_dashboardData!['batch_arrival']);
        final now = DateTime.now();
        final arrivalDate = DateTime(arrival.year, arrival.month, arrival.day);
        final todayDate = DateTime(now.year, now.month, now.day);
        final diff = todayDate.difference(arrivalDate).inDays;
        return diff < 0 ? 1 : diff + 1;
      } catch (_) {}
    }

    if (_dailyLogsHistory.isNotEmpty) {
      int maxDay = 1;
      for (var log in _dailyLogsHistory) {
        final d = log['day'] as int? ?? 1;
        if (d > maxDay) {
          maxDay = d;
        }
      }
      return maxDay;
    }

    // Default fallback to day stored in _dashboardData (e.g. Day 12 mockup)
    return _dashboardData?['day'] ?? 1;
  }

  Future<void> _showLogTodayDataDialog(BuildContext context, {int? specificDay, bool isReadOnly = false}) async {
    final currentDay = specificDay ?? _calculateCurrentDay();
    final mortalityController = TextEditingController();
    final feedController = TextEditingController();
    final waterController = TextEditingController();
    final weightController = TextEditingController();

    // Check if we already have log for today to prefill
    for (var log in _dailyLogsHistory) {
      if (log['day'] == currentDay) {
        mortalityController.text = log['mortality']?.toString() ?? '';
        feedController.text = log['feed_qty']?.toString() ?? '';
        waterController.text = log['water_qty']?.toString() ?? '';
        weightController.text = log['avg_weight']?.toString() ?? '';
        break;
      }
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF131F24),
          title: Text(isReadOnly ? "Day $currentDay Data" : "Log Today's Data (Day $currentDay)", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: mortalityController,
                  readOnly: isReadOnly,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                    focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                    labelText: "Mortality Today (dead birds)",
                    labelStyle: TextStyle(color: Colors.white70),
                    hintText: AppLocalizations.of(context)!.eg2,
                    hintStyle: TextStyle(color: Colors.white38),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: feedController,
                  readOnly: isReadOnly,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                    focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                    labelText: "Feed Consumed Today (Kg)",
                    labelStyle: TextStyle(color: Colors.white70),
                    hintText: AppLocalizations.of(context)!.eg45_5,
                    hintStyle: TextStyle(color: Colors.white38),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: waterController,
                  readOnly: isReadOnly,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                    focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                    labelText: "Water Consumed Today (Liters)",
                    labelStyle: TextStyle(color: Colors.white70),
                    hintText: AppLocalizations.of(context)!.eg120,
                    hintStyle: TextStyle(color: Colors.white38),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: weightController,
                  readOnly: isReadOnly,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                    focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                    labelText: "Average Weight Today (grams)",
                    labelStyle: TextStyle(color: Colors.white70),
                    hintText: AppLocalizations.of(context)!.eg450,
                    hintStyle: TextStyle(color: Colors.white38),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            if (isReadOnly)
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(AppLocalizations.of(context)!.closeBtn, style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
              )
            else ...[
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(AppLocalizations.of(context)!.cancelBtn, style: TextStyle(color: Colors.white54)),
              ),
              TextButton(
                onPressed: () async {
                  final mortality = int.tryParse(mortalityController.text.trim()) ?? 0;
                  final feed = double.tryParse(feedController.text.trim()) ?? 0.0;
                  final water = double.tryParse(waterController.text.trim()) ?? 0.0;
                  final weight = double.tryParse(weightController.text.trim()) ?? 0.0;

                  Navigator.pop(context);

                  final logData = {
                    'day': currentDay,
                    'mortality': mortality,
                    'feed_qty': feed,
                    'water_qty': water,
                    'avg_weight': weight,
                  };

                  await _saveDailyLog(logData);
                },
                child: Text(AppLocalizations.of(context)!.saveBtn, style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
              ),
            ]
          ],
        );
      },
    );
  }

  Future<void> _saveDailyLog(Map<String, dynamic> data) async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final logData = {
          'user_id': user.id,
          'batch_name': _dashboardData?['active_batch'] ?? 'ALPHA-01',
          'day': data['day'],
          'mortality': data['mortality'],
          'feed_qty': data['feed_qty'],
          'water_qty': data['water_qty'],
          'avg_weight': data['avg_weight'],
        };

        // Check if log already exists for this day and user
        final existing = await Supabase.instance.client
            .from('daily_logs')
            .select('id')
            .eq('user_id', user.id)
            .eq('batch_name', logData['batch_name'] as String)
            .eq('day', logData['day'] as int)
            .maybeSingle();

        if (existing != null) {
          await Supabase.instance.client
              .from('daily_logs')
              .update(logData)
              .eq('id', existing['id']);
        } else {
          await Supabase.instance.client
              .from('daily_logs')
              .insert(logData);
        }

        await _fetchDailyHistory();
        
        // Trigger mortality notification if enabled and >5%
        if (_alertMortality && data['mortality'] != null && mounted) {
          final startingBirds = _dashboardData?['starting_birds'] as int? ?? 1;
          final currentMortality = data['mortality'] as int;
          if (startingBirds > 0 && (currentMortality / startingBirds) > 0.05) {
            NotificationService().showNotification(
              id: 1,
              title: AppLocalizations.of(context)!.mortalityWarningAlerts,
              body: "${AppLocalizations.of(context)!.mortalityWarningAlerts} ($currentMortality)",
            );
          }
        }
      }
    } catch (e) {
      debugPrint("Error saving daily log: $e");

      // Local fallback in case database query fails
      setState(() {
        final index = _dailyLogsHistory.indexWhere((element) => element['day'] == data['day']);
        if (index != -1) {
          _dailyLogsHistory[index] = data;
        } else {
          _dailyLogsHistory.insert(0, data);
        }
      });
      _updateDashboardMetrics();
    }
  }

  Future<void> _loadRecycledLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final String? recycledData = prefs.getString('recycle_bin_logs');
    if (recycledData != null) {
      try {
        final List<dynamic> decoded = jsonDecode(recycledData);
        setState(() {
          _recycledLogs = decoded.cast<Map<String, dynamic>>();
        });
      } catch (e) {
        debugPrint("Error loading recycle bin: $e");
      }
    }

    final String? recycledFeedData = prefs.getString('recycle_bin_feed_logs');
    if (recycledFeedData != null) {
      try {
        final List<dynamic> decodedFeed = jsonDecode(recycledFeedData);
        setState(() {
          _recycledFeedLogs = decodedFeed.cast<Map<String, dynamic>>();
        });
      } catch (e) {
        debugPrint("Error loading feed recycle bin: $e");
      }
    }
  }

  Future<void> _saveRecycledLogs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('recycle_bin_logs', jsonEncode(_recycledLogs));
  }

  Future<void> _addToRecycleBin(Map<String, dynamic> log) async {
    setState(() {
      _recycledLogs.insert(0, log);
    });
    await _saveRecycledLogs();
  }

  Future<void> _restoreFromRecycleBin(Map<String, dynamic> log) async {
    setState(() {
      _recycledLogs.remove(log);
      _dailyLogsHistory.insert(0, log);
      _dailyLogsHistory.sort((a, b) => (b['day'] as int).compareTo(a['day'] as int));
    });
    await _saveRecycledLogs();
    
    // Attempt to restore to Supabase if possible
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        await Supabase.instance.client.from('daily_logs').insert(log);
      }
    } catch (e) {
      debugPrint("Error restoring to Supabase: $e");
    }
    _updateDashboardMetrics();
  }

  Future<void> _permanentlyDeleteFromBin(Map<String, dynamic> log) async {
    setState(() {
      _recycledLogs.remove(log);
    });
    await _saveRecycledLogs();
  }

  Future<void> _saveRecycledFeedLogs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('recycle_bin_feed_logs', jsonEncode(_recycledFeedLogs));
  }

  Future<void> _addToFeedRecycleBin(Map<String, dynamic> log) async {
    setState(() {
      _recycledFeedLogs.insert(0, log);
    });
    await _saveRecycledFeedLogs();
  }

  Future<void> _restoreFromFeedRecycleBin(Map<String, dynamic> log) async {
    setState(() {
      _recycledFeedLogs.remove(log);
      if (log.containsKey('company')) {
        _feedArrivals.insert(0, log);
      } else {
        _feedDistributions.insert(0, log);
      }
    });
    await _saveRecycledFeedLogs();
    
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        if (log.containsKey('company')) {
          await Supabase.instance.client.from('feed_arrivals').insert(log);
        } else {
          await Supabase.instance.client.from('feed_distributions').insert(log);
        }
      }
    } catch (e) {
      debugPrint("Error restoring feed log to Supabase: $e");
    }
  }

  Future<void> _permanentlyDeleteFromFeedBin(Map<String, dynamic> log) async {
    setState(() {
      _recycledFeedLogs.remove(log);
    });
    await _saveRecycledFeedLogs();
  }

  Future<void> _fetchFeedLogs() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final arrivalsRes = await Supabase.instance.client
            .from('feed_arrivals')
            .select()
            .eq('user_id', user.id)
            .order('created_at', ascending: false);
        if (mounted) {
          setState(() {
            _feedArrivals = List<Map<String, dynamic>>.from(arrivalsRes);
          });
        }

        final distRes = await Supabase.instance.client
            .from('feed_distributions')
            .select()
            .eq('user_id', user.id)
            .order('created_at', ascending: false);
        if (mounted) {
          setState(() {
            _feedDistributions = List<Map<String, dynamic>>.from(distRes);
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching feed logs: $e");
    }
  }

  Future<void> _showAddFeedArrivalDialog(BuildContext context) async {
    final dateController = TextEditingController(
      text: "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}"
    );
    final timeController = TextEditingController(
      text: TimeOfDay.now().format(context)
    );
    final companyController = TextEditingController();
    final companyEmailController = TextEditingController();
    final bagsController = TextEditingController(text: "1");
    final rateController = TextEditingController(text: "1500");
    
    String feedType = 'Starter';
    String bagSize = '50';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF131F24),
              title: Text(AppLocalizations.of(context)!.newFeedArrivalTitle, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: dateController,
                      readOnly: true,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2962FF))),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2962FF))),
                        labelText: "Arrival Date",
                        labelStyle: TextStyle(color: Colors.white70),
                        suffixIcon: Icon(Icons.calendar_today, color: Color(0xFF2962FF)),
                      ),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            dateController.text = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: timeController,
                      readOnly: true,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2962FF))),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2962FF))),
                        labelText: "Arrival Time",
                        labelStyle: TextStyle(color: Colors.white70),
                        suffixIcon: Icon(Icons.access_time, color: Color(0xFF2962FF)),
                      ),
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            timeController.text = picked.format(context);
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: companyController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2962FF))),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2962FF))),
                        labelText: "Feed Company / Brand",
                        labelStyle: TextStyle(color: Colors.white70),
                        hintText: AppLocalizations.of(context)!.egGodrej,
                        hintStyle: TextStyle(color: Colors.white38),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: companyEmailController,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2962FF))),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2962FF))),
                        labelText: "Company Email",
                        labelStyle: TextStyle(color: Colors.white70),
                        hintText: "example@company.com",
                        hintStyle: TextStyle(color: Colors.white38),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: feedType,
                      dropdownColor: const Color(0xFF131F24),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2962FF))),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2962FF))),
                        labelText: "Feed Type",
                        labelStyle: TextStyle(color: Colors.white70),
                      ),
                      items: ['Pre-starter', 'Starter', 'Grower', 'Finisher']
                          .map((type) => DropdownMenuItem(
                                value: type,
                                child: Text(type),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            feedType = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: bagSize,
                      dropdownColor: const Color(0xFF131F24),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2962FF))),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2962FF))),
                        labelText: "Bag Size (Kg)",
                        labelStyle: TextStyle(color: Colors.white70),
                      ),
                      items: ['25', '50', '75', '100']
                          .map((size) => DropdownMenuItem(
                                value: size,
                                child: Text("$size ${AppLocalizations.of(context)!.kgLabel}"),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            bagSize = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: bagsController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2962FF))),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2962FF))),
                        labelText: "Number of Bags",
                        labelStyle: TextStyle(color: Colors.white70),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: rateController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2962FF))),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2962FF))),
                        labelText: "Rate per Bag (₹)",
                        labelStyle: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(AppLocalizations.of(context)!.cancelBtn, style: TextStyle(color: Colors.white54)),
                ),
                TextButton(
                  onPressed: () async {
                    final emailText = companyEmailController.text.trim();
                    final emailValid = RegExp(r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)*$").hasMatch(emailText);
                    if (!emailValid) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Please enter a valid Company Email"), backgroundColor: Colors.redAccent),
                      );
                      return;
                    }

                    final bags = int.tryParse(bagsController.text.trim()) ?? 1;
                    final size = int.tryParse(bagSize) ?? 50;
                    final rate = double.tryParse(rateController.text.trim()) ?? 1500.0;
                    
                    String companyFinal = companyController.text.trim().isNotEmpty ? companyController.text.trim() : 'Generic';
                    if (emailText.isNotEmpty) {
                      companyFinal += " ($emailText)";
                    }

                    final logData = {
                      'date': dateController.text,
                      'time': timeController.text,
                      'company': companyFinal,
                      'feed_type': feedType,
                      'bag_size': size,
                      'bags_count': bags,
                      'rate_per_bag': rate,
                      'total_amount': bags * rate,
                    };
                    
                    Navigator.pop(context);
                    await _saveFeedArrival(logData);
                  },
                  child: Text(AppLocalizations.of(context)!.saveBtn, style: TextStyle(color: Color(0xFF2962FF), fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showDistributeFeedDialog(BuildContext context) async {
    final dateController = TextEditingController(
      text: "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}"
    );
    final timeController = TextEditingController(
      text: TimeOfDay.now().format(context)
    );
    final farmerController = TextEditingController();
    final farmerMobileController = TextEditingController();
    final bagsController = TextEditingController(text: "1");
    final rateController = TextEditingController(text: "1600");
    
    String feedType = 'Starter';
    String bagSize = '50';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF131F24),
              title: Text(AppLocalizations.of(context)!.giveFeedToFarmerTitle, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: dateController,
                      readOnly: true,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C4DFF))),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C4DFF))),
                        labelText: "Issue Date",
                        labelStyle: TextStyle(color: Colors.white70),
                        suffixIcon: Icon(Icons.calendar_today, color: Color(0xFF7C4DFF)),
                      ),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            dateController.text = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: timeController,
                      readOnly: true,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C4DFF))),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C4DFF))),
                        labelText: "Issue Time",
                        labelStyle: TextStyle(color: Colors.white70),
                        suffixIcon: Icon(Icons.access_time, color: Color(0xFF7C4DFF)),
                      ),
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            timeController.text = picked.format(context);
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: farmerController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C4DFF))),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C4DFF))),
                        labelText: "Farmer Name",
                        labelStyle: TextStyle(color: Colors.white70),
                        hintText: AppLocalizations.of(context)!.enterFarmerName,
                        hintStyle: TextStyle(color: Colors.white38),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: farmerMobileController,
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C4DFF))),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C4DFF))),
                        labelText: "Farmer Mobile Number",
                        labelStyle: TextStyle(color: Colors.white70),
                        hintText: "Enter 10-digit mobile number",
                        hintStyle: TextStyle(color: Colors.white38),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: feedType,
                      dropdownColor: const Color(0xFF131F24),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C4DFF))),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C4DFF))),
                        labelText: "Feed Type",
                        labelStyle: TextStyle(color: Colors.white70),
                      ),
                      items: ['Pre-starter', 'Starter', 'Grower', 'Finisher']
                          .map((type) => DropdownMenuItem(
                                value: type,
                                child: Text(type),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            feedType = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: bagSize,
                      dropdownColor: const Color(0xFF131F24),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C4DFF))),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C4DFF))),
                        labelText: "Bag Size (Kg)",
                        labelStyle: TextStyle(color: Colors.white70),
                      ),
                      items: ['25', '50', '75', '100']
                          .map((size) => DropdownMenuItem(
                                value: size,
                                child: Text("$size ${AppLocalizations.of(context)!.kgLabel}"),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            bagSize = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: bagsController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C4DFF))),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C4DFF))),
                        labelText: "Number of Bags",
                        labelStyle: TextStyle(color: Colors.white70),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: rateController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C4DFF))),
                        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF7C4DFF))),
                        labelText: "Rate per Bag (₹)",
                        labelStyle: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(AppLocalizations.of(context)!.cancelBtn, style: TextStyle(color: Colors.white54)),
                ),
                TextButton(
                  onPressed: () async {
                    final mobileText = farmerMobileController.text.trim();
                    if (mobileText.isNotEmpty) {
                      final mobileValid = RegExp(r"^[0-9]{10}$").hasMatch(mobileText);
                      if (!mobileValid) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Please enter a valid 10-digit Mobile Number"), backgroundColor: Colors.redAccent),
                        );
                        return;
                      }
                    }

                    final bags = int.tryParse(bagsController.text.trim()) ?? 1;
                    final size = int.tryParse(bagSize) ?? 50;
                    final rate = double.tryParse(rateController.text.trim()) ?? 1600.0;
                    
                    String farmerFinal = farmerController.text.trim().isNotEmpty ? farmerController.text.trim() : 'Unknown Farmer';
                    if (mobileText.isNotEmpty) {
                      farmerFinal += " ($mobileText)";
                    }

                    final logData = {
                      'date': dateController.text,
                      'time': timeController.text,
                      'farmer': farmerFinal,
                      'feed_type': feedType,
                      'bag_size': size,
                      'bags_count': bags,
                      'rate_per_bag': rate,
                      'total_amount': bags * rate,
                    };
                    
                    Navigator.pop(context);
                    await _saveFeedDistribution(logData);
                  },
                  child: Text(AppLocalizations.of(context)!.saveBtn, style: TextStyle(color: Color(0xFF7C4DFF), fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _saveFeedArrival(Map<String, dynamic> data) async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final logData = {
          'user_id': user.id,
          'date': data['date'],
          'time': data['time'],
          'company': data['company'],
          'feed_type': data['feed_type'],
          'bag_size': data['bag_size'],
          'bags_count': data['bags_count'],
          'rate_per_bag': data['rate_per_bag'],
          'total_amount': data['total_amount'],
        };
        await Supabase.instance.client.from('feed_arrivals').insert(logData);
      }
    } catch (e) {
      debugPrint("Error saving feed arrival: $e");
    } finally {
      setState(() {
        _feedArrivals.insert(0, data);
      });
    }
  }

  Future<void> _saveFeedDistribution(Map<String, dynamic> data) async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        final logData = {
          'user_id': user.id,
          'date': data['date'],
          'time': data['time'],
          'farmer_name': data['farmer'],
          'feed_type': data['feed_type'],
          'bag_size': data['bag_size'],
          'bags_count': data['bags_count'],
          'rate_per_bag': data['rate_per_bag'],
          'total_amount': data['total_amount'],
        };
        await Supabase.instance.client.from('feed_distributions').insert(logData);
      }
    } catch (e) {
      debugPrint("Error saving feed distribution: $e");
    } finally {
      setState(() {
        _feedDistributions.insert(0, data);
      });
    }
  }
  Future<void> _showRecycleBinDialog(BuildContext context) async {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final hasBatchLogs = _recycledLogs.isNotEmpty;
            final hasFeedLogs = _recycledFeedLogs.isNotEmpty;
            
            return AlertDialog(
              backgroundColor: const Color(0xFF131F24),
              title: const Row(
                children: [
                  Icon(Icons.delete_outline, color: Colors.white, size: 24),
                  SizedBox(width: 8),
                  Text("Recycle Bin", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                height: 450,
                child: (!hasBatchLogs && !hasFeedLogs)
                    ? const Center(
                        child: Text(
                          "Recycle Bin is empty.",
                          style: TextStyle(color: Colors.white54, fontSize: 16),
                        ),
                      )
                    : SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (hasBatchLogs) ...[
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8.0),
                                child: Text(
                                  "BATCH HISTORY LOGS",
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ),
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _recycledLogs.length,
                                separatorBuilder: (context, index) => const Divider(color: Colors.white12),
                                itemBuilder: (context, index) {
                                  final log = _recycledLogs[index];
                                  final day = log['day'];
                                  final mortality = log['mortality'] ?? 0;
                                  final feed = log['feed_qty'] ?? 0.0;
                                  final water = log['water_qty'] ?? 0.0;
                                  
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text("DAY $day", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                    subtitle: Text(
                                      "Mortality: $mortality • Feed: ${feed}kg • Water: ${water}L",
                                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.restore, color: Colors.greenAccent),
                                          tooltip: "Restore",
                                          onPressed: () async {
                                            final messenger = ScaffoldMessenger.of(context);
                                            await _restoreFromRecycleBin(log);
                                            setDialogState(() {});
                                            setState(() {});
                                            messenger.showSnackBar(
                                              const SnackBar(content: Text("Log Restored successfully!"), backgroundColor: Colors.green),
                                            );
                                          },
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.close, color: Colors.redAccent),
                                          tooltip: "Delete Permanently",
                                          onPressed: () async {
                                            final messenger = ScaffoldMessenger.of(context);
                                            await _permanentlyDeleteFromBin(log);
                                            setDialogState(() {});
                                            setState(() {});
                                            messenger.showSnackBar(
                                              const SnackBar(content: Text("Log deleted permanently."), backgroundColor: Colors.redAccent),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                            if (hasBatchLogs && hasFeedLogs) const Divider(color: Colors.white24, height: 24),
                            if (hasFeedLogs) ...[
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8.0),
                                child: Text(
                                  "FEED LOGISTICS LOGS",
                                  style: TextStyle(
                                    color: Colors.blue,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ),
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _recycledFeedLogs.length,
                                separatorBuilder: (context, index) => const Divider(color: Colors.white12),
                                itemBuilder: (context, index) {
                                  final log = _recycledFeedLogs[index];
                                  final isArrival = log.containsKey('company');
                                  final titleStr = isArrival ? "Feed Arrival" : "Feed Distribution";
                                  final descStr = isArrival ? log['company'] : log['farmer_name'] ?? 'Farmer';
                                  final feedType = log['feed_type'] ?? '';
                                  final bagsCount = log['bags_count'] ?? 0;
                                  
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(titleStr, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                    subtitle: Text(
                                      "$descStr ($feedType) • $bagsCount Bags • ${log['date']}",
                                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.restore, color: Colors.greenAccent),
                                          tooltip: "Restore",
                                          onPressed: () async {
                                            final messenger = ScaffoldMessenger.of(context);
                                            await _restoreFromFeedRecycleBin(log);
                                            setDialogState(() {});
                                            setState(() {});
                                            messenger.showSnackBar(
                                              const SnackBar(content: Text("Feed log restored!"), backgroundColor: Colors.green),
                                            );
                                          },
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.close, color: Colors.redAccent),
                                          tooltip: "Delete Permanently",
                                          onPressed: () async {
                                            final messenger = ScaffoldMessenger.of(context);
                                            await _permanentlyDeleteFromFeedBin(log);
                                            setDialogState(() {});
                                            setState(() {});
                                            messenger.showSnackBar(
                                              const SnackBar(content: Text("Log deleted permanently."), backgroundColor: Colors.redAccent),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Close", style: TextStyle(color: Colors.white54)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: const Color(0xFF0A0F12),
      body: Stack(
        children: [
          // Background Effects
          const AnimatedBackground(child: SizedBox.expand()),
          
          // Content based on selected tab
          SafeArea(
            child: _buildBodyContent(),
          ),

          // Bottom Navigation
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: FadeInUp(
              delay: const Duration(milliseconds: 800),
              child: DashboardBottomNav(
                currentIndex: _currentIndex,
                onTap: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyContent() {
    switch (_currentIndex) {
      case 1:
        return const PlannerFormScreen();
      case 4:
        return _buildProfileTab();
      case 0:
      default:
        return _buildDashboardTab();
    }
  }

  Widget _buildDashboardTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 20, bottom: 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 30),
          FadeInUp(delay: const Duration(milliseconds: 200), child: _buildMainFarmCard()),
          const SizedBox(height: 24),
          FadeInUp(
            delay: const Duration(milliseconds: 300),
            child: NeonButton(
              text: "START NEW BATCH",
              onPressed: () => _showStartNewBatchDialog(context),
            ),
          ),
          const SizedBox(height: 16),
          FadeInUp(
            delay: const Duration(milliseconds: 400),
            child: GradientButton(
              text: "LOG TODAY'S DATA (DAY ${_calculateCurrentDay()})",
              icon: Icons.add,
              onPressed: () => _showLogTodayDataDialog(context),
            ),
          ),
          const SizedBox(height: 16),
          FadeInUp(
            delay: const Duration(milliseconds: 500),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E282C),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: const BorderSide(color: Color(0xFF2962FF), width: 1.5),
                      ),
                      elevation: 4,
                    ),
                    icon: const Icon(Icons.download, color: Color(0xFF2962FF), size: 20),
                    label: const Text(
                      "ADD NEW FEED",
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 0.5),
                    ),
                    onPressed: () => _showAddFeedArrivalDialog(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E282C),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: const BorderSide(color: Color(0xFF7C4DFF), width: 1.5),
                      ),
                      elevation: 4,
                    ),
                    icon: const Icon(Icons.upload, color: Color(0xFF7C4DFF), size: 20),
                    label: const Text(
                      "GIVE TO FARMER",
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 0.5),
                    ),
                    onPressed: () => _showDistributeFeedDialog(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          _buildAnalyticsSection(),
          const SizedBox(height: 30),
          _buildBatchHistorySection(),
          _buildFeedHistorySection(),
        ],
      ),
    );
  }


  void _showFarmDetailsDialog() {
    final nameController = TextEditingController(text: _dashboardData?['farm_name'] ?? 'DETHE PATIL FARMING');
    final locationController = TextEditingController(text: _farmLocation);
    final sizeController = TextEditingController(text: _farmSize.toString());
    final capacityController = TextEditingController(text: _farmCapacity.toString());
    String tempType = _farmingType;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF131F24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              const Icon(Icons.warehouse, color: Colors.orange),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  AppLocalizations.of(context)!.farmDetails,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: "Farm Name",
                    labelStyle: TextStyle(color: Colors.white70),
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.orange)),
                    focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.orange)),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: locationController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: "Location (City, State)",
                    labelStyle: TextStyle(color: Colors.white70),
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.orange)),
                    focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.orange)),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: sizeController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: "Farm Size",
                          labelStyle: TextStyle(color: Colors.white70),
                          enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.orange)),
                          focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.orange)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    DropdownButton<String>(
                      value: _farmSizeUnit,
                      dropdownColor: const Color(0xFF131F24),
                      style: const TextStyle(color: Colors.white),
                      items: ['Acres', 'Sq Ft', 'Guntas']
                          .map((unit) => DropdownMenuItem(value: unit, child: Text(unit)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            _farmSizeUnit = val;
                          });
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: capacityController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: "Total Capacity (Birds)",
                    labelStyle: TextStyle(color: Colors.white70),
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.orange)),
                    focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.orange)),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: tempType,
                  dropdownColor: const Color(0xFF131F24),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: "Farming Type",
                    labelStyle: TextStyle(color: Colors.white70),
                    enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.orange)),
                  ),
                  items: ['Broiler', 'Layer', 'Breeder']
                      .map((type) => DropdownMenuItem(value: type, child: Text(type)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      tempType = val;
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppLocalizations.of(context)!.cancelBtn, style: TextStyle(color: Colors.white54)),
            ),
            TextButton(
              onPressed: () async {
                setState(() {
                  _dashboardData?['farm_name'] = nameController.text.trim();
                  _farmLocation = locationController.text.trim();
                  _farmSize = double.tryParse(sizeController.text) ?? _farmSize;
                  _farmCapacity = int.tryParse(capacityController.text) ?? _farmCapacity;
                  _farmingType = tempType;
                });
                await _saveFarmDetails();
                await _saveBatchData();
                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(AppLocalizations.of(context)!.farmDetailsSaved)),
                );
              },
              child: Text(AppLocalizations.of(context)!.saveBtn, style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  void _showSubscriptionBillingDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF131F24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(Icons.payment, color: Colors.blue),
            const SizedBox(width: 8),
            Text(AppLocalizations.of(context)!.subscriptionTitle, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: _isPremium 
                    ? const LinearGradient(
                        colors: [Color(0xFF2962FF), Color(0xFF00E5FF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : LinearGradient(
                        colors: [Colors.grey.shade800, Colors.grey.shade900],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppLocalizations.of(context)!.flockAiPremium, style: TextStyle(color: _isPremium ? Colors.black : Colors.white70, fontWeight: FontWeight.w900, letterSpacing: 1.0, fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(
                      _isPremium ? AppLocalizations.of(context)!.proPlanActive : "FREE PLAN - ACTIVE", 
                      style: TextStyle(color: _isPremium ? Colors.black87 : Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _isPremium ? "Renewal Date: Lifetime Access" : "Upgrade to unlock Pro features", 
                      style: TextStyle(color: _isPremium ? Colors.black54 : Colors.white38, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _isPremium ? AppLocalizations.of(context)!.premiumFeaturesActive : "Unlock Pro Features:", 
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(_isPremium ? Icons.check : Icons.lock_outline, color: _isPremium ? AppColors.primary : Colors.white38, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(AppLocalizations.of(context)!.unlimitedVet, style: TextStyle(color: _isPremium ? Colors.white70 : Colors.white38, fontSize: 12))),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(_isPremium ? Icons.check : Icons.lock_outline, color: _isPremium ? AppColors.primary : Colors.white38, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(AppLocalizations.of(context)!.liveBroilerRates, style: TextStyle(color: _isPremium ? Colors.white70 : Colors.white38, fontSize: 12))),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(_isPremium ? Icons.check : Icons.lock_outline, color: _isPremium ? AppColors.primary : Colors.white38, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(AppLocalizations.of(context)!.exportLogsPdf, style: TextStyle(color: _isPremium ? Colors.white70 : Colors.white38, fontSize: 12))),
                ],
              ),
              const SizedBox(height: 20),
              const Text("Billing History:", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 12)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_isPremium ? "One-Time Purchase" : "No transactions", style: const TextStyle(color: Colors.white38, fontSize: 12)),
                  Text(
                    _isPremium ? "₹999.00 - Paid" : "₹0.00", 
                    style: TextStyle(color: _isPremium ? AppColors.primary : Colors.white38, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.closeBtn, style: const TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            onPressed: () {
              Navigator.pop(context);
              if (!_isPremium) {
                _startPremiumPaymentFlow();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("You already have Lifetime Pro access!")),
                );
              }
            },
            child: Text(_isPremium ? AppLocalizations.of(context)!.managePlanBtn : "Upgrade Plan", style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showAskAIVetDialog() {
    if (!_isPremium) {
      _showPremiumLockedDialog(
        featureName: "Ask AI Vet",
        featureDescription: "Get a virtual poultry health assistant recommendations based on your symptoms (respiratory, FCR, loose motions, low intake).",
      );
      return;
    }
    final chatController = TextEditingController();
    final scrollController = ScrollController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setChatState) {
          // Auto scroll to bottom
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (scrollController.hasClients) {
              scrollController.jumpTo(scrollController.position.maxScrollExtent);
            }
          });

          return AlertDialog(
            backgroundColor: const Color(0xFF131F24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                Icon(Icons.smart_toy, color: Colors.cyanAccent),
                SizedBox(width: 8),
                Text("Ask AI Vet", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ],
            ),
            content: Container(
              width: double.maxFinite,
              constraints: BoxConstraints(
                maxHeight: min(400.0, MediaQuery.of(context).size.height * 0.45),
              ),
              child: Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      itemCount: _aiVetMessages.length,
                      itemBuilder: (context, index) {
                        final msg = _aiVetMessages[index];
                        final isBot = msg['sender'] == 'bot';
                        return Align(
                          alignment: isBot ? Alignment.centerLeft : Alignment.centerRight,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isBot ? const Color(0xFF1E282C) : AppColors.primary.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(16),
                                topRight: const Radius.circular(16),
                                bottomLeft: isBot ? const Radius.circular(0) : const Radius.circular(16),
                                bottomRight: isBot ? const Radius.circular(16) : const Radius.circular(0),
                              ),
                              border: Border.all(color: isBot ? Colors.white10 : AppColors.primary.withValues(alpha: 0.3)),
                            ),
                            child: Text(
                              msg['text'] ?? '',
                              style: const TextStyle(color: Colors.white, fontSize: 13),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: chatController,
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          decoration: InputDecoration(
                            hintText: "Type poultry symptoms...",
                            hintStyle: const TextStyle(color: Colors.white24),
                            filled: true,
                            fillColor: const Color(0xFF0A0F12),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.send, color: AppColors.primary),
                        onPressed: () {
                          final text = chatController.text.trim();
                          if (text.isEmpty) return;

                          setChatState(() {
                            _aiVetMessages.add({'sender': 'user', 'text': text});
                            _aiVetMessages.add({'sender': 'bot', 'text': 'Thinking...'});
                          });
                          chatController.clear();

                          Future.delayed(const Duration(milliseconds: 1000), () {
                            String response = "Thank you for the details. Please ensure clean water supply, keep ventilation optimal, and sanitize feeders. If symptoms worsen, call local vet immediately.";
                            final lowerText = text.toLowerCase();

                            if (lowerText.contains("cough") || lowerText.contains("sneeze") || lowerText.contains("cold") || lowerText.contains("breathing") || lowerText.contains("respiratory")) {
                              response = "Respiratory sounds or coughing could indicate CRD (Chronic Respiratory Disease) or Infectious Bronchitis. Ensure proper ventilation, reduce dust levels, and consult a vet for antibiotic treatment if mortality increases.";
                            } else if (lowerText.contains("diarrhea") || lowerText.contains("loose") || lowerText.contains("poop") || lowerText.contains("dung")) {
                              response = "Loose motions or diarrhea in birds is often due to Coccidiosis or Enteritis. Check if litter is wet. You may need to sanitize water lines and give Coccidiostats or electrolytes.";
                            } else if (lowerText.contains("feed") || lowerText.contains("eating") || lowerText.contains("appetite") || lowerText.contains("starv")) {
                              response = "Low feed intake can be caused by heat stress, poor water quality, or disease onset. Check the feed quality for mold, check shed temperature, and ensure fresh water is available.";
                            } else if (lowerText.contains("die") || lowerText.contains("dead") || lowerText.contains("mortality") || lowerText.contains("death")) {
                              response = "Sudden mortality requires urgent autopsy. Keep the dead birds away from the healthy flock immediately. Check for viral symptoms like Ranikhet (Newcastle) or Gumboro disease.";
                            } else if (lowerText.contains("heat") || lowerText.contains("hot") || lowerText.contains("summer")) {
                              response = "To combat heat stress, increase water supply with vitamins and electrolytes, install foggers/coolers, and avoid feeding during the hottest peak hours of the day.";
                            }

                            if (mounted) {
                              setChatState(() {
                                _aiVetMessages.removeLast(); // Remove 'Thinking...'
                                _aiVetMessages.add({'sender': 'bot', 'text': response});
                              });
                            }
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  setChatState(() {
                    _aiVetMessages = [
                      {'sender': 'bot', 'text': 'Hi! I am your Flock AI Vet assistant. How can I help you with your birds today? (You can ask about cough/respiratory, diarrhea/loose motions, low feed intake, sudden mortality, or heat stress)'},
                    ];
                  });
                },
                child: const Text("Reset Chat", style: TextStyle(color: Colors.white54)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(AppLocalizations.of(context)!.closeBtn, style: TextStyle(color: AppColors.primary)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showEditRatesDialog(String state, Map<String, Map<String, dynamic>> allRates, Function(Map<String, dynamic>) onSave) {
    String extractNumber(String val) {
      final match = RegExp(r'[0-9.]+').firstMatch(val);
      return match != null ? match.group(0)! : '';
    }

    final broilerController = TextEditingController(text: extractNumber(allRates[state]!['broiler'].toString()));
    final eggController = TextEditingController(text: extractNumber(allRates[state]!['egg'].toString()));
    final chickController = TextEditingController(text: extractNumber(allRates[state]!['chick'].toString()));
    final trendController = TextEditingController(text: allRates[state]!['trend'].toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A262C),
        title: Text("Edit Rates - $state", style: const TextStyle(color: Colors.white)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: broilerController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: "Broiler Rate (₹/Kg)", labelStyle: TextStyle(color: Colors.white54)),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: eggController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: "Egg Rate (₹/pc)", labelStyle: TextStyle(color: Colors.white54)),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: chickController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: "DOC Rate (₹/pc)", labelStyle: TextStyle(color: Colors.white54)),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: trendController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: "Trend (e.g. +₹2 or Stable)", labelStyle: TextStyle(color: Colors.white54)),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel", style: TextStyle(color: Colors.white54))),
          TextButton(
            onPressed: () async {
              final newRates = {
                "broiler": "₹${broilerController.text}/Kg",
                "egg": "₹${eggController.text}/pc",
                "chick": "₹${chickController.text}/pc",
                "trend": trendController.text,
              };
              allRates[state] = newRates;
              
              final prefs = await SharedPreferences.getInstance();
              prefs.setString('custom_market_rates', jsonEncode(allRates));
              
              onSave(newRates);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
            },
            child: const Text("Save", style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  Future<void> _showLiveMarketRatesDialog() async {
    if (!_isPremium) {
      _showPremiumLockedDialog(
        featureName: "Live Market Rates",
        featureDescription: "Access daily real-time regional broiler, retail egg, and DOC (day-old chick) prices across Maharashtra, Punjab, and other states.",
      );
      return;
    }
    final title = AppLocalizations.of(context)!.liveMarketRatesTitle;
    final closeBtn = AppLocalizations.of(context)!.closeBtn;
    
    final prefs = await SharedPreferences.getInstance();
    String rawRates = prefs.getString('custom_market_rates') ?? '{}';
    Map<String, dynamic> storedRates = {};
    try {
      storedRates = jsonDecode(rawRates);
    } catch(e) {
      // Ignore decoding errors
    }

    final now = DateTime.now();
    final seed = now.year * 10000 + now.month * 100 + now.day;
    final random = Random(seed);

    int getRate(int base, int variance) => base + random.nextInt(variance) - (variance ~/ 2);
    double getEggRate(double base) => base + (random.nextInt(10) - 5) / 10.0;
    
    int trendVal(int index) => random.nextInt(5) - 2 + (index % 2);
    String formatTrend(int val) => val >= 0 ? "+₹$val" : "-₹${val.abs()}";

    final Map<String, Map<String, dynamic>> defaultRates = {
      "Andhra Pradesh": { "broiler": "₹${getRate(115, 10)}/Kg", "egg": "₹${getEggRate(5.3).toStringAsFixed(2)}/pc", "chick": "₹${getRate(41, 6)}/pc", "trend": trendVal(3) == 0 ? "Stable" : formatTrend(trendVal(3)) },
      "Arunachal Pradesh": { "broiler": "₹${getRate(120, 10)}/Kg", "egg": "₹${getEggRate(5.5).toStringAsFixed(2)}/pc", "chick": "₹${getRate(45, 6)}/pc", "trend": formatTrend(trendVal(4)) },
      "Assam": { "broiler": "₹${getRate(118, 10)}/Kg", "egg": "₹${getEggRate(5.4).toStringAsFixed(2)}/pc", "chick": "₹${getRate(43, 6)}/pc", "trend": formatTrend(trendVal(5)) },
      "Bihar": { "broiler": "₹${getRate(110, 10)}/Kg", "egg": "₹${getEggRate(5.0).toStringAsFixed(2)}/pc", "chick": "₹${getRate(38, 6)}/pc", "trend": formatTrend(trendVal(6)) },
      "Chhattisgarh": { "broiler": "₹${getRate(112, 10)}/Kg", "egg": "₹${getEggRate(5.1).toStringAsFixed(2)}/pc", "chick": "₹${getRate(39, 6)}/pc", "trend": formatTrend(trendVal(7)) },
      "Goa": { "broiler": "₹${getRate(125, 10)}/Kg", "egg": "₹${getEggRate(5.8).toStringAsFixed(2)}/pc", "chick": "₹${getRate(48, 6)}/pc", "trend": formatTrend(trendVal(8)) },
      "Gujarat": { "broiler": "₹${getRate(116, 10)}/Kg", "egg": "₹${getEggRate(5.3).toStringAsFixed(2)}/pc", "chick": "₹${getRate(41, 6)}/pc", "trend": formatTrend(trendVal(9)) },
      "Haryana": { "broiler": "₹${getRate(114, 10)}/Kg", "egg": "₹${getEggRate(5.2).toStringAsFixed(2)}/pc", "chick": "₹${getRate(40, 6)}/pc", "trend": formatTrend(trendVal(10)) },
      "Himachal Pradesh": { "broiler": "₹${getRate(122, 10)}/Kg", "egg": "₹${getEggRate(5.6).toStringAsFixed(2)}/pc", "chick": "₹${getRate(46, 6)}/pc", "trend": formatTrend(trendVal(11)) },
      "Jharkhand": { "broiler": "₹${getRate(115, 10)}/Kg", "egg": "₹${getEggRate(5.2).toStringAsFixed(2)}/pc", "chick": "₹${getRate(40, 6)}/pc", "trend": formatTrend(trendVal(12)) },
      "Karnataka": { "broiler": "₹${getRate(120, 10)}/Kg", "egg": "₹${getEggRate(5.6).toStringAsFixed(2)}/pc", "chick": "₹${getRate(44, 6)}/pc", "trend": formatTrend(trendVal(2)) },
      "Kerala": { "broiler": "₹${getRate(130, 10)}/Kg", "egg": "₹${getEggRate(6.0).toStringAsFixed(2)}/pc", "chick": "₹${getRate(50, 6)}/pc", "trend": formatTrend(trendVal(13)) },
      "Madhya Pradesh": { "broiler": "₹${getRate(113, 10)}/Kg", "egg": "₹${getEggRate(5.1).toStringAsFixed(2)}/pc", "chick": "₹${getRate(39, 6)}/pc", "trend": formatTrend(trendVal(14)) },
      "Maharashtra": { "broiler": "₹${getRate(118, 10)}/Kg", "egg": "₹${getEggRate(5.4).toStringAsFixed(2)}/pc", "chick": "₹${getRate(42, 6)}/pc", "trend": formatTrend(trendVal(0)) },
      "Manipur": { "broiler": "₹${getRate(125, 10)}/Kg", "egg": "₹${getEggRate(5.7).toStringAsFixed(2)}/pc", "chick": "₹${getRate(47, 6)}/pc", "trend": formatTrend(trendVal(15)) },
      "Meghalaya": { "broiler": "₹${getRate(124, 10)}/Kg", "egg": "₹${getEggRate(5.6).toStringAsFixed(2)}/pc", "chick": "₹${getRate(46, 6)}/pc", "trend": formatTrend(trendVal(16)) },
      "Mizoram": { "broiler": "₹${getRate(126, 10)}/Kg", "egg": "₹${getEggRate(5.8).toStringAsFixed(2)}/pc", "chick": "₹${getRate(48, 6)}/pc", "trend": formatTrend(trendVal(17)) },
      "Nagaland": { "broiler": "₹${getRate(128, 10)}/Kg", "egg": "₹${getEggRate(5.9).toStringAsFixed(2)}/pc", "chick": "₹${getRate(49, 6)}/pc", "trend": formatTrend(trendVal(18)) },
      "Odisha": { "broiler": "₹${getRate(115, 10)}/Kg", "egg": "₹${getEggRate(5.2).toStringAsFixed(2)}/pc", "chick": "₹${getRate(40, 6)}/pc", "trend": formatTrend(trendVal(19)) },
      "Punjab": { "broiler": "₹${getRate(112, 10)}/Kg", "egg": "₹${getEggRate(5.1).toStringAsFixed(2)}/pc", "chick": "₹${getRate(39, 6)}/pc", "trend": formatTrend(trendVal(1)) },
      "Rajasthan": { "broiler": "₹${getRate(114, 10)}/Kg", "egg": "₹${getEggRate(5.2).toStringAsFixed(2)}/pc", "chick": "₹${getRate(41, 6)}/pc", "trend": formatTrend(trendVal(20)) },
      "Sikkim": { "broiler": "₹${getRate(130, 10)}/Kg", "egg": "₹${getEggRate(6.0).toStringAsFixed(2)}/pc", "chick": "₹${getRate(50, 6)}/pc", "trend": formatTrend(trendVal(21)) },
      "Tamil Nadu": { "broiler": "₹${getRate(122, 10)}/Kg", "egg": "₹${getEggRate(5.5).toStringAsFixed(2)}/pc", "chick": "₹${getRate(45, 6)}/pc", "trend": formatTrend(trendVal(22)) },
      "Telangana": { "broiler": "₹${getRate(118, 10)}/Kg", "egg": "₹${getEggRate(5.4).toStringAsFixed(2)}/pc", "chick": "₹${getRate(42, 6)}/pc", "trend": formatTrend(trendVal(23)) },
      "Tripura": { "broiler": "₹${getRate(125, 10)}/Kg", "egg": "₹${getEggRate(5.7).toStringAsFixed(2)}/pc", "chick": "₹${getRate(47, 6)}/pc", "trend": formatTrend(trendVal(24)) },
      "Uttar Pradesh": { "broiler": "₹${getRate(110, 10)}/Kg", "egg": "₹${getEggRate(5.2).toStringAsFixed(2)}/pc", "chick": "₹${getRate(40, 6)}/pc", "trend": formatTrend(trendVal(4)) },
      "Uttarakhand": { "broiler": "₹${getRate(120, 10)}/Kg", "egg": "₹${getEggRate(5.5).toStringAsFixed(2)}/pc", "chick": "₹${getRate(44, 6)}/pc", "trend": formatTrend(trendVal(25)) },
      "West Bengal": { "broiler": "₹${getRate(116, 10)}/Kg", "egg": "₹${getEggRate(5.3).toStringAsFixed(2)}/pc", "chick": "₹${getRate(41, 6)}/pc", "trend": formatTrend(trendVal(26)) },
      "Andaman and Nicobar Islands": { "broiler": "₹${getRate(135, 10)}/Kg", "egg": "₹${getEggRate(6.5).toStringAsFixed(2)}/pc", "chick": "₹${getRate(55, 6)}/pc", "trend": formatTrend(trendVal(27)) },
      "Chandigarh": { "broiler": "₹${getRate(115, 10)}/Kg", "egg": "₹${getEggRate(5.3).toStringAsFixed(2)}/pc", "chick": "₹${getRate(41, 6)}/pc", "trend": formatTrend(trendVal(28)) },
      "Dadra and Nagar Haveli and Daman and Diu": { "broiler": "₹${getRate(118, 10)}/Kg", "egg": "₹${getEggRate(5.4).toStringAsFixed(2)}/pc", "chick": "₹${getRate(42, 6)}/pc", "trend": formatTrend(trendVal(29)) },
      "Delhi": { "broiler": "₹${getRate(116, 10)}/Kg", "egg": "₹${getEggRate(5.4).toStringAsFixed(2)}/pc", "chick": "₹${getRate(42, 6)}/pc", "trend": formatTrend(trendVal(30)) },
      "Jammu and Kashmir": { "broiler": "₹${getRate(125, 10)}/Kg", "egg": "₹${getEggRate(5.8).toStringAsFixed(2)}/pc", "chick": "₹${getRate(48, 6)}/pc", "trend": formatTrend(trendVal(31)) },
      "Ladakh": { "broiler": "₹${getRate(135, 10)}/Kg", "egg": "₹${getEggRate(6.2).toStringAsFixed(2)}/pc", "chick": "₹${getRate(55, 6)}/pc", "trend": formatTrend(trendVal(32)) },
      "Lakshadweep": { "broiler": "₹${getRate(140, 10)}/Kg", "egg": "₹${getEggRate(7.0).toStringAsFixed(2)}/pc", "chick": "₹${getRate(60, 6)}/pc", "trend": formatTrend(trendVal(33)) },
      "Puducherry": { "broiler": "₹${getRate(120, 10)}/Kg", "egg": "₹${getEggRate(5.5).toStringAsFixed(2)}/pc", "chick": "₹${getRate(44, 6)}/pc", "trend": formatTrend(trendVal(34)) },
    };

    final Map<String, Map<String, dynamic>> ratesByState = {};
    defaultRates.forEach((state, defaults) {
      if (storedRates.containsKey(state)) {
        ratesByState[state] = Map<String, dynamic>.from(storedRates[state]);
      } else {
        ratesByState[state] = defaults;
      }
    });

    String selectedState = "Maharashtra";

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setRatesState) {
          final rates = ratesByState[selectedState]!;
          return AlertDialog(
            backgroundColor: const Color(0xFF131F24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                Icon(Icons.query_stats, color: Colors.amberAccent),
                SizedBox(width: 8),
                Expanded(
                  child: Text(title, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.white54, size: 20),
                  onPressed: () {
                    _showEditRatesDialog(selectedState, ratesByState, (updatedRates) {
                      setRatesState(() {
                        ratesByState[selectedState] = updatedRates;
                      });
                    });
                  },
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Select State/Region:", style: TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A0F12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedState,
                        dropdownColor: const Color(0xFF131F24),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        items: ratesByState.keys.map((st) => DropdownMenuItem(value: st, child: Text(st))).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setRatesState(() {
                              selectedState = val;
                            });
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildRateRow("Broiler (Live)", rates['broiler'].toString(), true),
                  const Divider(color: Colors.white10),
                  _buildRateRow("Egg (Retail)", rates['egg'].toString(), false),
                  const Divider(color: Colors.white10),
                  _buildRateRow("Day Old Chick (DOC)", rates['chick'].toString(), true),
                  const Divider(color: Colors.white10),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.trending_up, color: AppColors.primary, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        "Market Trend today: ${rates['trend']}",
                        style: TextStyle(
                          color: rates['trend'].toString().contains("-") ? Colors.redAccent : AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(closeBtn, style: TextStyle(color: Colors.white54)),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRateRow(String title, String val, bool upward) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(val, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(width: 4),
              Icon(
                upward ? Icons.arrow_upward : Icons.arrow_downward,
                color: upward ? AppColors.primary : Colors.redAccent,
                size: 14,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showInventorySuppliesDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setInvState) => AlertDialog(
          backgroundColor: const Color(0xFF131F24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              Icon(Icons.inventory, color: Colors.brown),
              SizedBox(width: 8),
              Expanded(
                child: Text(AppLocalizations.of(context)!.inventoryManagementTitle, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Feed Stock (Bags):", style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                ..._feedInventory.entries.map((entry) => _buildInventoryCounterRow(entry.key, entry.value, (newVal) {
                  setInvState(() {
                    _feedInventory[entry.key] = newVal;
                    if (_alertFeed && newVal < 15) {
                      NotificationService().showNotification(
                        id: 2,
                        title: AppLocalizations.of(context)!.feedStockReminders,
                        body: "${entry.key} feed stock is low ($newVal bags left)",
                      );
                    }
                  });
                  setState(() {});
                })),
                const SizedBox(height: 16),
                const Text("Medicine Stock (Units):", style: TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                ..._medicineInventory.entries.map((entry) => _buildInventoryCounterRow(entry.key, entry.value, (newVal) {
                  setInvState(() {
                    _medicineInventory[entry.key] = newVal;
                  });
                  setState(() {});
                })),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Done", style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInventoryCounterRow(String name, int val, ValueChanged<int> onChange) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              name,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent, size: 20),
                onPressed: () {
                  if (val > 0) onChange(val - 1);
                },
              ),
              Text("$val", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              IconButton(
                icon: const Icon(Icons.add_circle_outline, color: AppColors.primary, size: 20),
                onPressed: () {
                  onChange(val + 1);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showWeatherAlertsDialog() {
    bool isLoading = true;
    Map<String, dynamic>? weather;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          if (isLoading && weather == null) {
            _fetchWeather(_farmLocation, (data) {
              if (context.mounted) {
                setDialogState(() {
                  weather = data;
                  isLoading = false;
                });
              }
            });
          }

          return AlertDialog(
            backgroundColor: const Color(0xFF131F24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                const Icon(Icons.cloud, color: Colors.lightBlue),
                const SizedBox(width: 8),
                const Text("Weather Alerts", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ],
            ),
            content: SingleChildScrollView(
              child: isLoading
                  ? const SizedBox(
                      height: 150,
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.lightBlue),
                      ),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Location: $_farmLocation",
                          style: const TextStyle(color: Colors.white70, fontSize: 12, fontStyle: FontStyle.italic),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.lightBlue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.lightBlue.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.thermostat, color: Colors.orangeAccent, size: 36),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text("Current Temperature", style: TextStyle(color: Colors.white70, fontSize: 11)),
                                    Text(
                                      "${weather!['temp'].toStringAsFixed(1)}°C - ${weather!['condition']}",
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                                    ),
                                    Text(
                                      "Humidity: ${weather!['humidity']}% | Wind: ${weather!['wind'].toStringAsFixed(1)} km/h",
                                      style: const TextStyle(color: Colors.white54, fontSize: 10),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text("AI Farm Recommendation:", style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 8),
                        Text(
                          _getWeatherRecommendation(
                            (weather!['temp'] as num).toDouble(),
                            (weather!['humidity'] as num).toInt(),
                          ),
                          style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                        ),
                      ],
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("OK", style: TextStyle(color: Colors.lightBlue)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showNotificationsDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setNotifState) => AlertDialog(
          backgroundColor: const Color(0xFF131F24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              Icon(Icons.notifications_active, color: Colors.pink),
              SizedBox(width: 8),
              Text(AppLocalizations.of(context)!.notificationsDialogTitle, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  title: Text(AppLocalizations.of(context)!.mortalityWarningAlerts, style: TextStyle(color: Colors.white, fontSize: 13)),
                  subtitle: Text(AppLocalizations.of(context)!.mortalityWarningDesc, style: TextStyle(color: Colors.white38, fontSize: 10)),
                  value: _alertMortality,
                  activeThumbColor: Colors.pink,
                  onChanged: (val) {
                    setNotifState(() {
                      _alertMortality = val;
                    });
                  },
                ),
                SwitchListTile(
                  title: Text(AppLocalizations.of(context)!.feedStockReminders, style: TextStyle(color: Colors.white, fontSize: 13)),
                  subtitle: Text(AppLocalizations.of(context)!.feedStockDesc, style: TextStyle(color: Colors.white38, fontSize: 10)),
                  value: _alertFeed,
                  activeThumbColor: Colors.pink,
                  onChanged: (val) {
                    setNotifState(() {
                      _alertFeed = val;
                    });
                  },
                ),
                SwitchListTile(
                  title: Text(AppLocalizations.of(context)!.vaccineReminders, style: TextStyle(color: Colors.white, fontSize: 13)),
                  subtitle: Text(AppLocalizations.of(context)!.vaccineDesc, style: TextStyle(color: Colors.white38, fontSize: 10)),
                  value: _alertVaccine,
                  activeThumbColor: Colors.pink,
                  onChanged: (val) {
                    setNotifState(() {
                      _alertVaccine = val;
                    });
                  },
                ),
                SwitchListTile(
                  title: Text(AppLocalizations.of(context)!.dailyPdfReportEmail, style: TextStyle(color: Colors.white, fontSize: 13)),
                  subtitle: Text(AppLocalizations.of(context)!.dailyPdfDesc, style: TextStyle(color: Colors.white38, fontSize: 10)),
                  value: _alertDailyReport,
                  activeThumbColor: Colors.pink,
                  onChanged: (val) {
                    setNotifState(() {
                      _alertDailyReport = val;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(AppLocalizations.of(context)!.notificationSettingsSaved)),
                );
              },
              child: Text(AppLocalizations.of(context)!.saveBtn, style: TextStyle(color: Colors.pink, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  void _showDataExportDialog() {
    if (!_isPremium) {
      _showPremiumLockedDialog(
        featureName: "Data Export",
        featureDescription: "Export polished visual PDF reports with charts and spreadsheets of your detailed batch logs summary.",
      );
      return;
    }
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF131F24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.download, color: Colors.green),
            SizedBox(width: 8),
            Text("Export Data", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Select export format for the current batch Alpha-01 logs summary:", style: TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf, color: Colors.redAccent),
                title: const Text("PDF Report", style: TextStyle(color: Colors.white, fontSize: 14)),
                subtitle: const Text("Polished visual summary with graphs", style: TextStyle(color: Colors.white38, fontSize: 10)),
                onTap: () => _simulateDownload("PDF"),
              ),
              const Divider(color: Colors.white10),
              ListTile(
                leading: const Icon(Icons.table_chart, color: Colors.green),
                title: const Text("Excel Spreadsheet", style: TextStyle(color: Colors.white, fontSize: 14)),
                subtitle: const Text("Detailed tabular data of feed/mortality", style: TextStyle(color: Colors.white38, fontSize: 10)),
                onTap: () => _simulateDownload("Excel"),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.closeBtn, style: TextStyle(color: Colors.white54)),
          ),
        ],
      ),
    );
  }

  void _simulateDownload(String format) {
    Navigator.pop(context);
    double progress = 0.0;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDlState) {
          Future.delayed(const Duration(milliseconds: 300), () {
            if (progress < 1.0) {
              setDlState(() {
                progress += 0.25;
              });
            } else {
              if (!context.mounted) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Success: Batch_Alpha-01_Report.$format downloaded successfully!"),
                  backgroundColor: AppColors.primary,
                ),
              );
            }
          });

          return AlertDialog(
            backgroundColor: const Color(0xFF131F24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Text("Generating $format...", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(value: progress, color: AppColors.primary, backgroundColor: Colors.white10),
                const SizedBox(height: 12),
                Text("${(progress * 100).toInt()}% completed", style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showLanguageSelectionDialog() {
    showDialog(
      context: context,
      builder: (context) => Consumer(
        builder: (context, ref, child) {
          final currentLocale = ref.watch(localeProvider);
          return AlertDialog(
            backgroundColor: const Color(0xFF131F24),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: const Text("Select Language", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildLanguageRadioOption(ref, "English", "en", currentLocale.languageCode == "en"),
                _buildLanguageRadioOption(ref, "हिंदी (Hindi)", "hi", currentLocale.languageCode == "hi"),
                _buildLanguageRadioOption(ref, "मराठी (Marathi)", "mr", currentLocale.languageCode == "mr"),
                _buildLanguageRadioOption(ref, "বাংলা (Bengali)", "bn", currentLocale.languageCode == "bn"),
                _buildLanguageRadioOption(ref, "తెలుగు (Telugu)", "te", currentLocale.languageCode == "te"),
                _buildLanguageRadioOption(ref, "தமிழ் (Tamil)", "ta", currentLocale.languageCode == "ta"),
                _buildLanguageRadioOption(ref, "ગુજરાતી (Gujarati)", "gu", currentLocale.languageCode == "gu"),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(AppLocalizations.of(context)!.closeBtn, style: TextStyle(color: AppColors.primary)),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLanguageRadioOption(WidgetRef ref, String title, String code, bool isSelected) {
    return ListTile(
      title: Text(title, style: TextStyle(color: isSelected ? AppColors.primary : Colors.white)),
      trailing: isSelected ? const Icon(Icons.check_circle, color: AppColors.primary) : null,
      onTap: () {
        ref.read(localeProvider.notifier).setLocale(Locale(code));
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Language changed to $title")),
        );
      },
    );
  }

  void _showHelpSupportDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF131F24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.help_outline, color: Colors.purple),
            SizedBox(width: 8),
            Text("Help & Support", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("FAQs:", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              _buildFAQTile("How do I calculate FCR?", "FCR = Total Feed Consumed (kg) / Total Live Weight (kg). Poultry AI calculates this automatically."),
              _buildFAQTile("What is the ideal mortality limit?", "Typically, standard target mortality should be below 3-5% for a full 40-day batch."),
              const SizedBox(height: 16),
              const Text("Contact us:", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.phone, color: AppColors.primary, size: 16),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => launchUrl(Uri.parse("tel:+919876543210")),
                    child: const Text("+91 98765 43210", style: TextStyle(color: AppColors.primary, fontSize: 12, decoration: TextDecoration.underline)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.email, color: AppColors.primary, size: 16),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => launchUrl(Uri.parse("mailto:support@poultrymanagement.ai")),
                    child: const Text("support@poultrymanagement.ai", style: TextStyle(color: AppColors.primary, fontSize: 12, decoration: TextDecoration.underline)),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.closeBtn, style: TextStyle(color: Colors.white54)),
          ),
        ],
      ),
    );
  }

  Widget _buildFAQTile(String ques, String ans) {
    return ExpansionTile(
      title: Text(ques, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
      iconColor: AppColors.primary,
      collapsedIconColor: Colors.white38,
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text(ans, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ),
      ],
    );
  }

  void _showPrivacyPolicyDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF131F24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.privacy_tip, color: Colors.indigo),
            SizedBox(width: 8),
            Text("Privacy Policy", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Terms and Conditions", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
              SizedBox(height: 8),
              Text(
                "Welcome to Poultry Management AI. We value your farm data security. All records regarding batch health, FCR, feed distribution, and mortality are encrypted and securely stored in order to provide personalized insights and vet recommendations. We never share your individual farm productivity statistics with third parties. By using the app, you agree to regular local data caching for offline support.",
                style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.4),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.closeBtn, style: TextStyle(color: Colors.indigo)),
          ),
        ],
      ),
    );
  }

  void _showEditProfileDialog() {
    final user = Supabase.instance.client.auth.currentUser;
    final email = user?.email ?? user?.phone ?? '';
    final nameController = TextEditingController(text: _profileName.isNotEmpty ? _profileName : email.split('@')[0].toUpperCase());
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          backgroundColor: const Color(0xFF131F24),
          title: const Text("Edit Profile", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () async {
                  try {
                    final ImagePicker picker = ImagePicker();
                    final XFile? image = await picker.pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 400,
                      maxHeight: 400,
                      imageQuality: 70,
                    );
                    if (image != null) {
                      final bytes = await image.readAsBytes();
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setString('profile_image_base64', base64Encode(bytes));
                      setStateDialog(() {
                        _profileImageBytes = bytes;
                      });
                      setState(() {});
                    }
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Could not pick image. Error: $e")));
                  }
                },
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: const Color(0xFF1E282C),
                      backgroundImage: _profileImageBytes != null
                          ? MemoryImage(_profileImageBytes!)
                          : (_profileImageUrl != null ? NetworkImage(_profileImageUrl!) as ImageProvider : null),
                      child: (_profileImageBytes == null && _profileImageUrl == null) ? const Icon(Icons.person, size: 40, color: AppColors.primary) : null,
                    ),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                      child: const Icon(Icons.camera_alt, size: 16, color: Colors.black),
                    ),
                  ],
                ),
              ),
              if (_profileImageBytes != null || _profileImageUrl != null)
                TextButton.icon(
                  onPressed: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setString('profile_image_base64', 'removed');
                    setStateDialog(() {
                      _profileImageBytes = null;
                      _profileImageUrl = null;
                    });
                    setState(() {});
                  },
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                  label: const Text("Remove Photo", style: TextStyle(color: Colors.redAccent)),
                ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: "Full Name",
                  labelStyle: TextStyle(color: Colors.white70),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
                ),
              ),
            ],
          ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.cancelBtn, style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () async {
              final newName = nameController.text.trim();
              if (newName.isNotEmpty) {
                try {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setString('profile_name', newName);
                  
                  final currentUser = Supabase.instance.client.auth.currentUser;
                  if (currentUser != null) {
                    await Supabase.instance.client.auth.updateUser(
                      UserAttributes(
                        data: {'full_name': newName},
                      ),
                    );
                  }
                } catch (e) {
                  debugPrint("Error saving profile name: $e");
                }
                
                setState(() {
                  _profileName = newName;
                });
              }
              if (!context.mounted) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Profile updated!")));
            },
            child: Text(AppLocalizations.of(context)!.saveBtn, style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildProfileTab() {
    final user = Supabase.instance.client.auth.currentUser;
    final email = user?.email ?? user?.phone ?? 'User';
    final name = _profileName.isNotEmpty ? _profileName : email.split('@')[0].toUpperCase();

    return SingleChildScrollView(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 40, bottom: 100),
      child: FadeIn(
        child: Column(
          children: [
            // Profile Header
            Stack(
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(seconds: 2),
                  curve: Curves.easeInOut,
                  height: 140,
                  width: double.infinity,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0F2027), Color(0xFF203A43), Color(0xFF2C5364)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    image: DecorationImage(
                      image: NetworkImage(_bgImages[_bgIndex]),
                      fit: BoxFit.cover,
                      opacity: 0.4,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: -30,
                        right: -20,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primary.withValues(alpha: 0.2),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -40,
                        left: 10,
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.tealAccent.withValues(alpha: 0.15),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 60),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Color(0xFF0A0F12),
                      shape: BoxShape.circle,
                    ),
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: const Color(0xFF131F24),
                      backgroundImage: _profileImageBytes != null
                          ? MemoryImage(_profileImageBytes!)
                          : (_profileImageUrl != null ? NetworkImage(_profileImageUrl!) as ImageProvider : null),
                      child: (_profileImageBytes == null && _profileImageUrl == null) ? const Icon(Icons.person, size: 50, color: AppColors.primary) : null,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              email,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 14,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _showEditProfileDialog,
              icon: const Icon(Icons.edit, size: 16, color: Colors.white),
              label: const Text("Edit Profile", style: TextStyle(color: Colors.white)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.white24),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              ),
            ),
            const SizedBox(height: 30),

            // Farm Settings Card
            const Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.only(left: 8, bottom: 8),
                child: Text("Account Settings", style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ),
            GlassCard(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  _buildProfileTile(Icons.warehouse, AppLocalizations.of(context)!.farmDetails, AppLocalizations.of(context)!.farmDetailsDesc, Colors.orange, _showFarmDetailsDialog),
                  const Divider(color: Colors.white10, indent: 60),
                  _buildProfileTile(Icons.payment, "Subscription & Billing", "Manage your Poultry Management AI Pro plan", Colors.blue, _showSubscriptionBillingDialog),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // AI Premium Features Card
            const Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.only(left: 8, bottom: 8),
                child: Text("Flock AI Premium", style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ),
            GlassCard(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  _buildProfileTile(Icons.smart_toy, "Ask AI Vet", "Virtual poultry health assistant", Colors.cyanAccent, _showAskAIVetDialog),
                  const Divider(color: Colors.white10, indent: 60),
                  _buildProfileTile(Icons.query_stats, AppLocalizations.of(context)!.liveMarketRatesTitle, "Daily egg & broiler prices", Colors.amberAccent, _showLiveMarketRatesDialog),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Farm Operations Card
            const Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.only(left: 8, bottom: 8),
                child: Text("Farm Operations", style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ),
            GlassCard(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  _buildProfileTile(Icons.inventory, "Inventory & Supplies", "Manage feed and medicines", Colors.brown, _showInventorySuppliesDialog),
                  const Divider(color: Colors.white10, indent: 60),
                  _buildProfileTile(Icons.cloud, "Weather Alerts", "Climate updates for your farm", Colors.lightBlue, _showWeatherAlertsDialog),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Preferences Card
            const Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.only(left: 8, bottom: 8),
                child: Text("App Preferences", style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ),
            GlassCard(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  _buildProfileTile(Icons.notifications_active, "Notifications", "Alerts and reminders", Colors.pink, _showNotificationsDialog),
                  const Divider(color: Colors.white10, indent: 60),
                  _buildProfileTile(Icons.download, AppLocalizations.of(context)!.dataExport, AppLocalizations.of(context)!.dataExportDesc, Colors.green, _showDataExportDialog),
                  const Divider(color: Colors.white10, indent: 60),
                  _buildProfileTile(Icons.language, AppLocalizations.of(context)!.languageLabel, AppLocalizations.of(context)!.languageDesc, Colors.teal, _showLanguageSelectionDialog),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Support Card
            const Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.only(left: 8, bottom: 8),
                child: Text("Support & Legal", style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ),
            GlassCard(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  _buildProfileTile(Icons.help_outline, "Help & Support", "FAQs and customer care", Colors.purple, _showHelpSupportDialog),
                  const Divider(color: Colors.white10, indent: 60),
                  _buildProfileTile(Icons.privacy_tip, "Privacy Policy", "Terms and conditions", Colors.indigo, _showPrivacyPolicyDialog),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Logout Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  await Supabase.instance.client.auth.signOut();
                  if (mounted) {
                    context.go('/onboarding');
                  }
                },
                icon: const Icon(Icons.logout, color: Colors.redAccent),
                label: const Text("Logout", style: TextStyle(color: Colors.redAccent, fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent.withValues(alpha: 0.1),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: Colors.redAccent, width: 1.5),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileTile(IconData icon, String title, String subtitle, Color iconColor, VoidCallback onTap) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, color: Colors.white38),
      onTap: onTap,
    );
  }

  Widget _buildHeader() {
    return FadeInDown(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppLocalizations.of(context)!.poultryManagementAi.replaceFirst(" AI", "\nAI"),
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  height: 1.1,
                  letterSpacing: 1.5,
                  shadows: [
                    Shadow(
                      color: AppColors.primary.withValues(alpha: 0.5),
                      blurRadius: 10,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(AppLocalizations.of(context)!.liveBatchAnalytics,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF1E282C),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
              children: [
                Text(
                  _calculateCurrentDay().toString(),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  "${AppLocalizations.of(context)!.dayLabel}\n${_calculateCurrentDay()}",
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainFarmCard() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF131F24),
            const Color(0xFF0F161A).withValues(alpha: 0.9),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.1),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Top Farm Info
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.5)),
                      ),
                      child: const Icon(Icons.home_work_outlined, color: AppColors.primary, size: 24),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (_dashboardData?['farm_name'] ?? "DETHE PATIL FARMING").toString().toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "${AppLocalizations.of(context)!.activeBatch}${_dashboardData?['active_batch'] ?? 'ALPHA-01'}",
                            style: TextStyle(
                              color: AppColors.primary.withValues(alpha: 0.9),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _editFarmAndBatchDetails(context),
                      child: const Icon(Icons.edit_outlined, color: Colors.white54, size: 20),
                    ),
                  ],
                ),
                
                const SizedBox(height: 24),
                
                // Details Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(AppLocalizations.of(context)!.batchArrival,
                            style: const TextStyle(color: Colors.white54, fontSize: 10, letterSpacing: 0.5),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _dashboardData?['batch_arrival'] ?? AppLocalizations.of(context)!.notSet,
                            style: const TextStyle(color: Colors.white, fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            _dashboardData?['arrival_time'] ?? "--:-- AM",
                            style: const TextStyle(color: Colors.white38, fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _buildIconButton(Icons.calendar_today, onTap: () => _selectDate(context)),
                              const SizedBox(width: 8),
                              _buildIconButton(Icons.access_time, onTap: () => _selectTime(context)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(AppLocalizations.of(context)!.startingBirds,
                          style: const TextStyle(color: Colors.white54, fontSize: 10, letterSpacing: 0.5),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _dashboardData != null ? _dashboardData!['starting_birds'].toString() : "0",
                          style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        _buildIconButton(Icons.edit_outlined, onTap: () => _editStartingBirds(context)),
                      ],
                    ),
                  ],
                ),
                
                const SizedBox(height: 24),
                const Divider(color: Colors.white10, height: 1),
                const SizedBox(height: 20),
                
                // Supplier Info
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.water_drop_outlined, color: Colors.blue, size: 20),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(AppLocalizations.of(context)!.purchasedFrom,
                            style: TextStyle(color: Colors.white54, fontSize: 10, letterSpacing: 0.5),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _dashboardData?['supplier'] ?? "ADD SUPPLIER /\nHATCHERY",
                            style: const TextStyle(color: Colors.white, fontSize: 13),
                          ),
                          if (_dashboardData?['supplier_phone'] != null && _dashboardData!['supplier_phone'].toString().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2.0),
                              child: Text(
                                _dashboardData!['supplier_phone'].toString(),
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _editSupplierDetails(context),
                      child: const Icon(Icons.edit_outlined, color: Colors.white54, size: 20),
                    ),
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: () => _callSupplier(),
                      child: const Icon(Icons.phone_outlined, color: Colors.white54, size: 20),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Bottom Highlight Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          AppLocalizations.of(context)!.currentBirds,
                          style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      _dashboardData != null ? _dashboardData!['current_birds'].toString() : "0",
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      "BIRDS",
                      style: TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIconButton(IconData icon, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.transparent,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24),
        ),
        child: Icon(icon, color: Colors.white70, size: 16),
      ),
    );
  }

  Widget _buildAnalyticsSection() {
    return FadeInUp(
      delay: const Duration(milliseconds: 500),
      child: Row(
        children: [
          Expanded(
            child: GlassCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.trending_up, color: AppColors.primary, size: 16),
                      SizedBox(width: 8),
                      Text("EST. FCR", style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(_dashboardData != null ? _dashboardData!['est_fcr'].toString() : "0.00", style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                    ),
                    child: const Text("EXCELLENT", style: TextStyle(color: AppColors.primary, fontSize: 9, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: GlassCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 16),
                      SizedBox(width: 8),
                      Text("MORTALITY", style: TextStyle(color: Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(_dashboardData != null ? "${_dashboardData!['mortality_percentage']}%" : "0.0%", style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(_dashboardData != null ? "${_dashboardData!['mortality_count']} BIRDS" : "0 BIRDS", style: const TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBatchHistorySection() {
    final showHistory = _dailyLogsHistory.isNotEmpty;

    return FadeInUp(
      delay: const Duration(milliseconds: 600),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  "BATCH HISTORY",
                  style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.0),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                icon: const Icon(Icons.delete_outline, color: Colors.white70, size: 20),
                label: const Text("Recycle Bin", style: TextStyle(color: Colors.white70, fontSize: 12)),
                onPressed: () => _showRecycleBinDialog(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!showHistory)
            GlassCard(
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
              child: Center(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.history, color: Colors.white38, size: 40),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      "No history found",
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Log your daily data to see it\nhere.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54, fontSize: 14),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _dailyLogsHistory.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final log = _dailyLogsHistory[index];
                final day = log['day'];
                final mortality = log['mortality'] ?? 0;
                final feed = log['feed_qty'] ?? 0.0;
                final water = log['water_qty'] ?? 0.0;
                final weight = log['avg_weight'] ?? 0.0;

                return GestureDetector(
                  onTap: () => _showLogTodayDataDialog(context, specificDay: day, isReadOnly: true),
                  child: GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "DAY $day",
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Weight: ${weight}g",
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          _buildHistoryMetric(Icons.warning_amber_rounded, Colors.redAccent, "$mortality"),
                          const SizedBox(width: 12),
                          _buildHistoryMetric(Icons.restaurant, Colors.orangeAccent, "${feed}kg"),
                          _buildHistoryMetric(Icons.opacity, Colors.blue, "${water}L"),
                          const SizedBox(width: 4),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                            onPressed: () async {
                              await _addToRecycleBin(log);
                              setState(() {
                                _dailyLogsHistory.remove(log);
                              });
                              _updateDashboardMetrics();
                              try {
                                final user = Supabase.instance.client.auth.currentUser;
                                if (user != null) {
                                  await Supabase.instance.client
                                      .from('daily_logs')
                                      .delete()
                                      .eq('user_id', user.id)
                                      .eq('batch_name', _dashboardData?['active_batch'] ?? 'ALPHA-01')
                                      .eq('day', day);
                                }
                              } catch (_) {}
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildHistoryMetric(IconData icon, Color color, String value) {
    return Row(
      children: [
        Icon(icon, color: color, size: 14),
        const SizedBox(width: 4),
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildFeedHistorySection() {
    final showHistory = _feedArrivals.isNotEmpty || _feedDistributions.isNotEmpty;
    if (!showHistory) return const SizedBox.shrink();

    return FadeInUp(
      delay: const Duration(milliseconds: 700),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  "FEED LOGISTICS HISTORY",
                  style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.0),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                icon: const Icon(Icons.delete_outline, color: Colors.white70, size: 20),
                label: const Text("Recycle Bin", style: TextStyle(color: Colors.white70, fontSize: 12)),
                onPressed: () => _showRecycleBinDialog(context),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            "Tap any card below to generate & print professional Tax Invoice",
            style: TextStyle(color: Colors.white38, fontSize: 10),
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _feedArrivals.length + _feedDistributions.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final isArrival = index < _feedArrivals.length;
              final log = isArrival ? _feedArrivals[index] : _feedDistributions[index - _feedArrivals.length];
              
              final date = log['date'] ?? '';
              final time = log['time'] ?? '';
              final feedType = log['feed_type'] ?? '';
              final bagSize = log['bag_size'] ?? 50;
              final bagsCount = log['bags_count'] ?? 0;
              final rate = (log['rate_per_bag'] ?? 1500.0) as num;
              final totalAmount = (log['total_amount'] ?? (bagsCount * rate)) as num;
              
              if (isArrival) {
                final company = log['company'] ?? 'Generic';
                return GestureDetector(
                  onTap: () => _showInvoiceDialog(context, log, true),
                  child: GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: const [
                                  Icon(Icons.download, color: Color(0xFF2962FF), size: 16),
                                  SizedBox(width: 6),
                                  Text(
                                    "STOCK ARRIVAL",
                                    style: TextStyle(
                                      color: Color(0xFF2962FF),
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                "$company ($feedType)",
                                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "$date at $time",
                                style: const TextStyle(color: Colors.white38, fontSize: 11),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  "$bagsCount Bags",
                                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  "${bagsCount * bagSize} Kg Total",
                                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "₹${totalAmount.toStringAsFixed(0)}",
                                  style: const TextStyle(color: Color(0xFF2962FF), fontSize: 13, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                              onPressed: () async {
                                await _addToFeedRecycleBin(log);
                                setState(() {
                                  _feedArrivals.remove(log);
                                });
                                try {
                                  final user = Supabase.instance.client.auth.currentUser;
                                  if (user != null) {
                                    await Supabase.instance.client
                                        .from('feed_arrivals')
                                        .delete()
                                        .eq('user_id', user.id)
                                        .eq('date', log['date'])
                                        .eq('time', log['time']);
                                  }
                                } catch (_) {}
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              } else {
                final farmer = log['farmer'] ?? 'Farmer';
                return GestureDetector(
                  onTap: () => _showInvoiceDialog(context, log, false),
                  child: GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: const [
                                  Icon(Icons.upload, color: Color(0xFF7C4DFF), size: 16),
                                  SizedBox(width: 6),
                                  Text(
                                    "ISSUED TO FARMER",
                                    style: TextStyle(
                                      color: Color(0xFF7C4DFF),
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                "To: $farmer ($feedType)",
                                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "$date at $time",
                                style: const TextStyle(color: Colors.white38, fontSize: 11),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  "$bagsCount Bags",
                                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  "${bagsCount * bagSize} Kg Total",
                                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "₹${totalAmount.toStringAsFixed(0)}",
                                  style: const TextStyle(color: Color(0xFF7C4DFF), fontSize: 13, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                              onPressed: () async {
                                await _addToFeedRecycleBin(log);
                                setState(() {
                                  _feedDistributions.remove(log);
                                });
                                try {
                                  final user = Supabase.instance.client.auth.currentUser;
                                  if (user != null) {
                                    await Supabase.instance.client
                                        .from('feed_distributions')
                                        .delete()
                                        .eq('user_id', user.id)
                                        .eq('date', log['date'])
                                        .eq('time', log['time']);
                                  }
                                } catch (_) {}
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _downloadInvoice(Map<String, dynamic> log, bool isArrival, {bool share = false}) async {
    final date = log['date'] ?? '';
    final time = log['time'] ?? '';
    final feedType = log['feed_type'] ?? '';
    final bagSize = log['bag_size'] ?? 50;
    final bagsCount = log['bags_count'] ?? 0;
    final rate = ((log['rate_per_bag'] ?? 1500.0) as num).toDouble();
    final total = ((log['total_amount'] ?? (bagsCount * rate)) as num).toDouble();
    
    final invoiceNo = "FLOCK-INV-${DateTime.now().millisecond}$bagsCount$bagSize";
    final farmName = _dashboardData?['farm_name'] ?? 'DETHE PATIL FARMING';
    final clientName = isArrival ? (log['company'] ?? 'Generic') : (log['farmer'] ?? 'Unknown Farmer');

    final String htmlContent = '''
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<title>Tax Invoice - $invoiceNo</title>
<style>
  body { font-family: Arial, sans-serif; margin: 40px; color: #333; }
  .invoice-box { max-width: 800px; margin: auto; padding: 30px; border: 1px solid #eee; box-shadow: 0 0 10px rgba(0, 0, 0, 0.05); font-size: 14px; line-height: 22px; }
  .title { font-size: 26px; font-weight: bold; color: #2962FF; }
  .header-table, .items-table { width: 100%; border-collapse: collapse; margin-top: 20px; }
  .header-table td { padding: 5px; vertical-align: top; }
  .items-table th { background: #f5f5f5; border-bottom: 2px solid #ddd; padding: 10px; text-align: left; font-size: 12px; }
  .items-table td { padding: 10px; border-bottom: 1px solid #eee; }
  .total-row td { font-weight: bold; font-size: 16px; border-top: 2px solid #ddd; }
</style>
</head>
<body>
  <div class="invoice-box">
    <table class="header-table">
      <tr>
        <td>
          <div class="title">$farmName</div>
          Poultry & Feed Management System
        </td>
        <td style="text-align: right;">
          <h2 style="margin: 0; color: #2962FF;">TAX INVOICE</h2>
          <strong>Invoice No:</strong> $invoiceNo<br>
          <strong>Date:</strong> $date $time
        </td>
      </tr>
      <tr>
        <td style="padding-top: 20px;">
          <strong>Bill From:</strong><br>
          $farmName<br>
          Poultry Division
        </td>
        <td style="padding-top: 20px; text-align: right;">
          <strong>${isArrival ? "Purchased From" : "Bill To (Farmer)"}:</strong><br>
          $clientName
        </td>
      </tr>
    </table>
    
    <table class="items-table" style="margin-top: 40px;">
      <thead>
        <tr>
          <th>Description</th>
          <th style="text-align: center;">Qty (Bags)</th>
          <th style="text-align: right;">Unit Weight</th>
          <th style="text-align: right;">Rate</th>
          <th style="text-align: right;">Total Amount</th>
        </tr>
      </thead>
      <tbody>
        <tr>
          <td>$feedType Feed</td>
          <td style="text-align: center;">$bagsCount</td>
          <td style="text-align: right;">$bagSize Kg</td>
          <td style="text-align: right;">₹${rate.toStringAsFixed(2)}</td>
          <td style="text-align: right;">₹${total.toStringAsFixed(2)}</td>
        </tr>
        <tr>
          <td colspan="3"></td>
          <td style="text-align: right; font-weight: bold;">Subtotal</td>
          <td style="text-align: right;">₹${total.toStringAsFixed(2)}</td>
        </tr>
        <tr>
          <td colspan="3"></td>
          <td style="text-align: right; font-weight: bold;">GST (5%)</td>
          <td style="text-align: right;">₹${(total * 0.05).toStringAsFixed(2)}</td>
        </tr>
        <tr class="total-row">
          <td colspan="3"></td>
          <td style="text-align: right; color: #2962FF;">Grand Total</td>
          <td style="text-align: right; color: #2962FF; font-size: 18px;">₹${(total * 1.05).toStringAsFixed(2)}</td>
        </tr>
      </tbody>
    </table>
  </div>
</body>
</html>
''';

    try {
      if (kIsWeb) {
        final String base64Content = base64Encode(utf8.encode(htmlContent));
        final Uri downloadUri = Uri.parse("data:text/html;charset=utf-8;base64,$base64Content");
        await launchUrl(downloadUri, mode: LaunchMode.externalApplication);
        return;
      }

      Directory? dir;
      if (!kIsWeb && Platform.isAndroid) {
        final dirs = await getExternalStorageDirectories(type: StorageDirectory.downloads);
        dir = dirs?.first;
      }
      dir ??= await getApplicationDocumentsDirectory();

      final generatedPdfFile = await FlutterHtmlToPdf.convertFromHtmlContent(
        htmlContent,
        dir.path,
        invoiceNo,
      );

      if (share) {
        // ignore: deprecated_member_use
        await Share.shareXFiles([XFile(generatedPdfFile.path)], text: 'Tax Invoice from $farmName');
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Invoice downloaded to ${generatedPdfFile.path}"),
              backgroundColor: AppColors.primary,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint("Error generating PDF: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e")),
        );
      }
    }
  }

  void _showInvoiceDialog(BuildContext context, Map<String, dynamic> log, bool isArrival) {
    final date = log['date'] ?? '';
    final time = log['time'] ?? '';
    final feedType = log['feed_type'] ?? '';
    final bagSize = log['bag_size'] ?? 50;
    final bagsCount = log['bags_count'] ?? 0;
    final rate = ((log['rate_per_bag'] ?? 1500.0) as num).toDouble();
    final total = ((log['total_amount'] ?? (bagsCount * rate)) as num).toDouble();
    
    final invoiceNo = "FLOCK-INV-${DateTime.now().millisecond}$bagsCount$bagSize";
    final farmName = _dashboardData?['farm_name'] ?? 'DETHE PATIL FARMING';
    final clientName = isArrival ? (log['company'] ?? 'Generic') : (log['farmer'] ?? 'Unknown Farmer');

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF0F161A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: Colors.white10),
          ),
          contentPadding: const EdgeInsets.all(24),
          content: SizedBox(
            width: min(380.0, MediaQuery.of(context).size.width * 0.85),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                        ),
                        child: const Text(
                          "TAX INVOICE",
                          style: TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white54, size: 20),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    farmName,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1),
                  ),
                  const Text(
                    "Poultry & Feed Management System",
                    style: TextStyle(color: Colors.white38, fontSize: 10),
                  ),
                  const SizedBox(height: 20),
                  const Divider(color: Colors.white10),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("INVOICE NO", style: TextStyle(color: Colors.white38, fontSize: 9)),
                            const SizedBox(height: 2),
                            Text(
                              invoiceNo,
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text("DATE & TIME", style: TextStyle(color: Colors.white38, fontSize: 9)),
                            const SizedBox(height: 2),
                            Text(
                              "$date, $time",
                              style: const TextStyle(color: Colors.white, fontSize: 11),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isArrival ? AppLocalizations.of(context)!.purchasedFromColon : AppLocalizations.of(context)!.issuedToFarmer, style: const TextStyle(color: Colors.white38, fontSize: 9)),
                      const SizedBox(height: 4),
                      Text(
                        clientName,
                        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.03),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(flex: 3, child: Text(AppLocalizations.of(context)!.description, style: TextStyle(color: Colors.white54, fontSize: 9, fontWeight: FontWeight.bold))),
                        Expanded(flex: 1, child: Text(AppLocalizations.of(context)!.qty, style: TextStyle(color: Colors.white54, fontSize: 9, fontWeight: FontWeight.bold), textAlign: TextAlign.center)),
                        Expanded(flex: 2, child: Text(AppLocalizations.of(context)!.rate, style: TextStyle(color: Colors.white54, fontSize: 9, fontWeight: FontWeight.bold), textAlign: TextAlign.right)),
                        Expanded(flex: 2, child: Text(AppLocalizations.of(context)!.total, style: TextStyle(color: Colors.white54, fontSize: 9, fontWeight: FontWeight.bold), textAlign: TextAlign.right)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("$feedType Feed", style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                              Text("${AppLocalizations.of(context)!.bagSize} $bagSize Kg", style: const TextStyle(color: Colors.white38, fontSize: 10)),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Text("$bagsCount", style: const TextStyle(color: Colors.white, fontSize: 12), textAlign: TextAlign.center),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text("₹$rate", style: const TextStyle(color: Colors.white, fontSize: 12), textAlign: TextAlign.right),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text("₹$total", style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold), textAlign: TextAlign.right),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Divider(color: Colors.white10),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Subtotal", style: TextStyle(color: Colors.white54, fontSize: 12)),
                      Text("₹$total", style: const TextStyle(color: Colors.white, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("GST (5%)", style: TextStyle(color: Colors.white54, fontSize: 12)),
                      Text("₹${(total * 0.05).toStringAsFixed(2)}", style: const TextStyle(color: Colors.white, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("GRAND TOTAL", style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                      Text(
                        "₹${(total * 1.05).toStringAsFixed(2)}",
                        style: const TextStyle(color: AppColors.primary, fontSize: 15, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.black,
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.download, size: 20),
                    label: const Text("DOWNLOAD BILL", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5)),
                    onPressed: () {
                      Navigator.pop(context);
                      _downloadInvoice(log, isArrival, share: false);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white24),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.print, size: 16),
                          label: const Text("PRINT", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("Printing Invoice $invoiceNo... (Printer not connected)"),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                            Navigator.pop(context);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white24),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.share, size: 16),
                          label: const Text("SHARE", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                          onPressed: () {
                            Navigator.pop(context);
                            _downloadInvoice(log, isArrival, share: true);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
