import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:poultry_os/core/database/app_database.dart';
import 'package:poultry_os/core/providers/app_providers.dart';
import 'package:poultry_os/core/widgets/animated_pill_nav.dart';

void main() {
  group('PoultryOS Database & Repository Tests', () {
    late AppDatabase db;
    late FarmRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = FarmRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    test('Full farm workflow: farm, flock, mortality, feed deduction, weight, completion, backup', () async {
      final farm = await repo.ensureDefaultFarm(
        name: 'Test Poultry Farm',
        location: 'Pune',
        ownerName: 'Owner',
        firstShedName: 'Shed A',
        firstShedCapacity: 1000,
      );
      final sheds = await db.select(db.sheds).get();
      expect(sheds.length, 1);

      final flock = await repo.addFlock(
        farmId: farm.id,
        shedId: sheds.first.id,
        batchName: 'Batch T-1',
        breed: 'Cobb 400',
        birdType: 'Broiler',
        initialQuantity: 500,
        placementDate: DateTime.now().subtract(const Duration(days: 10)),
        initialWeightKg: 0.04,
        supplierName: 'Hatchery',
        purchaseCost: 20000,
      );

      final expensesAfterFlock = await db.select(db.expenses).get();
      expect(expensesAfterFlock.length, 1);
      expect(expensesAfterFlock.first.amount, 20000);

      // Record mortality (15 birds = 3% > 2% threshold -> triggers alert)
      await repo.recordMortality(
        flock: flock,
        date: DateTime.now(),
        quantity: 15,
        reason: 'Heat stress',
      );
      final updatedFlock = await (db.select(db.flocks)
            ..where((t) => t.id.equals(flock.id)))
          .getSingle();
      expect(updatedFlock.currentLiveBirds, 485);

      final notifs = await db.select(db.appNotifications).get();
      expect(notifs.any((n) => n.type == 'mortalityAlert'), isTrue);

      // Add inventory & deduct feed
      await repo.addInventoryItem(
        farmId: farm.id,
        name: 'Starter Mash',
        category: 'Poultry Feed',
        quantity: 10,
        unit: 'bags',
        minThreshold: 3,
        purchasePrice: 18000,
        purchaseDate: DateTime.now(),
      );
      final invItems = await db.select(db.inventoryItems).get();
      expect(invItems.length, 1);

      await repo.recordFeed(
        flock: updatedFlock,
        feedType: 'Starter Mash',
        feedCategory: 'Starter',
        inputQuantity: 2,
        inputUnit: 'bag',
        bagSizeKg: 50,
        date: DateTime.now(),
        inventoryItem: invItems.first,
        deductFromInventory: true,
      );

      final invAfterFeed = await db.select(db.inventoryItems).get();
      expect(invAfterFeed.first.quantity, 8);

      // Record weight
      await repo.recordWeight(
        flock: updatedFlock,
        date: DateTime.now(),
        sampleSize: 10,
        totalSampleWeightKg: 8.5,
      );
      final weights = await db.select(db.weightRecords).get();
      expect(weights.first.avgWeightKg, closeTo(0.85, 0.001));

      // Complete flock with sale
      await repo.completeFlock(
        flock: updatedFlock,
        finalBirdCount: 485,
        saleWeightKg: 950,
        saleAmount: 115000,
        buyerName: 'Trader A',
      );
      final completedFlock = await (db.select(db.flocks)
            ..where((t) => t.id.equals(flock.id)))
          .getSingle();
      expect(completedFlock.status, 'completed');

      // JSON backup & restore
      final backupJson = await db.exportToJson();
      await db.importFromJson(backupJson);
      final restoredFlocks = await db.select(db.flocks).get();
      expect(restoredFlocks.length, 1);
      expect(restoredFlocks.first.batchName, 'Batch T-1');
    });
  });

  group('PremiumAnimatedPillNavBar Widget Tests', () {
    testWidgets('Only active tab displays label; tapping switches active pill',
        (tester) async {
      int currentIndex = 0;
      const items = [
        PillNavItem(icon: LucideIcons.house, label: 'Home'),
        PillNavItem(icon: LucideIcons.bird, label: 'Flocks'),
        PillNavItem(icon: LucideIcons.heartPulse, label: 'Care'),
        PillNavItem(icon: LucideIcons.boxes, label: 'Inventory'),
        PillNavItem(icon: LucideIcons.chartColumn, label: 'Reports'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (ctx, setState) => Scaffold(
              bottomNavigationBar: PremiumAnimatedPillNavBar(
                currentIndex: currentIndex,
                items: items,
                onTap: (idx) => setState(() => currentIndex = idx),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Flocks'), findsNothing);
      expect(find.text('Care'), findsNothing);
      expect(find.text('Inventory'), findsNothing);
      expect(find.text('Reports'), findsNothing);

      await tester.tap(find.byIcon(LucideIcons.bird));
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsNothing);
      expect(find.text('Flocks'), findsOneWidget);
    });
  });
}
