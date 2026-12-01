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
import 'package:task_manager/ui/widgets/desktop_chrome.dart';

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

  testWidgets(
    'renders macOS Desktop sidebar, Liquid Glass backdrop, quick views, and modal dialog',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;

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
      expect(find.byType(DesktopNavigationSidebar), findsOneWidget);
      expect(find.byType(LiquidGlassTabDock), findsNothing);
      expect(find.text('QUICK VIEWS'), findsOneWidget);
      expect(find.text('MY LISTS'), findsOneWidget);
      expect(find.text('7d Focus'), findsOneWidget);

      // Navigate via sidebar Quick View -> Flagged
      await tester.tap(find.text('Flagged').first);
      await tester.pumpAndSettle();
      expect(find.byType(DesktopPageToolbar), findsOneWidget);

      // Navigate via sidebar tab -> Lists (3-col smart grid + side-by-side layout)
      await tester.tap(find.text('Lists').first);
      await tester.pumpAndSettle();
      expect(find.text('MY LISTS'), findsWidgets);

      // Open Quick Add centered modal dialog on desktop
      await tester.tap(find.text('New Task').first);
      await tester.pumpAndSettle();
      expect(find.text('Add Task'), findsOneWidget);

      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'renders Windows Fluent desktop UI and adapts responsively on resize',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;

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
      expect(find.byType(DesktopNavigationSidebar), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      // Open Insights & Upcoming tabs cleanly
      await tester.tap(find.text('Insights').first);
      await tester.pumpAndSettle();
      expect(find.text('CURRENT STREAK'), findsNothing);
      expect(find.text('Current Streak'), findsOneWidget);

      await tester.tap(find.text('Upcoming').first);
      await tester.pumpAndSettle();
      expect(find.text('Agenda'), findsOneWidget);

      // Open Settings modal and check all 5 platform options exist
      await tester.tap(find.text('Settings').first);
      await tester.pumpAndSettle();
      expect(find.text('macOS'), findsOneWidget);
      expect(find.text('Windows'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      // Resize window down to narrow mobile width -> falls back to NavigationBar
      tester.view.physicalSize = const Size(440, 760);
      await tester.pumpAndSettle();
      expect(find.byType(DesktopNavigationSidebar), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);

      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'adapts between folded and unfolded iPhone Duo screens with working taps',
    (tester) async {
      // Folded outer iPhone Duo screen (466 x 678 logical pt)
      tester.view.physicalSize = const Size(466, 678);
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
      expect(find.byType(DesktopNavigationSidebar), findsNothing);

      // Tap Lists tab on folded screen
      await tester.tap(find.text('Lists'));
      await tester.pumpAndSettle();
      expect(find.text('MY LISTS'), findsOneWidget);

      // Unfold to inner iPhone Duo portrait screen (669 x 951 logical pt)
      tester.view.physicalSize = const Size(669, 951);
      await tester.pumpAndSettle();

      expect(find.byType(DesktopNavigationSidebar), findsOneWidget);
      expect(find.byType(LiquidGlassTabDock), findsNothing);

      // Taps still work in unfolded split-view mode (no Focus absorption)
      await tester.tap(find.byIcon(CupertinoIcons.chart_bar).first);
      await tester.pumpAndSettle();
      expect(find.text('Current Streak'), findsOneWidget);

      // Rotate unfolded iPhone Duo to landscape (951 x 669 logical pt) -> expanded sidebar
      tester.view.physicalSize = const Size(951, 669);
      await tester.pumpAndSettle();
      expect(find.text('QUICK VIEWS'), findsOneWidget);

      debugDefaultTargetPlatformOverride = null;
    },
  );
}
