import 'package:flutter/widgets.dart';

import 'app/app.dart';
import 'data/database/desktop_sqlite_init.dart';
import 'state/task_manager_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ensureDesktopSqliteInitialized();
  final controller = TaskManagerController();
  await controller.initialize();
  runApp(TaskManagerApp(controller: controller));
}
