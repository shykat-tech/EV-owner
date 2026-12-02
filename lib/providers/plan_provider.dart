import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../data/car_catalog.dart';
import '../data/charging_stations.dart';
import '../data/destinations.dart';
import '../models/trip_plan.dart';
import '../services/route_service.dart';
import 'location_provider.dart';
import 'owner_provider.dart';

/// What to plan: where to, and the battery when you leave (percent).
/// A record has value equality, so it works as a family key: the same
/// request reuses the same result.
typedef PlanRequest = ({String destinationId, int batteryPercent});

/// Central Dhaka: the start when location is off (or abroad).
const dhakaCentre = LatLng(23.8103, 90.4125);

/// Roughly Bangladesh: a box around the country (with a margin).
bool isInBangladesh(LatLng point) =>
    point.latitude >= 20.4 &&
    point.latitude <= 26.8 &&
    point.longitude >= 87.9 &&
    point.longitude <= 92.8;

/// The planned trip for a request.
///
/// `.family`: one provider per request (like a function of the request).
/// `.autoDispose`: forgotten when no screen shows it any more.
final tripPlanProvider = FutureProvider.autoDispose
    .family<TripPlan, PlanRequest>((ref, request) async {
      final destination = Destinations.byId(request.destinationId);
      if (destination == null) {
        throw ArgumentError('Unknown destination ${request.destinationId}');
      }

      // Start: where you are, or central Dhaka (location off, or slow).
      LatLng? here;
      try {
        here = await ref
            .read(locationServiceProvider)
            .current()
            .timeout(const Duration(seconds: 6));
      } on TimeoutException {
        here = null;
      }
      // Outside Bangladesh (e.g. the emulator's default GPS is in
      // California) or no location: plan from central Dhaka, and say so.
      final inBangladesh = here != null && isInBangladesh(here);
      final from = inBangladesh ? here : dhakaCentre;
      final startNote = here == null
          ? 'Location is off, so we planned from central Dhaka.'
          : inBangladesh
          ? null
          : 'You seem to be outside Bangladesh, so we planned from '
                'central Dhaka.';
      final to = LatLng(destination.lat, destination.lng);

      final road = await ref.read(routeServiceProvider).route(from, to);

      // The owner's car: its range and battery from the catalogue.
      // Unknown model: a cautious average EV.
      final car = ref.read(ownerProvider)?.car;
      final specs = car == null
          ? null
          : CarCatalog.modelOf(car.brand, car.model);

      return TripPlanner.plan(
        route: road.points,
        distanceKm: road.distanceKm,
        driveTime: road.driveTime,
        stations: [...DhakaStations.all, ...HighwayStations.all],
        rangeKm: specs?.rangeKm ?? 300,
        batteryKwh: specs?.batteryKwh ?? 60,
        maxDcKw: specs?.maxDcKw ?? 50,
        startPercent: request.batteryPercent.toDouble(),
        leaveAt: DateTime.now(),
        approximate: road.approximate,
        startNote: startNote,
      );
    });
