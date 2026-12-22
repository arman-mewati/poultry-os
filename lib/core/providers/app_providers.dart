import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../l10n/app_strings.dart';
import '../services/notification_service.dart';

const _uuid = Uuid();

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final farmStreamProvider = StreamProvider<Farm?>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.farms)..limit(1)).watchSingleOrNull();
});

final stringsProvider = Provider<AppStrings>((ref) {
  final farm = ref.watch(farmStreamProvider).value;
  return AppStrings(farm?.languageCode ?? 'en');
});

final shedsStreamProvider = StreamProvider<List<Shed>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.sheds)
        ..orderBy([(t) => OrderingTerm.asc(t.name)]))
      .watch();
});

final flocksStreamProvider = StreamProvider<List<Flock>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.flocks)
        ..orderBy([(t) => OrderingTerm.desc(t.placementDate)]))
      .watch();
});

final dailyLogsStreamProvider = StreamProvider<List<DailyLog>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.dailyLogs)
        ..orderBy([(t) => OrderingTerm.desc(t.date)]))
      .watch();
});

final mortalityStreamProvider = StreamProvider<List<MortalityRecord>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.mortalityRecords)
        ..orderBy([(t) => OrderingTerm.desc(t.date)]))
      .watch();
});

final feedStreamProvider = StreamProvider<List<FeedRecord>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.feedRecords)
        ..orderBy([(t) => OrderingTerm.desc(t.date)]))
      .watch();
});

final waterStreamProvider = StreamProvider<List<WaterRecord>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.waterRecords)
        ..orderBy([(t) => OrderingTerm.desc(t.date)]))
      .watch();
});

final weightStreamProvider = StreamProvider<List<WeightRecord>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.weightRecords)
        ..orderBy([(t) => OrderingTerm.desc(t.date)]))
      .watch();
});

final healthStreamProvider = StreamProvider<List<HealthRecord>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.healthRecords)
        ..orderBy([(t) => OrderingTerm.desc(t.date)]))
      .watch();
});

final vaccinationsStreamProvider = StreamProvider<List<Vaccination>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.vaccinations)
        ..orderBy([(t) => OrderingTerm.asc(t.scheduledDate)]))
      .watch();
});

final inventoryStreamProvider = StreamProvider<List<InventoryItem>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.inventoryItems)
        ..orderBy([(t) => OrderingTerm.asc(t.name)]))
      .watch();
});

final stockTransactionsStreamProvider =
    StreamProvider<List<StockTransaction>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.stockTransactions)
        ..orderBy([(t) => OrderingTerm.desc(t.date)]))
      .watch();
});

final tasksStreamProvider = StreamProvider<List<FarmTask>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.farmTasks)
        ..orderBy([(t) => OrderingTerm.asc(t.dueDateTime)]))
      .watch();
});

final expensesStreamProvider = StreamProvider<List<Expense>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.expenses)
        ..orderBy([(t) => OrderingTerm.desc(t.date)]))
      .watch();
});

final salesStreamProvider = StreamProvider<List<Sale>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.sales)
        ..orderBy([(t) => OrderingTerm.desc(t.date)]))
      .watch();
});

final notificationsStreamProvider =
    StreamProvider<List<AppNotification>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.appNotifications)
        ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
      .watch();
});

final farmRepoProvider = Provider<FarmRepository>((ref) {
  return FarmRepository(ref.watch(databaseProvider));
});

class FarmRepository {
  final AppDatabase db;
  FarmRepository(this.db);

