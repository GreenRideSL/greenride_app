import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/feature_scaffold.dart';
import '../more/more_options_sheet.dart';
import 'bike_details_screen.dart';
import 'marketplace_header_filter.dart';
import 'rental_data.dart';
import 'rental_marketplace_shops_screen.dart';
import 'rental_widgets.dart';

class RentalMarketplaceBikesScreen extends StatefulWidget {
  const RentalMarketplaceBikesScreen({super.key});

  @override
  State<RentalMarketplaceBikesScreen> createState() =>
      _RentalMarketplaceBikesScreenState();
}

class _RentalMarketplaceBikesScreenState
    extends State<RentalMarketplaceBikesScreen> {
  String _filter = 'All Bikes';

  @override
  Widget build(BuildContext context) {
    final bikes = _filter == 'All Bikes'
        ? rentalBikes
        : rentalBikes.where((bike) => bike.type == _filter).toList();
    return Scaffold(
      backgroundColor: AppColors.white,
      bottomNavigationBar: AppBottomNav(
        // The marketplace is part of the Rides flow, so keep that tab active
        // while retaining the shared navigation behavior and Start affordance.
        currentIndex: 1,
        onTap: (index) => handleAppBottomNavTap(
          context,
          tappedIndex: index,
          currentIndex: 1,
          onMore: () => MoreOptionsSheet.show(context),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(30, 8, 30, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MarketplaceHeaderFilter(
                    selectedMarketplace: 0,
                    onMarketplaceSelected: (index) {
                      if (index == 1) {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                const RentalMarketplaceShopsScreen(),
                          ),
                        );
                      }
                    },
                    secondaryOptions: const [
                      'All Bikes',
                      'Electric',
                      'Road',
                      'Mountain',
                    ],
                    selectedSecondary: _filter,
                    onSecondarySelected: (value) =>
                        setState(() => _filter = value),
                  ),
                  const SizedBox(height: 26),
                  for (final bike in bikes) ...[
                    RentalBikeCard(
                      bike: bike,
                      onDetails: () => openFeatureScreen(
                        context,
                        BikeDetailsScreen(bike: bike),
                      ),
                    ),
                    const SizedBox(height: 23),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
