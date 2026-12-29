/// Where the backend runs. Set it with `--dart-define=SERVER_URL=https://...`; release builds require https.
/// 10.0.2.2 is how the Android emulator reaches this computer.
const serverUrl = String.fromEnvironment('SERVER_URL', defaultValue: 'http://10.0.2.2:8000');