  Future<Farm> ensureDefaultFarm({
    required String name,
    required String location,
    required String ownerName,
    String firstShedName = 'Shed 1',
    int firstShedCapacity = 2000,
    String languageCode = 'en',
  }) async {
    final now = DateTime.now();
    final existing = await (db.select(db.farms)..limit(1)).getSingleOrNull();
    if (existing != null) {
      final updated = existing.copyWith(
        name: name,
        location: location,
        ownerName: ownerName,
        languageCode: languageCode,
        onboardingCompleted: true,
        updatedAt: now,
      );
      await db.update(db.farms).replace(updated);
      return updated;
    }

    final farmId = _uuid.v4();
    final farm = Farm(
      id: farmId,
      name: name,
      location: location,
      ownerName: ownerName,
      currencyCode: 'INR',
      currencySymbol: '₹',
      languageCode: languageCode,
      weightUnit: 'kg',
      feedUnit: 'kg',
      bagSizeKg: 50.0,
      mortalityAlertThresholdPct: 2.0,
      notificationsEnabled: true,
      onboardingCompleted: true,
      createdAt: now,
      updatedAt: now,
    );

    await db.transaction(() async {
      await db.into(db.farms).insert(farm);
      await db.into(db.sheds).insert(Shed(
            id: _uuid.v4(),
            farmId: farmId,
            name: firstShedName,
            capacity: firstShedCapacity,
            isActive: true,
            notes: 'Primary poultry shed',
            createdAt: now,
            updatedAt: now,
          ));
      await db.into(db.farmUsers).insert(FarmUser(
            id: _uuid.v4(),
            farmId: farmId,
            name: ownerName,
            role: 'owner',
            phone: '',
            email: '',
            isActive: true,
            createdAt: now,
            updatedAt: now,
          ));
    });

    return farm;
  }

  Future<void> updateFarmSettings(Farm updated) async {
    await db.update(db.farms).replace(
          updated.copyWith(updatedAt: DateTime.now()),
        );
  }

  Future<Shed> addShed({
    required String farmId,
    required String name,
    required int capacity,
    String notes = '',
  }) async {
    final now = DateTime.now();
    final shed = Shed(
      id: _uuid.v4(),
      farmId: farmId,
      name: name,
      capacity: capacity,
      isActive: true,
      notes: notes,
      createdAt: now,
      updatedAt: now,
    );
    await db.into(db.sheds).insert(shed);
    return shed;
  }

  Future<Flock> addFlock({
    required String farmId,
    required String shedId,
    required String batchName,
    required String breed,
    required String birdType,
    required int initialQuantity,
    required DateTime placementDate,
    required double initialWeightKg,
    required String supplierName,
    required double purchaseCost,
    String notes = '',
  }) async {
    final now = DateTime.now();
    final flockId = _uuid.v4();
    final flock = Flock(
      id: flockId,
      farmId: farmId,
      shedId: shedId,
      batchName: batchName,
      breed: breed,
      birdType: birdType,
      initialQuantity: initialQuantity,
      currentLiveBirds: initialQuantity,
      placementDate: placementDate,
      initialWeightKg: initialWeightKg,
      supplierId: null,
      supplierName: supplierName,
      purchaseCost: purchaseCost,
      status: 'active',
      completedDate: null,
      finalBirdCount: null,
      notes: notes,
      createdAt: now,
      updatedAt: now,
    );

    await db.transaction(() async {
      await db.into(db.flocks).insert(flock);
      if (purchaseCost > 0) {
        await db.into(db.expenses).insert(Expense(
              id: _uuid.v4(),
              farmId: farmId,
              flockId: flockId,
              category: 'chickPurchase',
              title: 'Chick Purchase - $batchName',
              amount: purchaseCost,
              date: placementDate,
              supplierName: supplierName,
              notes: '$initialQuantity birds ($breed)',
              createdAt: now,
              updatedAt: now,
            ));
      }
    });

    return flock;
  }

