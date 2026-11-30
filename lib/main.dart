import 'package:flutter/widgets.dart';

import 'app/app.dart';
import 'state/task_manager_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = TaskManagerController();
  await controller.initialize();
  runApp(TaskManagerApp(controller: controller));
}
