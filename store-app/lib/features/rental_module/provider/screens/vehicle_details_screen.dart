import 'package:flutter/material.dart';


/// A provider's view of one vehicle (Figma 28792:21707): images, the active and
/// new-tag switches, specs, and the driver/self-driven prices and charges.
class VehicleDetailsScreen extends StatefulWidget {
  final int vehicleId;
  const VehicleDetailsScreen({super.key, required this.vehicleId});

  @override
  State<VehicleDetailsScreen> createState() => _VehicleDetailsScreenState();
}

class _VehicleDetailsScreenState extends State<VehicleDetailsScreen> {

  @override
  Widget build(BuildContext context) {
    return SizedBox();
  }

}