  Future<void> completeFlock({
    required Flock flock,
    required int finalBirdCount,
    double? saleWeightKg,
    double? saleAmount,
    String buyerName = '',
    String notes = '',
  }) async {
    final now = DateTime.now();
    await db.transaction(() async {
      await db.update(db.flocks).replace(
            flock.copyWith(
              status: 'completed',
              completedDate: Value(now),
              finalBirdCount: Value(finalBirdCount),
              currentLiveBirds: finalBirdCount,
              notes: notes.isNotEmpty ? notes : flock.notes,
              updatedAt: now,
            ),
          );

      if (saleAmount != null && saleAmount > 0) {
        await db.into(db.sales).insert(Sale(
              id: _uuid.v4(),
              farmId: flock.farmId,
              flockId: flock.id,
              saleType: 'liveBirds',
              quantity: finalBirdCount,
              totalWeightKg: saleWeightKg,
              ratePerUnit: finalBirdCount > 0 ? saleAmount / finalBirdCount : 0,
              totalAmount: saleAmount,
              buyerName: buyerName,
              date: now,
              notes: 'Batch completion sale (${flock.batchName})',
              createdAt: now,
              updatedAt: now,
            ));
      }
    });
  }

  Future<void> archiveFlock(Flock flock) async {
    await db.update(db.flocks).replace(
          flock.copyWith(status: 'archived', updatedAt: DateTime.now()),
        );
  }

  Future<void> recordMortality({
    required Flock flock,
    required DateTime date,
    required int quantity,
    bool isCulling = false,
    String reason = '',
    String notes = '',
  }) async {
    final now = DateTime.now();
    final updatedLive =
        (flock.currentLiveBirds - quantity).clamp(0, flock.initialQuantity);

    await db.transaction(() async {
      await db.into(db.mortalityRecords).insert(MortalityRecord(
            id: _uuid.v4(),
            flockId: flock.id,
            shedId: flock.shedId,
            date: date,
            quantity: quantity,
            isCulling: isCulling,
            reason: reason,
            notes: notes,
            createdAt: now,
            updatedAt: now,
          ));

      await db.update(db.flocks).replace(
            flock.copyWith(currentLiveBirds: updatedLive, updatedAt: now),
          );

      final farm = await (db.select(db.farms)
            ..where((t) => t.id.equals(flock.farmId)))
          .getSingleOrNull();
      final threshold = farm?.mortalityAlertThresholdPct ?? 2.0;
      final pct = flock.currentLiveBirds > 0
          ? (quantity / flock.currentLiveBirds) * 100
          : 0.0;
      if (pct >= threshold && quantity > 0) {
        final notifTitle = 'High Mortality Alert (${flock.batchName})';
        final notifBody =
            '$quantity birds recorded (${pct.toStringAsFixed(1)}% of live flock).';
        await db.into(db.appNotifications).insert(AppNotification(
              id: _uuid.v4(),
              farmId: flock.farmId,
              type: 'mortalityAlert',
              title: notifTitle,
              body: notifBody,
              isRead: false,
              scheduledAt: now,
              relatedEntityId: flock.id,
              createdAt: now,
              updatedAt: now,
            ));
        if (farm?.notificationsEnabled ?? true) {
          await NotificationService.instance.showImmediate(
            id: now.millisecondsSinceEpoch % 100000,
            title: notifTitle,
            body: notifBody,
          );
        }
      }
    });
  }

