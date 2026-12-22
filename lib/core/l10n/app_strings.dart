class AppStrings {
  final String lang;
  const AppStrings(this.lang);

  bool get isHi => lang == 'hi';

  String get appName => 'PoultryOS';
  String get tabHome => isHi ? 'होम' : 'Home';
  String get tabFlocks => isHi ? 'बैच' : 'Flocks';
  String get tabCare => isHi ? 'देखभाल' : 'Care';
  String get tabInventory => isHi ? 'स्टॉक' : 'Inventory';
  String get tabReports => isHi ? 'रिपोर्ट' : 'Reports';

  String get goodMorning => isHi ? 'सुप्रभात' : 'Good Morning';
  String get goodAfternoon => isHi ? 'नमस्कार' : 'Good Afternoon';
  String get goodEvening => isHi ? 'शुभ संध्या' : 'Good Evening';

  String get activeFarmOverview =>
      isHi ? 'सक्रिय फ़ार्म अवलोकन' : 'Active Farm Overview';
  String get liveBirds => isHi ? 'जीवित पक्षी' : 'Live Birds';
  String get todaysMortality => isHi ? 'आज की मृत्यु' : "Today's Mortality";
  String get feedConsumed => isHi ? 'आज का दाना' : 'Feed Consumed';
  String get waterConsumption => isHi ? 'पानी की खपत' : 'Water Consumption';
  String get averageWeight => isHi ? 'औसत वजन' : 'Average Weight';
  String get feedStock => isHi ? 'दाना स्टॉक' : 'Feed Stock';

  String get quickActions => isHi ? 'त्वरित कार्य' : 'Quick Actions';
  String get addMortality => isHi ? 'मृत्यु दर्ज करें' : 'Add Mortality';
  String get addFeed => isHi ? 'दाना दर्ज करें' : 'Add Feed';
  String get recordWeight => isHi ? 'वजन दर्ज करें' : 'Record Weight';
  String get addWater => isHi ? 'पानी दर्ज करें' : 'Add Water';
  String get addExpense => isHi ? 'खर्च जोड़ें' : 'Add Expense';
  String get addTask => isHi ? 'कार्य जोड़ें' : 'Add Task';

  String get todaysTasks => isHi ? 'आज के कार्य' : "Today's Tasks";
  String get alerts => isHi ? 'अलर्ट' : 'Alerts';
  String get dailyPerformance =>
      isHi ? 'दैनिक प्रदर्शन' : 'Daily Performance';

  String get flocksTitle => isHi ? 'बैच प्रबंधन' : 'Flock Management';
  String get addFlock => isHi ? 'नया बैच जोड़ें' : 'Add New Flock';
  String get active => isHi ? 'सक्रिय' : 'Active';
  String get completed => isHi ? 'पूर्ण' : 'Completed';
  String get archived => isHi ? 'संग्रहीत' : 'Archived';

  String get careTitle => isHi ? 'दैनिक देखभाल' : 'Care & Daily Ops';
  String get dailyLogs => isHi ? 'दैनिक लॉग' : 'Daily Logs';
  String get vaccinations => isHi ? 'टीकाकरण' : 'Vaccinations';
  String get medicine => isHi ? 'दवा और उपचार' : 'Medicine';
  String get tasks => isHi ? 'कार्य' : 'Tasks';

  String get inventoryTitle => isHi ? 'इन्वेंटरी और स्टॉक' : 'Inventory';
  String get addStock => isHi ? 'स्टॉक जोड़ें' : 'Add Stock';
  String get lowStock => isHi ? 'कम स्टॉक' : 'Low Stock';
  String get outOfStock => isHi ? 'स्टॉक समाप्त' : 'Out of Stock';

  String get reportsTitle =>
      isHi ? 'रिपोर्ट और विश्लेषण' : 'Reports & Analytics';
  String get performance => isHi ? 'प्रदर्शन' : 'Performance';
  String get finance => isHi ? 'वित्त' : 'Finance';
  String get exportPdf => isHi ? 'PDF निर्यात' : 'Export PDF';
  String get exportCsv => isHi ? 'CSV निर्यात' : 'Export CSV';

  String get settings => isHi ? 'फ़ार्म सेटिंग्स' : 'Farm Settings';
  String get notifications => isHi ? 'सूचनाएं' : 'Notifications';
  String get backupRestore =>
      isHi ? 'बैकअप और रीस्टोर' : 'Backup & Restore';
  String get save => isHi ? 'सहेजें' : 'Save';
  String get cancel => isHi ? 'रद्द करें' : 'Cancel';
  String get searchHint =>
      isHi ? 'बैच, दवा, स्टॉक, कार्य खोजें...' : 'Search flocks, stock, tasks...';
}
