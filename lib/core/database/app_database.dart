import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Farms,
  Sheds,
  Flocks,
  DailyLogs,
  MortalityRecords,
  FeedRecords,
  WaterRecords,
  WeightRecords,
  HealthRecords,
  Vaccinations,
  InventoryItems,
  StockTransactions,
  FarmTasks,
  Expenses,
  Sales,
  Suppliers,
  FarmUsers,
  AppNotifications,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'poultry_os_db');
  }

  /// Export the entire local database to a structured JSON string for backup.
  Future<String> exportToJson() async {
    final data = <String, dynamic>{
      'version': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'farms': (await select(farms).get()).map((e) => e.toJson()).toList(),
      'sheds': (await select(sheds).get()).map((e) => e.toJson()).toList(),
      'flocks': (await select(flocks).get()).map((e) => e.toJson()).toList(),
      'dailyLogs':
          (await select(dailyLogs).get()).map((e) => e.toJson()).toList(),
      'mortalityRecords': (await select(mortalityRecords).get())
          .map((e) => e.toJson())
          .toList(),
      'feedRecords':
          (await select(feedRecords).get()).map((e) => e.toJson()).toList(),
      'waterRecords':
          (await select(waterRecords).get()).map((e) => e.toJson()).toList(),
      'weightRecords':
          (await select(weightRecords).get()).map((e) => e.toJson()).toList(),
      'healthRecords':
          (await select(healthRecords).get()).map((e) => e.toJson()).toList(),
      'vaccinations':
          (await select(vaccinations).get()).map((e) => e.toJson()).toList(),
      'inventoryItems':
          (await select(inventoryItems).get()).map((e) => e.toJson()).toList(),
      'stockTransactions': (await select(stockTransactions).get())
          .map((e) => e.toJson())
          .toList(),
      'farmTasks':
          (await select(farmTasks).get()).map((e) => e.toJson()).toList(),
      'expenses':
          (await select(expenses).get()).map((e) => e.toJson()).toList(),
      'sales': (await select(sales).get()).map((e) => e.toJson()).toList(),
      'suppliers':
          (await select(suppliers).get()).map((e) => e.toJson()).toList(),
      'farmUsers':
          (await select(farmUsers).get()).map((e) => e.toJson()).toList(),
      'appNotifications': (await select(appNotifications).get())
          .map((e) => e.toJson())
          .toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// Restore the entire database from a JSON backup inside a transaction.
  Future<void> importFromJson(String jsonString) async {
    final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
    await transaction(() async {
      await delete(appNotifications).go();
      await delete(farmUsers).go();
      await delete(suppliers).go();
      await delete(sales).go();
      await delete(expenses).go();
      await delete(farmTasks).go();
      await delete(stockTransactions).go();
      await delete(inventoryItems).go();
      await delete(vaccinations).go();
      await delete(healthRecords).go();
      await delete(weightRecords).go();
      await delete(waterRecords).go();
      await delete(feedRecords).go();
      await delete(mortalityRecords).go();
      await delete(dailyLogs).go();
      await delete(flocks).go();
      await delete(sheds).go();
      await delete(farms).go();

      Future<void> insertList<T extends Table, D extends DataClass>(
        TableInfo<T, D> table,
        String key,
        D Function(Map<String, dynamic>) fromJson,
      ) async {
        final list = (decoded[key] as List<dynamic>?) ?? const [];
        for (final item in list) {
          final row = fromJson(item as Map<String, dynamic>);
          await into(table).insert(row as Insertable<D>);
        }
      }

      await insertList(farms, 'farms', Farm.fromJson);
      await insertList(sheds, 'sheds', Shed.fromJson);
      await insertList(flocks, 'flocks', Flock.fromJson);
      await insertList(dailyLogs, 'dailyLogs', DailyLog.fromJson);
      await insertList(
          mortalityRecords, 'mortalityRecords', MortalityRecord.fromJson);
      await insertList(feedRecords, 'feedRecords', FeedRecord.fromJson);
      await insertList(waterRecords, 'waterRecords', WaterRecord.fromJson);
      await insertList(weightRecords, 'weightRecords', WeightRecord.fromJson);
      await insertList(healthRecords, 'healthRecords', HealthRecord.fromJson);
      await insertList(vaccinations, 'vaccinations', Vaccination.fromJson);
      await insertList(inventoryItems, 'inventoryItems', InventoryItem.fromJson);
      await insertList(
          stockTransactions, 'stockTransactions', StockTransaction.fromJson);
      await insertList(farmTasks, 'farmTasks', FarmTask.fromJson);
      await insertList(expenses, 'expenses', Expense.fromJson);
      await insertList(sales, 'sales', Sale.fromJson);
      await insertList(suppliers, 'suppliers', Supplier.fromJson);
      await insertList(farmUsers, 'farmUsers', FarmUser.fromJson);
      await insertList(
          appNotifications, 'appNotifications', AppNotification.fromJson);
    });
  }
}