  Future<void> recordFeed({
    required Flock flock,
    required String feedType,
    required String feedCategory,
    required double inputQuantity,
    required String inputUnit,
    required double bagSizeKg,
    required DateTime date,
    InventoryItem? inventoryItem,
    bool deductFromInventory = true,
    String notes = '',
  }) async {
    final now = DateTime.now();
    final quantityKg =
        inputUnit == 'bag' ? inputQuantity * bagSizeKg : inputQuantity;

    await db.transaction(() async {
      await db.into(db.feedRecords).insert(FeedRecord(
            id: _uuid.v4(),
            flockId: flock.id,
            shedId: flock.shedId,
            inventoryItemId: inventoryItem?.id,
            feedType: feedType,
            feedCategory: feedCategory,
            quantityKg: quantityKg,
            inputUnit: inputUnit,
            inputQuantity: inputQuantity,
            date: date,
            deductedFromInventory:
                deductFromInventory && inventoryItem != null,
            notes: notes,
            createdAt: now,
            updatedAt: now,
          ));

      if (deductFromInventory && inventoryItem != null) {
        final delta = inventoryItem.unit.toLowerCase().contains('bag')
            ? (inputUnit == 'bag' ? inputQuantity : inputQuantity / bagSizeKg)
            : quantityKg;
        final newQty = (inventoryItem.quantity - delta).clamp(0.0, 9999999.0);
        await db.update(db.inventoryItems).replace(
              inventoryItem.copyWith(quantity: newQty, updatedAt: now),
            );
        await db.into(db.stockTransactions).insert(StockTransaction(
              id: _uuid.v4(),
              inventoryItemId: inventoryItem.id,
              flockId: flock.id,
              transactionType: 'feedConsumption',
              quantityDelta: -delta,
              unitPrice: 0,
              totalAmount: 0,
              date: date,
              notes: 'Feed for ${flock.batchName} ($feedCategory)',
              createdAt: now,
              updatedAt: now,
            ));

        if (newQty <= inventoryItem.minThreshold) {
          final title = 'Low Stock: ${inventoryItem.name}';
          final body =
              'Current stock: ${newQty.toStringAsFixed(1)} ${inventoryItem.unit}.';
          await db.into(db.appNotifications).insert(AppNotification(
                id: _uuid.v4(),
                farmId: flock.farmId,
                type: 'lowInventory',
                title: title,
                body: body,
                isRead: false,
                scheduledAt: now,
                relatedEntityId: inventoryItem.id,
                createdAt: now,
                updatedAt: now,
              ));
        }
      }
    });
  }

  Future<void> recordWater({
    required Flock flock,
    required DateTime date,
    required double quantityLiters,
    String notes = '',
  }) async {
    final now = DateTime.now();
    await db.into(db.waterRecords).insert(WaterRecord(
          id: _uuid.v4(),
          flockId: flock.id,
          shedId: flock.shedId,
          date: date,
          quantityLiters: quantityLiters,
          notes: notes,
          createdAt: now,
          updatedAt: now,
        ));
  }

  Future<void> recordWeight({
    required Flock flock,
    required DateTime date,
    required int sampleSize,
    required double totalSampleWeightKg,
    String notes = '',
  }) async {
    final now = DateTime.now();
    final avg = sampleSize > 0 ? totalSampleWeightKg / sampleSize : 0.0;
    await db.into(db.weightRecords).insert(WeightRecord(
          id: _uuid.v4(),
          flockId: flock.id,
          shedId: flock.shedId,
          date: date,
          sampleSize: sampleSize,
          totalSampleWeightKg: totalSampleWeightKg,
          avgWeightKg: avg,
          notes: notes,
          createdAt: now,
          updatedAt: now,
        ));
  }

