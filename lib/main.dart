import 'dart:async';

import 'package:flutter/widgets.dart';

import 'app.dart';
import 'services/ads_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(AdsService.instance.initialize());
  runApp(const LumoraApp());
}
