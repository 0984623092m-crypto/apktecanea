import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config.dart';
import 'core/notifications.dart';
import 'data/local_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  pdfrxFlutterInitialize();
  await initApprovalWatch();
  await Hive.initFlutter();
  await HiveStore.open();
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
  runApp(const ProviderScope(child: CollegeApp()));
}
