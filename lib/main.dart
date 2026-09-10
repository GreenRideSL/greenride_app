import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';

// Entry point: keep startup here and application configuration in app.dart.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const GreenRideApp());
}
