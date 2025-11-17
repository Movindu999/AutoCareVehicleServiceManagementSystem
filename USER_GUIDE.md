# MediDrop - User Guide & API Reference

## 🎯 Quick Start

### 1. Running the App

```bash
# For Android (requires connected device or emulator)
flutter run -d 1474340561001319

# For iOS
flutter run -d ios

# For Web
flutter run -d chrome

# Or for all platforms
flutter run
```

### 2. First Time Setup
- App automatically initializes Firebase on startup
- Connection status shown in top-right corner (green/red indicator)
- No additional setup required

---

## 📱 App Navigation

### Home Screen
- **Top Bar**: App title + Connection status indicator
- **Statistics Cards**: Quick overview of medication status
- **Medication List**: All active medications with status color coding
- **FAB Button**: "Add Medication" button (bottom right)
- **Pull to Refresh**: Swipe down to refresh data

### Add Medication Screen
- Form with input validation
- Status selection (Pending, Delivered, Missed)
- Submit button saves to Firebase
- Automatically returns to home on success

### Medication Details Screen
- Full medication information display
- Environmental data (temperature, humidity)
- Status buttons to update delivery status
- Delete button with confirmation
- Real-time updates

---

## 🔧 Code Examples

### Initialize Firebase (Already Done in main.dart)
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}
```

### Add a New Medication
```dart
final databaseService = DatabaseService();

final medication = Medication(
  id: DateTime.now().millisecondsSinceEpoch.toString(),
  name: 'Aspirin',
  dosage: '500mg',
  frequency: '3 times daily',
  timestamp: DateTime.now(),
  isDelivered: false,
  temperature: 25.0,
  humidity: 50,
  status: 'pending',
);

await databaseService.saveMedication(medication);
```

### Get Real-time Medications
```dart
final databaseService = DatabaseService();

databaseService.getMedicationsStream().listen((medications) {
  print('Got ${medications.length} medications');
  for (var med in medications) {
    print('${med.name} - ${med.status}');
  }
});
```

### Update Medication Status
```dart
await databaseService.updateMedicationStatus(medicationId, 'delivered');
```

### Monitor Connection Status
```dart
databaseService.getConnectionStream().listen((isConnected) {
  if (isConnected) {
    print('✅ Connected to Firebase');
  } else {
    print('❌ Disconnected from Firebase');
  }
});
```

### Delete a Medication
```dart
await databaseService.deleteMedication(medicationId);
```

### Get Delivery Statistics
```dart
final stats = await databaseService.getDeliveryStats();
print('Total: ${stats.totalMedications}');
print('Delivered: ${stats.deliveredCount}');
print('Pending: ${stats.pendingCount}');
print('Missed: ${stats.missedCount}');
print('Delivery Rate: ${stats.deliveryRate.toStringAsFixed(1)}%');
```

---

## 📊 Data Model Reference

### Medication Model
```dart
class Medication {
  final String id;              // Unique identifier
  final String name;            // Medication name (e.g., "Aspirin")
  final String dosage;          // Dosage info (e.g., "500mg")
  final String frequency;       // How often (e.g., "3 times daily")
  final DateTime timestamp;     // When added/created
  final bool isDelivered;       // Delivery flag
  final double temperature;     // Storage temperature (°C)
  final int humidity;           // Storage humidity (%)
  final String status;          // Status: "pending", "delivered", or "missed"
}
```

### DeliveryStats Model
```dart
class DeliveryStats {
  final int totalMedications;
  final int deliveredCount;
  final int missedCount;
  final int pendingCount;
  final double averageTemperature;
  final int averageHumidity;
  double get deliveryRate => (deliveredCount / totalMedications) * 100;
}
```

---

## 🎨 Widget Reference

### StatusIndicator
```dart
StatusIndicator(
  isConnected: true,  // Green circle + "Connected"
)

