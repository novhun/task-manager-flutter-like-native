import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:task_manager/app/app.dart';
import 'package:task_manager/app/theme/liquid_glass.dart';
import 'package:task_manager/data/database/app_database.dart';
import 'package:task_manager/data/preferences/settings_repository.dart';
import 'package:task_manager/state/task_manager_controller.dart';

void main() {
  sqfliteFfiInit();

  Future<TaskManagerController> buildController() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(
      databaseFactoryOverride: databaseFactoryFfiNoIsolate,
      overridePath: inMemoryDatabasePath,
    );
    final controller = TaskManagerController(
      database: db,
      settingsRepository: SettingsRepository(preferences: prefs),
    );
    await controller.initialize();
    return controller;
  }

  testWidgets(
    'renders native Cupertino + Apple Liquid Glass UI on iOS and supports full task flow',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

      final controller = await buildController();
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        debugDefaultTargetPlatformOverride = null;
        controller.dispose();
      });

      await tester.pumpWidget(TaskManagerApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.byType(CupertinoApp), findsOneWidget);
      expect(find.byType(LiquidGlassTabDock), findsOneWidget);
      expect(find.byType(LiquidGlassBackdrop), findsWidgets);
      expect(find.byType(LiquidGlassSurface), findsWidgets);
      expect(find.byType(LiquidGlassIconButton), findsWidgets);
      expect(find.text('Today'), findsWidgets);

      // Open Quick Add via iOS nav bar '+'
      await tester.tap(find.byIcon(CupertinoIcons.plus).first);
      await tester.pumpAndSettle();

      expect(find.text('New Task'), findsOneWidget);
      final iosTitleField = find.byWidgetPredicate(
        (w) => w is CupertinoTextField && w.placeholder == 'What needs to be done?',
      );
      await tester.enterText(iosTitleField, 'Review iOS native UI build');
      await tester.pump();
      await tester.tap(find.text('Add Task'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Review iOS native UI build'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Review iOS native UI build'), findsOneWidget);

      // Navigate across Liquid Glass tabs: Lists, Upcoming, Insights
      await tester.tap(find.text('Lists').last);
      await tester.pumpAndSettle();
      expect(find.text('MY LISTS'), findsOneWidget);
      expect(find.byType(LiquidGlassIconBadge), findsWidgets);

      await tester.tap(find.text('Upcoming').last);
      await tester.pumpAndSettle();
      expect(find.text('Agenda'), findsOneWidget);

      await tester.tap(find.text('Insights').last);
      await tester.pumpAndSettle();
      expect(find.text('LAST 7 DAYS ACTIVITY'), findsOneWidget);

      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'renders native Material 3 UI on Android and supports Liquid Glass toggle',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      final controller = await buildController();
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        debugDefaultTargetPlatformOverride = null;
        controller.dispose();
      });

      await tester.pumpWidget(TaskManagerApp(controller: controller));
      await tester.pumpAndSettle();

      expect(find.byType(MaterialApp), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.byType(LiquidGlassTabDock), findsNothing);

      // Create task via Material 3 FAB
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      final androidTitleField = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.hintText == 'What needs to be done?',
      );
      await tester.enterText(androidTitleField, 'Verify Android Material 3 card');
      await tester.pump();
      await tester.tap(find.text('Add Task'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Verify Android Material 3 card'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Verify Android Material 3 card'), findsOneWidget);

      // Open Settings and toggle Apple Liquid Glass UI -> Always On
      await tester.tap(find.byTooltip('Settings').first);
      await tester.pumpAndSettle();
      expect(find.text('Apple Liquid Glass UI'), findsOneWidget);

      await tester.tap(find.text('Always On'));
      await tester.pumpAndSettle();
      expect(find.byType(LiquidGlassBackdrop), findsWidgets);

      debugDefaultTargetPlatformOverride = null;
    },
  );
}