  Future<void> recordDailyLog({
    required Flock flock,
    required DateTime date,
    int mortalityCount = 0,
    int cullingCount = 0,
    double feedConsumedKg = 0,
    double waterConsumedLiters = 0,
    double? avgWeightKg,
    double? temperatureC,
    double? humidityPct,
    String observations = '',
    String notes = '',
  }) async {
    final now = DateTime.now();
    await db.transaction(() async {
      await db.into(db.dailyLogs).insert(DailyLog(
            id: _uuid.v4(),
            flockId: flock.id,
            shedId: flock.shedId,
            date: date,
            mortalityCount: mortalityCount,
            cullingCount: cullingCount,
            feedConsumedKg: feedConsumedKg,
            waterConsumedLiters: waterConsumedLiters,
            avgWeightKg: avgWeightKg,
            temperatureC: temperatureC,
            humidityPct: humidityPct,
            observations: observations,
            notes: notes,
            createdAt: now,
            updatedAt: now,
          ));
      if (mortalityCount + cullingCount > 0) {
        await recordMortality(
          flock: flock,
          date: date,
          quantity: mortalityCount + cullingCount,
          isCulling: cullingCount > 0 && mortalityCount == 0,
          reason: observations,
          notes: notes,
        );
      }
      if (feedConsumedKg > 0) {
        await db.into(db.feedRecords).insert(FeedRecord(
              id: _uuid.v4(),
              flockId: flock.id,
              shedId: flock.shedId,
              inventoryItemId: null,
              feedType: 'Daily Log Feed',
              feedCategory: 'Standard',
              quantityKg: feedConsumedKg,
              inputUnit: 'kg',
              inputQuantity: feedConsumedKg,
              date: date,
              deductedFromInventory: false,
              notes: notes,
              createdAt: now,
              updatedAt: now,
            ));
      }
      if (waterConsumedLiters > 0) {
        await recordWater(
          flock: flock,
          date: date,
          quantityLiters: waterConsumedLiters,
          notes: notes,
        );
      }
      if (avgWeightKg != null && avgWeightKg > 0) {
        await db.into(db.weightRecords).insert(WeightRecord(
              id: _uuid.v4(),
              flockId: flock.id,
              shedId: flock.shedId,
              date: date,
              sampleSize: 10,
              totalSampleWeightKg: avgWeightKg * 10,
              avgWeightKg: avgWeightKg,
              notes: 'From daily log',
              createdAt: now,
              updatedAt: now,
            ));
      }
    });
  }

  Future<void> addVaccination({
    required Flock flock,
    required String vaccineName,
    required DateTime scheduledDate,
    String quantity = '',
    String notes = '',
  }) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final schedDay =
        DateTime(scheduledDate.year, scheduledDate.month, scheduledDate.day);
    final status = schedDay.isBefore(today)
        ? 'overdue'
        : schedDay == today
            ? 'dueToday'
            : 'upcoming';
    final id = _uuid.v4();

    await db.into(db.vaccinations).insert(Vaccination(
          id: id,
          flockId: flock.id,
          shedId: flock.shedId,
          vaccineName: vaccineName,
          scheduledDate: scheduledDate,
          administeredDate: null,
          quantity: quantity,
          status: status,
          nextReminderDate: scheduledDate,
          notes: notes,
          createdAt: now,
          updatedAt: now,
        ));

