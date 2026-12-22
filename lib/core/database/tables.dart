import 'package:drift/drift.dart';

class Farms extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get location => text().withDefault(const Constant(''))();
  TextColumn get ownerName => text().withDefault(const Constant('Farm Owner'))();
  TextColumn get currencyCode => text().withDefault(const Constant('INR'))();
  TextColumn get currencySymbol => text().withDefault(const Constant('₹'))();
  TextColumn get languageCode => text().withDefault(const Constant('en'))();
  TextColumn get weightUnit => text().withDefault(const Constant('kg'))();
  TextColumn get feedUnit => text().withDefault(const Constant('kg'))();
  RealColumn get bagSizeKg => real().withDefault(const Constant(50.0))();
  RealColumn get mortalityAlertThresholdPct =>
      real().withDefault(const Constant(2.0))();
  BoolColumn get notificationsEnabled =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get onboardingCompleted =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Sheds extends Table {
  TextColumn get id => text()();
  TextColumn get farmId => text()();
  TextColumn get name => text()();
  IntColumn get capacity => integer().withDefault(const Constant(1000))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Flocks extends Table {
  TextColumn get id => text()();
  TextColumn get farmId => text()();
  TextColumn get shedId => text()();
  TextColumn get batchName => text()();
  TextColumn get breed => text()();
  TextColumn get birdType => text().withDefault(const Constant('Broiler'))();
  IntColumn get initialQuantity => integer()();
  IntColumn get currentLiveBirds => integer()();
  DateTimeColumn get placementDate => dateTime()();
  RealColumn get initialWeightKg =>
      real().withDefault(const Constant(0.042))();
  TextColumn get supplierId => text().nullable()();
  TextColumn get supplierName => text().withDefault(const Constant(''))();
  RealColumn get purchaseCost => real().withDefault(const Constant(0.0))();
  TextColumn get status => text().withDefault(const Constant('active'))();
  DateTimeColumn get completedDate => dateTime().nullable()();
  IntColumn get finalBirdCount => integer().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class DailyLogs extends Table {
  TextColumn get id => text()();
  TextColumn get flockId => text()();
  TextColumn get shedId => text()();
  DateTimeColumn get date => dateTime()();
  IntColumn get mortalityCount => integer().withDefault(const Constant(0))();
  IntColumn get cullingCount => integer().withDefault(const Constant(0))();
  RealColumn get feedConsumedKg => real().withDefault(const Constant(0.0))();
  RealColumn get waterConsumedLiters =>
      real().withDefault(const Constant(0.0))();
  RealColumn get avgWeightKg => real().nullable()();
  RealColumn get temperatureC => real().nullable()();
  RealColumn get humidityPct => real().nullable()();
  TextColumn get observations => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class MortalityRecords extends Table {
  TextColumn get id => text()();
  TextColumn get flockId => text()();
  TextColumn get shedId => text()();
  DateTimeColumn get date => dateTime()();
  IntColumn get quantity => integer()();
  BoolColumn get isCulling => boolean().withDefault(const Constant(false))();
  TextColumn get reason => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class FeedRecords extends Table {
  TextColumn get id => text()();
  TextColumn get flockId => text()();
  TextColumn get shedId => text()();
  TextColumn get inventoryItemId => text().nullable()();
  TextColumn get feedType => text()();
  TextColumn get feedCategory =>
      text().withDefault(const Constant('Starter'))();
  RealColumn get quantityKg => real()();
  TextColumn get inputUnit => text().withDefault(const Constant('kg'))();
  RealColumn get inputQuantity => real()();
  DateTimeColumn get date => dateTime()();
  BoolColumn get deductedFromInventory =>
      boolean().withDefault(const Constant(false))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class WaterRecords extends Table {
  TextColumn get id => text()();
  TextColumn get flockId => text()();
  TextColumn get shedId => text()();
  DateTimeColumn get date => dateTime()();
  RealColumn get quantityLiters => real()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class WeightRecords extends Table {
  TextColumn get id => text()();
  TextColumn get flockId => text()();
  TextColumn get shedId => text()();
  DateTimeColumn get date => dateTime()();
  IntColumn get sampleSize => integer()();
  RealColumn get totalSampleWeightKg => real()();
  RealColumn get avgWeightKg => real()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class HealthRecords extends Table {
  TextColumn get id => text()();
  TextColumn get flockId => text()();
  TextColumn get shedId => text()();
  TextColumn get medicineName => text()();
  TextColumn get inventoryItemId => text().nullable()();
  DateTimeColumn get date => dateTime()();
  TextColumn get reason => text().withDefault(const Constant(''))();
  RealColumn get quantityUsed => real().withDefault(const Constant(0.0))();
  TextColumn get unit => text().withDefault(const Constant('ml'))();
  RealColumn get relatedExpense => real().withDefault(const Constant(0.0))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Vaccinations extends Table {
  TextColumn get id => text()();
  TextColumn get flockId => text()();
  TextColumn get shedId => text()();
  TextColumn get vaccineName => text()();
  DateTimeColumn get scheduledDate => dateTime()();
  DateTimeColumn get administeredDate => dateTime().nullable()();
  TextColumn get quantity => text().withDefault(const Constant(''))();
  TextColumn get status => text().withDefault(const Constant('upcoming'))();
  DateTimeColumn get nextReminderDate => dateTime().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class InventoryItems extends Table {
  TextColumn get id => text()();
  TextColumn get farmId => text()();
  TextColumn get name => text()();
  TextColumn get category => text()();
  TextColumn get sku => text().withDefault(const Constant(''))();
  RealColumn get quantity => real()();
  TextColumn get unit => text()();
  RealColumn get minThreshold => real().withDefault(const Constant(5.0))();
  RealColumn get purchasePrice => real().withDefault(const Constant(0.0))();
  TextColumn get supplierName => text().withDefault(const Constant(''))();
  DateTimeColumn get purchaseDate => dateTime()();
  DateTimeColumn get expiryDate => dateTime().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class StockTransactions extends Table {
  TextColumn get id => text()();
  TextColumn get inventoryItemId => text()();
  TextColumn get flockId => text().nullable()();
  TextColumn get transactionType => text()();
  RealColumn get quantityDelta => real()();
  RealColumn get unitPrice => real().withDefault(const Constant(0.0))();
  RealColumn get totalAmount => real().withDefault(const Constant(0.0))();
  DateTimeColumn get date => dateTime()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class FarmTasks extends Table {
  TextColumn get id => text()();
  TextColumn get farmId => text()();
  TextColumn get flockId => text().nullable()();
  TextColumn get shedId => text().nullable()();
  TextColumn get title => text()();
  DateTimeColumn get dueDateTime => dateTime()();
  TextColumn get assignedPerson => text().withDefault(const Constant(''))();
  TextColumn get priority => text().withDefault(const Constant('medium'))();
  TextColumn get repeatFrequency =>
      text().withDefault(const Constant('none'))();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  DateTimeColumn get completedAt => dateTime().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Expenses extends Table {
  TextColumn get id => text()();
  TextColumn get farmId => text()();
  TextColumn get flockId => text().nullable()();
  TextColumn get category => text()();
  TextColumn get title => text()();
  RealColumn get amount => real()();
  DateTimeColumn get date => dateTime()();
  TextColumn get supplierName => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Sales extends Table {
  TextColumn get id => text()();
  TextColumn get farmId => text()();
  TextColumn get flockId => text().nullable()();
  TextColumn get saleType => text().withDefault(const Constant('liveBirds'))();
  IntColumn get quantity => integer().withDefault(const Constant(0))();
  RealColumn get totalWeightKg => real().nullable()();
  RealColumn get ratePerUnit => real().withDefault(const Constant(0.0))();
  RealColumn get totalAmount => real()();
  TextColumn get buyerName => text().withDefault(const Constant(''))();
  DateTimeColumn get date => dateTime()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Suppliers extends Table {
  TextColumn get id => text()();
  TextColumn get farmId => text()();
  TextColumn get name => text()();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get category => text().withDefault(const Constant('General'))();
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class FarmUsers extends Table {
  TextColumn get id => text()();
  TextColumn get farmId => text()();
  TextColumn get name => text()();
  TextColumn get role => text().withDefault(const Constant('owner'))();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get email => text().withDefault(const Constant(''))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class AppNotifications extends Table {
  TextColumn get id => text()();
  TextColumn get farmId => text()();
  TextColumn get type => text()();
  TextColumn get title => text()();
  TextColumn get body => text()();
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();
  DateTimeColumn get scheduledAt => dateTime()();
  TextColumn get relatedEntityId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