StatusIndicator(
  isConnected: false, // Red circle + "Disconnected"
)
```

### StatCard
```dart
StatCard(
  label: 'Delivered',
  value: '15',
  icon: Icons.check_circle,
  color: Colors.green,
)
```

---

## 🛠️ Service API Reference

### DatabaseService Class

#### Methods

##### `saveMedication(Medication medication)`
- **Purpose**: Save a new medication to Firebase
- **Parameters**: `medication` - Medication object
- **Returns**: `Future<void>`
- **Throws**: Error if save fails

##### `getMedicationsStream()`
- **Purpose**: Get real-time stream of all medications
- **Returns**: `Stream<List<Medication>>`
- **Usage**: Use with StreamBuilder for UI updates

##### `getMedication(String id)`
- **Purpose**: Get a single medication by ID
- **Parameters**: `id` - Medication ID
- **Returns**: `Future<Medication?>`

##### `updateMedicationStatus(String id, String status)`
- **Purpose**: Update medication status
- **Parameters**: 
  - `id` - Medication ID
  - `status` - New status (pending|delivered|missed)
- **Returns**: `Future<void>`

##### `updateEnvironmentalData(String id, double temperature, int humidity)`
- **Purpose**: Update temperature and humidity
- **Parameters**:
  - `id` - Medication ID
  - `temperature` - Temperature in °C
  - `humidity` - Humidity in %
- **Returns**: `Future<void>`

##### `deleteMedication(String id)`
- **Purpose**: Delete a medication
- **Parameters**: `id` - Medication ID
- **Returns**: `Future<void>`

##### `getConnectionStream()`
- **Purpose**: Monitor Firebase connection status
- **Returns**: `Stream<bool>` (true = connected, false = disconnected)

##### `getDeliveryStats()`
- **Purpose**: Get aggregated delivery statistics
- **Returns**: `Future<DeliveryStats>`

---

## 🐛 Debugging

### Enable Verbose Logging
```bash
flutter run -v
```

### Check Device Connection
```bash
flutter devices
```

### View Firebase Logs (Web)
```javascript
// In browser console after app starts
firebase.database.enableLogging(true);
```

### Analyze Code Issues
```bash
flutter analyze
```

### Run Flutter Doctor
```bash
flutter doctor -v
```

---

## 🔐 Firebase Configuration

The app uses credentials from `google-services.json`:

```json
{
  "project_id": "medidropnw",
  "database_url": "https://medidropnw.firebaseio.com"
}
```

No additional configuration needed - Firebase initializes automatically.

---

## 📱 Screen Flow

```
App Start
   ↓
Firebase Initialize
   ↓
Home Screen (Medication List)
   ├─→ Pull to Refresh
   ├─→ Tap Medication → Details Screen
   │   ├─→ View Details
   │   ├─→ Update Status
   │   └─→ Delete (with confirmation)
   └─→ FAB (Add) → Add Screen
       ├─→ Fill Form
       ├─→ Save
       └─→ Back to Home
```

---

## 🎯 Status Color Mapping

| Status | Color | Icon |
|--------|-------|------|
| Pending | 🟠 Orange | Schedule |
| Delivered | 🟢 Green | Check Circle |
| Missed | 🔴 Red | Cancel |

---

## 💾 Data Persistence

- All data saved to Firebase Realtime Database
- Real-time synchronization across all devices
- Data persists even after app close
- Offline changes supported (syncs when reconnected)

---

## 🔄 Real-time Updates

The app uses Firebase's real-time database features:
- Changes made in one device instantly appear on others
- Connection status monitored continuously
- Automatic reconnection on connection loss
- Real-time listeners keep data fresh

---

## 📋 Common Tasks

### How to Add a Medication
1. Tap the "+" button at bottom right
2. Enter medication name (e.g., "Aspirin")
3. Enter dosage (e.g., "500mg")
4. Enter frequency (e.g., "3 times daily")
5. Select status
6. Tap "Save Medication"

### How to Update Status
1. Tap a medication from the home list
2. Scroll to status section
3. Tap new status button (Pending, Delivered, or Missed)
4. Status updates immediately

### How to Delete a Medication
1. Tap a medication from the home list
2. Tap delete icon (trash) in top right
3. Confirm deletion
4. Medication removed from database

### How to Check Connection
- Look at top-right corner of home screen
- Green = Connected ✅
- Red = Disconnected ⚠️

---

## ⚡ Performance Tips

1. **Avoid large data sets**: Keep active medications under 500
2. **Use filters**: Load only relevant medications when possible
3. **Optimize UI**: Use StreamBuilder for efficient updates
4. **Monitor connection**: Check connection status before operations

---

## 🆘 Troubleshooting

### App Won't Start
```bash
flutter clean
flutter pub get
flutter run
```

### Firebase Connection Issues
1. Check internet connection
2. Verify `google-services.json` is in place
3. Check Firebase project credentials
4. Look for red indicator in top-right corner

### UI Not Updating
- Ensure StreamBuilder is properly connected
- Check that data is actually in Firebase
- Try pull-to-refresh on home screen

### Build Errors
```bash
flutter analyze  # Check for code issues
flutter doctor   # Check system setup
```

---

## 📞 Support Information

For detailed Firebase documentation:
- Flutter Firebase Docs: https://firebase.flutter.dev
- Firebase Console: https://console.firebase.google.com
- Realtime Database Docs: https://firebase.google.com/docs/database

---

**MediDrop v1.0.0** - Complete & Ready for Production 🚀