    await NotificationService.instance.scheduleReminder(
      id: id.hashCode.abs() % 100000,
      title: 'Vaccination Due: $vaccineName',
      body: 'Scheduled for batch ${flock.batchName}.',
      scheduledDate: scheduledDate,
    );
  }

  Future<void> completeVaccination(Vaccination vax) async {
    final now = DateTime.now();
    await db.update(db.vaccinations).replace(
          vax.copyWith(
            status: 'completed',
            administeredDate: Value(now),
            updatedAt: now,
          ),
        );
  }

  Future<void> addHealthRecord({
    required Flock flock,
    required String medicineName,
    required DateTime date,
    required String reason,
    required double quantityUsed,
    required String unit,
    double relatedExpense = 0,
    InventoryItem? inventoryItem,
    String notes = '',
  }) async {
    final now = DateTime.now();
    await db.transaction(() async {
      await db.into(db.healthRecords).insert(HealthRecord(
            id: _uuid.v4(),
            flockId: flock.id,
            shedId: flock.shedId,
            medicineName: medicineName,
            inventoryItemId: inventoryItem?.id,
            date: date,
            reason: reason,
            quantityUsed: quantityUsed,
            unit: unit,
            relatedExpense: relatedExpense,
            notes: notes,
            createdAt: now,
            updatedAt: now,
          ));

      if (relatedExpense > 0) {
        await db.into(db.expenses).insert(Expense(
              id: _uuid.v4(),
              farmId: flock.farmId,
              flockId: flock.id,
              category: 'medicine',
              title: 'Medicine - $medicineName',
              amount: relatedExpense,
              date: date,
              supplierName: '',
              notes: reason,
              createdAt: now,
              updatedAt: now,
            ));
      }

      if (inventoryItem != null) {
        final newQty =
            (inventoryItem.quantity - quantityUsed).clamp(0.0, 9999999.0);
        await db.update(db.inventoryItems).replace(
              inventoryItem.copyWith(quantity: newQty, updatedAt: now),
            );
        await db.into(db.stockTransactions).insert(StockTransaction(
              id: _uuid.v4(),
              inventoryItemId: inventoryItem.id,
              flockId: flock.id,
              transactionType: 'medicineUsage',
              quantityDelta: -quantityUsed,
              unitPrice: 0,
              totalAmount: relatedExpense,
              date: date,
              notes: '$medicineName ($reason)',
              createdAt: now,
              updatedAt: now,
            ));
      }
    });
  }

  Future<void> addTask({
    required String farmId,
    required String title,
    required DateTime dueDateTime,
    String? flockId,
    String? shedId,
    String assignedPerson = '',
    String priority = 'medium',
    String repeatFrequency = 'none',
    String notes = '',
  }) async {
    final now = DateTime.now();
    final id = _uuid.v4();
    await db.into(db.farmTasks).insert(FarmTask(
          id: id,
          farmId: farmId,
          flockId: flockId,
          shedId: shedId,
          title: title,
          dueDateTime: dueDateTime,
          assignedPerson: assignedPerson,
          priority: priority,
          repeatFrequency: repeatFrequency,
          status: 'pending',
          completedAt: null,
          notes: notes,
          createdAt: now,
          updatedAt: now,
        ));

    await NotificationService.instance.scheduleReminder(
      id: id.hashCode.abs() % 100000,
      title: 'Farm Task Reminder',
      body: title,
      scheduledDate: dueDateTime,
    );
  }

  Future<void> toggleTaskStatus(FarmTask task) async {
    final now = DateTime.now();
    final nextStatus = task.status == 'completed' ? 'pending' : 'completed';
    await db.update(db.farmTasks).replace(
          task.copyWith(
            status: nextStatus,
            completedAt: Value(nextStatus == 'completed' ? now : null),
            updatedAt: now,
          ),
        );
  }

  Future<void> addInventoryItem({
    required String farmId,
    required String name,
    required String category,
    String sku = '',
    required double quantity,
    required String unit,
    required double minThreshold,
    required double purchasePrice,
    String supplierName = '',
    required DateTime purchaseDate,
    DateTime? expiryDate,
    String notes = '',
  }) async {
    final now = DateTime.now();
    final itemId = _uuid.v4();
    await db.transaction(() async {
      await db.into(db.inventoryItems).insert(InventoryItem(
            id: itemId,
            farmId: farmId,
            name: name,
            category: category,
            sku: sku,
            quantity: quantity,
            unit: unit,
            minThreshold: minThreshold,
            purchasePrice: purchasePrice,
            supplierName: supplierName,
            purchaseDate: purchaseDate,
            expiryDate: expiryDate,
            notes: notes,
            createdAt: now,
            updatedAt: now,
          ));

      await db.into(db.stockTransactions).insert(StockTransaction(
            id: _uuid.v4(),
            inventoryItemId: itemId,
            flockId: null,
            transactionType: 'purchase',
            quantityDelta: quantity,
            unitPrice: quantity > 0 ? purchasePrice / quantity : 0,
            totalAmount: purchasePrice,
            date: purchaseDate,
            notes: 'Initial stock ($supplierName)',
            createdAt: now,
            updatedAt: now,
          ));

      if (purchasePrice > 0) {
        final expCategory = category == 'Poultry Feed'
            ? 'feed'
            : (category == 'Medicines' || category == 'Vaccines')
                ? 'medicine'
                : 'other';
        await db.into(db.expenses).insert(Expense(
              id: _uuid.v4(),
              farmId: farmId,
              flockId: null,
              category: expCategory,
              title: 'Stock Purchase - $name',
              amount: purchasePrice,
              date: purchaseDate,
              supplierName: supplierName,
              notes: '$quantity $unit',
              createdAt: now,
              updatedAt: now,
            ));
      }
    });
  }

  Future<void> adjustStock({
    required InventoryItem item,
    required String transactionType,
    required double quantityDelta,
    double totalAmount = 0,
    String notes = '',
  }) async {
    final now = DateTime.now();
    final newQty = (item.quantity + quantityDelta).clamp(0.0, 9999999.0);
    await db.transaction(() async {
      await db.update(db.inventoryItems).replace(
            item.copyWith(quantity: newQty, updatedAt: now),
          );
      await db.into(db.stockTransactions).insert(StockTransaction(
            id: _uuid.v4(),
            inventoryItemId: item.id,
            flockId: null,
            transactionType: transactionType,
            quantityDelta: quantityDelta,
            unitPrice:
                quantityDelta.abs() > 0 ? totalAmount / quantityDelta.abs() : 0,
            totalAmount: totalAmount,
            date: now,
            notes: notes,
            createdAt: now,
            updatedAt: now,
          ));

      if (transactionType == 'purchase' && totalAmount > 0) {
        final expCategory = item.category == 'Poultry Feed'
            ? 'feed'
            : (item.category == 'Medicines' || item.category == 'Vaccines')
                ? 'medicine'
                : 'other';
        await db.into(db.expenses).insert(Expense(
              id: _uuid.v4(),
              farmId: item.farmId,
              flockId: null,
              category: expCategory,
              title: 'Restock - ${item.name}',
              amount: totalAmount,
              date: now,
              supplierName: item.supplierName,
              notes: notes,
              createdAt: now,
              updatedAt: now,
            ));
      }
    });
  }

  Future<void> addExpense({
    required String farmId,
    String? flockId,
    required String category,
    required String title,
    required double amount,
    required DateTime date,
    String supplierName = '',
    String notes = '',
  }) async {
    final now = DateTime.now();
    await db.into(db.expenses).insert(Expense(
          id: _uuid.v4(),
          farmId: farmId,
          flockId: flockId,
          category: category,
          title: title,
          amount: amount,
          date: date,
          supplierName: supplierName,
          notes: notes,
          createdAt: now,
          updatedAt: now,
        ));
  }

  Future<void> addSale({
    required String farmId,
    String? flockId,
    required String saleType,
    required int quantity,
    double? totalWeightKg,
    required double totalAmount,
    String buyerName = '',
    required DateTime date,
    String notes = '',
  }) async {
    final now = DateTime.now();
    await db.into(db.sales).insert(Sale(
          id: _uuid.v4(),
          farmId: farmId,
          flockId: flockId,
          saleType: saleType,
          quantity: quantity,
          totalWeightKg: totalWeightKg,
          ratePerUnit: quantity > 0 ? totalAmount / quantity : 0,
          totalAmount: totalAmount,
          buyerName: buyerName,
          date: date,
          notes: notes,
          createdAt: now,
          updatedAt: now,
        ));
  }

  Future<void> markAllNotificationsRead(String farmId) async {
    await (db.update(db.appNotifications)
          ..where((t) => t.farmId.equals(farmId)))
        .write(const AppNotificationsCompanion(isRead: Value(true)));
  }

  /// Seeds realistic starter sample data if requested during onboarding or demo.
  Future<void> seedSampleData(String farmId, String shedId) async {
    final now = DateTime.now();
    final placement = now.subtract(const Duration(days: 18));
    final flock = await addFlock(
      farmId: farmId,
      shedId: shedId,
      batchName: 'Batch B-101',
      breed: 'Cobb 400',
      birdType: 'Broiler',
      initialQuantity: 2000,
      placementDate: placement,
      initialWeightKg: 0.042,
      supplierName: 'Venkateshwara Hatcheries',
      purchaseCost: 76000,
      notes: 'Healthy day-old chicks placed in Shed 1',
    );

    final feedItemId = _uuid.v4();
    await db.into(db.inventoryItems).insert(InventoryItem(
          id: feedItemId,
          farmId: farmId,
          name: 'Broiler Finisher Mash',
          category: 'Poultry Feed',
          sku: 'FD-FIN-50',
          quantity: 18,
          unit: 'bags',
          minThreshold: 5,
          purchasePrice: 36000,
          supplierName: 'Godrej Agrovet',
          purchaseDate: now.subtract(const Duration(days: 5)),
          expiryDate: now.add(const Duration(days: 120)),
          notes: '50 kg bags',
          createdAt: now,
          updatedAt: now,
        ));

    // Seed last 7 days of feed, water, mortality, weight
    for (int i = 6; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      await db.into(db.feedRecords).insert(FeedRecord(
            id: _uuid.v4(),
            flockId: flock.id,
            shedId: shedId,
            inventoryItemId: feedItemId,
            feedType: 'Broiler Finisher Mash',
            feedCategory: 'Finisher',
            quantityKg: 145 + (6 - i) * 8.0,
            inputUnit: 'kg',
            inputQuantity: 145 + (6 - i) * 8.0,
            date: d,
            deductedFromInventory: false,
            notes: '',
            createdAt: d,
            updatedAt: d,
          ));
      await db.into(db.waterRecords).insert(WaterRecord(
            id: _uuid.v4(),
            flockId: flock.id,
            shedId: shedId,
            date: d,
            quantityLiters: 290 + (6 - i) * 14.0,
            notes: '',
            createdAt: d,
            updatedAt: d,
          ));
      if (i % 2 == 0) {
        await db.into(db.mortalityRecords).insert(MortalityRecord(
              id: _uuid.v4(),
              flockId: flock.id,
              shedId: shedId,
              date: d,
              quantity: i == 0 ? 2 : 3,
              isCulling: false,
              reason: 'Natural',
              notes: '',
              createdAt: d,
              updatedAt: d,
            ));
      }
      if (i == 6 || i == 3 || i == 0) {
        final avgW = i == 6 ? 0.42 : (i == 3 ? 0.65 : 0.88);
        await db.into(db.weightRecords).insert(WeightRecord(
              id: _uuid.v4(),
              flockId: flock.id,
              shedId: shedId,
              date: d,
              sampleSize: 20,
              totalSampleWeightKg: avgW * 20,
              avgWeightKg: avgW,
              notes: 'Routine weekly weighing',
              createdAt: d,
              updatedAt: d,
            ));
      }
    }

    await db.update(db.flocks).replace(
          flock.copyWith(currentLiveBirds: 1989, updatedAt: now),
        );

    await addVaccination(
      flock: flock,
      vaccineName: 'Lasota Booster (ND)',
      scheduledDate: now.add(const Duration(days: 2)),
      quantity: '2000 doses',
      notes: 'Via drinking water',
    );

    await addTask(
      farmId: farmId,
      flockId: flock.id,
      shedId: shedId,
      title: 'Morning Feed & Drinker Check',
      dueDateTime: DateTime(now.year, now.month, now.day, 9, 0),
      assignedPerson: 'Ramesh',
      priority: 'high',
      repeatFrequency: 'daily',
    );
    await addTask(
      farmId: farmId,
      flockId: flock.id,
      shedId: shedId,
      title: 'Shed Temperature & Litter Check',
      dueDateTime: DateTime(now.year, now.month, now.day, 14, 0),
      assignedPerson: 'Suresh',
      priority: 'medium',
      repeatFrequency: 'daily',
    );
  }
}
