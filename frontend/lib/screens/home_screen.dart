import 'package:flutter/material.dart';
import 'dashboard_screen.dart';
import 'driver_list_screen.dart';
import 'vehicle_list_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    // Pages are rebuilt on every switch, so each tab reloads fresh data.
    final pages = <Widget>[
      const DashboardScreen(),
      const VehicleListScreen(),
      const DriverListScreen(),
    ];
    return Scaffold(
      body: Row(children: [
        NavigationRail(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          labelType: NavigationRailLabelType.all,
          leading: const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Icon(Icons.local_shipping, size: 32),
          ),
          destinations: const [
            NavigationRailDestination(icon: Icon(Icons.dashboard), label: Text('Dashboard')),
            NavigationRailDestination(icon: Icon(Icons.directions_car), label: Text('Vehicles')),
            NavigationRailDestination(icon: Icon(Icons.badge), label: Text('Drivers')),
          ],
        ),
        const VerticalDivider(width: 1),
        Expanded(child: pages[_index]),
      ]),
    );
  }
}
