import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'models/chargeguard_models.dart';
import 'providers/station_provider.dart';
import 'screens/auth_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(
    ChangeNotifierProvider(
      create: (_) => StationProvider(),
      child: const ChargeGuardApp(),
    ),
  );
}

class ChargeGuardApp extends StatelessWidget {
  const ChargeGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ChargeGuard',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
      ),
      home: Consumer<StationProvider>(
        builder: (context, provider, _) {
          return provider.currentUser != null
              ? const DashboardScreen()
              : const AuthScreen();
        },
      ),
    );
  }
}

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<StationProvider>(context);
    final station = provider.station;
    final user = provider.user;
    final isOnline = provider.isOnline;

    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: -60,
            left: -60,
            child: Container(
              width: 250,
              height: 250,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF00E676),
              ),
            ).animate().fade(duration: 800.ms),
          ),
          Positioned(
            bottom: 80,
            right: -60,
            child: Container(
              width: 280,
              height: 280,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF3D5AFE),
              ),
            ),
          ),
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
            child: Container(color: Colors.black.withValues(alpha: 0.4)),
          ),
          SafeArea(
            child: RefreshIndicator(
              color: const Color(0xFF00E676),
              backgroundColor: const Color(0xFF0F172A),
              onRefresh: () async {
                await provider.forceRefresh();
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ChargeGuard',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            if (provider.stationIds.isNotEmpty)
                              DropdownButton<String>(
                                value: provider.selectedStationId,
                                dropdownColor: const Color(0xFF1E293B),
                                underline: const SizedBox(),
                                icon: const Icon(
                                  Icons.arrow_drop_down,
                                  color: Color(0xFF00E676),
                                ),
                                style: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 14,
                                ),
                                items: provider.stationIds.map((String id) {
                                  return DropdownMenuItem<String>(
                                    value: id,
                                    child: Text(
                                      id.toUpperCase(),
                                      style: const TextStyle(color: Colors.white),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (String? newId) {
                                  if (newId != null) {
                                    provider.selectStation(newId);
                                  }
                                },
                              )
                            else
                              const Text(
                                'No Stations Available',
                                style: TextStyle(color: Color(0xFF94A3B8)),
                              ),
                          ],
                        ),
                        Row(
                          children: [
                            _buildStatusBadge(isOnline, station.status == 1),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(
                                Icons.logout,
                                color: Colors.redAccent,
                              ),
                              onPressed: () => provider.logout(),
                            ),
                          ],
                        ),
                      ],
                    ).animate().fadeIn().slideY(begin: -0.2, end: 0),
                    const SizedBox(height: 24),
                    Center(
                      child: CircularPercentIndicator(
                        radius: 100.0,
                        lineWidth: 16.0,
                        animation: true,
                        animateFromLastPercent: true,
                        percent: (station.soc / 100).clamp(0.0, 1.0),
                        center: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${station.soc.toInt()}%',
                              style: const TextStyle(
                                fontSize: 38,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const Text(
                              'State of Charge',
                              style: TextStyle(color: Color(0xFF94A3B8)),
                            ),
                          ],
                        ),
                        circularStrokeCap: CircularStrokeCap.round,
                        progressColor: station.status == 1
                            ? const Color(0xFF00E676)
                            : const Color(0xFF3D5AFE),
                        backgroundColor: Colors.white10,
                      ),
                    ).animate().scale(delay: 200.ms, duration: 600.ms),
                    const SizedBox(height: 32),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 1.3,
                      children: [
                        _buildMetricCard(
                          'Voltage',
                          '${station.voltage.toStringAsFixed(1)} V',
                          Icons.electric_bolt,
                          Colors.amber,
                        ),
                        _buildMetricCard(
                          'Current',
                          '${station.current.toStringAsFixed(2)} A',
                          Icons.electrical_services,
                          Colors.purpleAccent,
                        ),
                        _buildMetricCard(
                          'Temperature',
                          '${station.temperature} °C',
                          Icons.thermostat,
                          station.temperature > 45
                              ? Colors.red
                              : Colors.tealAccent,
                        ),
                        _buildMetricCard(
                          'Health',
                          '${station.healthPercent}%',
                          Icons.favorite,
                          Colors.blueAccent,
                        ),
                      ],
                    ).animate().fadeIn(delay: 400.ms),
                    const SizedBox(height: 24),
                    _buildGlassTile(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'User Account Profile',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'User: ${user.name}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Battery ID: ${user.batteryId}',
                                style: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Total Sessions: ${user.totalSessions}',
                                style: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                              Text(
                                'Wallet: ₹${user.wallet.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: Color(0xFF00E676),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ).animate().slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 24),

                    // LIVE UNPAID COST BANNER
                    if (station.energyConsumed > 0) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.only(bottom: 24),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00E676).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFF00E676).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Live Charging Fee',
                                  style: TextStyle(
                                    color: Color(0xFF94A3B8),
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '₹${provider.currentSessionCost.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF00E676),
                                  ),
                                ),
                                Text(
                                  'Energy: ${station.energyConsumed.toStringAsFixed(2)} kWh @ ₹15/kWh',
                                  style: const TextStyle(
                                    color: Color(0xFF94A3B8),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.redAccent,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.stop_circle,
                                size: 18,
                                color: Colors.white,
                              ),
                              label: const Text(
                                'End & Pay',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              onPressed: () =>
                                  provider.processSessionBilling(15.0),
                            ),
                          ],
                        ),
                      ).animate().slideY(begin: 0.1, end: 0),
                    ],

                    _buildGlassTile(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Recent Transactions',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (provider.transactions.isEmpty)
                            const Text(
                              'No transactions recorded yet.',
                              style: TextStyle(color: Color(0xFF94A3B8)),
                            )
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: provider.transactions.length > 5
                                  ? 5
                                  : provider.transactions.length,
                              separatorBuilder: (_, __) =>
                              const Divider(color: Colors.white10),
                              itemBuilder: (context, index) {
                                final tx = provider.transactions[index];
                                final isCredit = tx.type == 'CREDIT';
                                return Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          isCredit
                                              ? 'Wallet Top-Up'
                                              : 'Charging Session (${tx.stationId.toUpperCase()})',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          '${tx.energyConsumed.toStringAsFixed(2)} kWh',
                                          style: const TextStyle(
                                            color: Color(0xFF94A3B8),
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '${isCredit ? "+" : "-"}₹${tx.amountDeducted.toStringAsFixed(2)}',
                                      style: TextStyle(
                                        color: isCredit
                                            ? const Color(0xFF00E676)
                                            : Colors.redAccent,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                        ],
                      ),
                    ).animate().slideY(begin: 0.1, end: 0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(bool isOnline, bool isCharging) {
    String label = 'IDLE';
    Color color = Colors.blue;

    if (!isOnline) {
      label = 'OFFLINE';
      color = Colors.red;
    } else if (isCharging) {
      label = 'CHARGING';
      color = const Color(0xFF00E676);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildMetricCard(
      String title,
      String value,
      IconData icon,
      Color accentColor,
      ) {
    return _buildGlassTile(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 13,
                ),
              ),
              Icon(icon, color: accentColor, size: 22),
            ],
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassTile({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: child,
        ),
      ),
    );
  }
}