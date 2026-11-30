# Task Manager (`task_manager`)

An offline-first, device-adaptive & responsive Flutter task manager delivering an authentic native experience across **iOS** (Cupertino + Apple Liquid Glass), **Android** (Material 3), **macOS Desktop** (frosted sidebar + transparent titlebar + Liquid Glass), and **Windows Desktop** (Fluent 11 Mica surface, accent rail, centered blurred dialogs), powered by a relational local **SQLite** database (`sqflite` / `sqflite_common_ffi`) and persistent local preferences (`shared_preferences`).

---

## Key Features

### 1. Cross-Platform Native UI, Desktop Support & Apple Liquid Glass
- **Automatic OS & Screen-Size Adaptation**:
  - **iOS (`AppPlatformStyle.ios` / `device`)**: `CupertinoApp`, translucent `LiquidGlassTabDock` capsule dock or `CupertinoTabBar`, `CupertinoSliverNavigationBar`, `CupertinoActionSheet`, and `BouncingScrollPhysics`.
  - **Android (`AppPlatformStyle.android` / `device`)**: Material 3 `MaterialApp`, `SliverAppBar.large`, `NavigationBar` + `FloatingActionButton.extended`, and modal bottom sheets.
  - **macOS Desktop (`AppPlatformStyle.macos` / `device`)**: Native Cocoa window (`1180×760`, `760×540` min, `fullSizeContentView` transparent titlebar, `NSVisualEffectView` traffic-light clearance), translucent frosted `DesktopNavigationSidebar` (`NavigationSplitView` aesthetic), and Apple Liquid Glass optical surfaces.
  - **Windows Desktop (`AppPlatformStyle.windows` / `device`)**: Native Win32 window (`1200×780`, `760×540` min via `WM_GETMINMAXINFO`), Fluent 11 Mica ambient surface (`DesktopBackdrop`), Windows 3px left accent indicator rail, and Fluent dialog framing.
- **Responsive Multi-Breakpoint Layouts**:
  - **Wide Desktop / Tablet (`>= 720px` or `>= 620px` on desktop)**: Persistent `DesktopNavigationSidebar` with collapsible compact icon rail (`< 920px`), pinned translucent `DesktopSliverToolbar`, centered content (`1080–1120px` max width), 3-column Smart Views grid, 4-column KPI dashboard cards, 2-column Upcoming Agenda & Insights charts, side-by-side Lists + Tags panels, centered blurred modal dialogs, and mouse hover quick actions (Focus & Delete) on task rows.
  - **Compact / Mobile (`< 620px` / `< 720px`)**: Automatically collapses cleanly back to mobile bottom navigation (`LiquidGlassTabDock`, `CupertinoTabBar`, or Material 3 `NavigationBar`) with zero horizontal overflow when resizing desktop windows or running on phones.
- **Live Platform Preview Override**: Switch between **Auto**, **iOS**, **Android**, **macOS**, and **Windows** at runtime in **Settings → Appearance → Native Platform UI**.
- **Apple Liquid Glass UI (`LiquidGlassStyle`)**:
  - Defaults to **`Auto (Apple)`** (enabled on iOS & macOS, off on Android & Windows), with **`Always On`** and **`Off`** modes selectable anytime from **Settings → Apple Liquid Glass UI**.
  - Renders a multi-orb ambient backdrop (`LiquidGlassBackdrop`), `BackdropFilter`-blurred optical cards and sheets (`LiquidGlassSurface` with diagonal gradient sheen and custom-painted specular rims), circular glass action buttons (`LiquidGlassIconButton`), tinted glass badges (`LiquidGlassIconBadge`), and floating dock (`LiquidGlassTabDock`).
- **Dual-Platform Iconography (`AppIcons`)**: Maps 16 list icon keys, 7 smart view icons, and 5 priority level icons (`CupertinoIcons` on Apple, rounded Material `Icons` on Android/Windows).

### Desktop Keyboard Shortcuts
| Action | macOS | Windows / Linux |
| --- | --- | --- |
| New Task | `⌘ + N` | `Ctrl + N` |
| Switch Tabs (`Today`, `Lists`, `Upcoming`, `Insights`) | `⌘ + 1..4` | `Ctrl + 1..4` |
| Toggle Focus Timer | `⌘ + T` | `Ctrl + T` |
| Toggle Sidebar Collapse | `⌘ + B` | `Ctrl + B` |
| Open Settings | `⌘ + ,` | `Ctrl + ,` |

### 2. Views & Task Organization
- **Today Dashboard (`TodayScreen`)**: Time-of-day greeting, daily goal progress bar, active streak pill, quick Focus launch, instant global search across titles/notes/tags, batch `Move to Today` action for overdue items, and grouped **Overdue**, **Today**, and **Completed Today** sections.
- **Lists & Smart Views (`ListsScreen` / `ListDetailScreen`)**:
  - **6 Smart Views** in a 2-column grid: `Today`, `Scheduled`, `Flagged`, `Overdue`, `All Tasks`, and `Completed`, plus `Inbox`.
  - **Custom Lists (`ListEditorSheet`)**: Create, edit, recolor (using curated palette swatches), choose from 16 platform-native icons, or delete lists (moving tasks safely back to Inbox).
  - **Tags**: Attach multiple color-coded `#tags` to tasks, filter tasks by tag, or delete tags.
  - **Search, Priority Filter, Sorting & Batch Selection**: Filter inside any list by search query, priority (`Urgent`, `High`, `Medium`, `Low`), or completion visibility; sort by **Smart Order**, **Due Date**, **Priority**, **Title (A–Z)**, or **Newest Created**; long-press/menu to enter multi-select batch actions (complete, reschedule to Today, move to list, bulk delete) with an interactive undo banner (`AdaptiveUndoBanner`).
- **Upcoming & Schedule (`UpcomingScreen`)**: 14-day horizontal date strip paired with **Agenda** (Overdue, Today, Tomorrow, This Week, Later, Unscheduled) and **Calendar Day** views.
- **Focus Timer (`FocusTimerSheet`)**: Built-in Pomodoro-style countdown timer (`15`, `25`, `45`, `60` min presets, linkable to any open task) that logs sessions to SQLite and increments the linked task's `actual_minutes`.
- **Insights & Analytics (`InsightsScreen`)**: Live KPI cards (**Current Streak**, **Done This Week**, **Focus (7 Days)**, **Completion Rate**), a custom-painted **7-Day Activity** bar chart, per-list progress bars, and open tasks grouped by priority.

### 3. Rich Task Authoring & Recurrence
- **Quick Add (`QuickAddSheet`)**: Streamlined sheet for fast task entry with Today/Tomorrow/Pick Date pills, Flag toggle, Priority chips, and List chips.
- **Full Task Editor (`TaskEditorSheet`)**:
  - Title & notes
  - Due date & optional time-of-day
  - Reminder date/time toggle
  - Subtask checklist (inline expand/toggle in task rows + add/remove/reorder in editor)
  - Priority levels: `None (0)`, `Low (1)`, `Medium (2)`, `High (3)`, `Urgent (4)`
  - Recurring schedules (`RecurrenceRule`): `Never`, `Daily`, `Weekdays`, `Weekly`, `Every 2 Weeks`, `Monthly`, `Yearly` (automatically spawns the next occurrence with reset subtasks when completed, using month-end date clamping for monthly/yearly rules)
  - Effort estimates (minutes), `#tag` assignment/creation, duplicate task, and launch directly into Focus Timer.

### 4. Local Storage, Backup & Reset (`SettingsScreen`)
- Live SQLite row counts and `.db` file size inspection.
- **Export Backup (JSON)** and **Import Backup (JSON)** with schema validation and transactional restore.
- **Clear Completed Tasks**, **Load Starter Sample Data** (`DatabaseSeed`), and **Reset All Local Data**.

---

## Architecture & Project Structure

```text
lib/
├── main.dart                                # Entrypoint; initializes desktop SQLite FFI & TaskManagerController
├── app/
│   ├── app.dart                             # Root TaskManagerApp, DesktopUiScope, LiquidGlassScope, CupertinoApp/MaterialApp
│   ├── platform_adaptive.dart               # OS detection, DesktopUiScope, centered desktop dialogs/pickers, native haptics
│   └── theme/
│       ├── app_colors.dart                  # Light/dark Cupertino, Material 3 & Windows Fluent tokens
│       ├── app_icons.dart                   # Platform-adaptive icons & colors for lists, smart views, priorities
│       ├── cupertino_theme.dart             # iOS & macOS CupertinoThemeData
│       ├── liquid_glass.dart                # LiquidGlassScope, Backdrop, Surface, IconButton, IconBadge, TabDock
│       └── material_theme.dart              # Android Material 3 & Windows Fluent ThemeData + scrollbars
├── data/
│   ├── database/
│   │   ├── app_database.dart                # SQLite schema v1, CRUD, transactions, JSON backup/restore, DB stats
│   │   ├── database_seed.dart               # First-launch starter lists, tags, tasks, subtasks, and focus history
│   │   └── desktop_sqlite_init.dart         # sqflite_common_ffi setup & Application Support DB path resolution
│   └── preferences/
│       └── settings_repository.dart         # SharedPreferences persistence for theme, platform style, Liquid Glass, defaults
├── models/
│   ├── app_settings.dart                    # AppSettings, AppPlatformStyle (incl. macOS/Windows), LiquidGlassStyle, SmartViewType, TaskSortOption
│   ├── focus_session.dart                   # FocusSession model
│   ├── recurrence_rule.dart                 # RecurrenceRule enum & nextOccurrence date calculation
│   ├── subtask_item.dart                    # SubtaskItem model
│   ├── task_item.dart                       # TaskItem model
│   ├── task_list.dart                       # TaskList model
│   ├── task_priority.dart                   # TaskPriority enum, colors, symbols, adaptive icons
│   └── task_tag.dart                        # TaskTag model
├── state/
│   └── task_manager_controller.dart         # ChangeNotifier state, filtering/sorting, undo stack, recurrence, analytics
└── ui/
    ├── screens/
    │   ├── home_shell.dart                  # Responsive desktop sidebar + split-pane / mobile tabs + keyboard shortcuts
    │   ├── today_screen.dart                # Today overview, responsive 2-col hero + stats, search, overdue rescue
    │   ├── lists_screen.dart                # 2/3-col Smart Views grid, side-by-side Lists + Tags hub on wide screens
    │   ├── list_detail_screen.dart          # Embedded/pushed filtered list/smart-view/tag view + batch actions
    │   ├── upcoming_screen.dart             # Adaptive 14-day schedule strip, 2-col Agenda & Calendar Day modes
    │   ├── insights_screen.dart             # Responsive 4-col KPI row, 2-col 7-day bar chart & breakdowns
    │   ├── settings_screen.dart             # 5-platform selector, Liquid Glass toggle, preferences, SQLite backup tools
    │   ├── task_editor_sheet.dart           # Full task create/edit modal/dialog
    │   ├── list_editor_sheet.dart           # Custom list create/edit modal/dialog with icon picker
    │   └── focus_timer_sheet.dart           # Pomodoro timer modal/dialog
    └── widgets/
        ├── adaptive_action_pill.dart        # Platform-aware Undo banner
        ├── adaptive_controls.dart           # Search input, segmented control, section headers, formatters
        ├── desktop_chrome.dart              # DesktopBackdrop, DesktopNavigationSidebar, DesktopSliverToolbar, ResponsiveLayout
        ├── empty_state_view.dart            # Reusable adaptive empty state
        ├── quick_add_sheet.dart             # Bottom sheet / centered desktop quick task creator
        ├── task_list_section.dart           # Grouped list container (iOS/macOS inset / M3 & Fluent cards)
        └── task_row.dart                    # Interactive task card/row, swipe & desktop hover actions, expandable subtasks

macos/Runner/MainFlutterWindow.swift         # Transparent fullSizeContentView macOS window (1180x760, 760x540 min)
windows/runner/                              # Windows desktop runner (1200x780, 760x540 min via WM_GETMINMAXINFO)

test/
├── database_and_controller_test.dart        # SQLite CRUD, recurrence, focus logging, JSON backup, settings unit tests
└── widget_test.dart                         # iOS, Android, macOS Desktop, Windows Fluent & responsive resize widget tests
```

---

## Local Persistence Schema

### SQLite Database (`task_manager_v1.db`, schema v1)
Foreign keys are enforced (`PRAGMA foreign_keys = ON;`).

| Table | Purpose | Key Columns & Relationships |
| --- | --- | --- |
| `task_lists` | Custom project lists | `id` (PK), `name`, `icon_key`, `color_value`, `sort_order`, `is_archived`, `created_at`, `updated_at` |
| `tasks` | Core tasks & metadata | `id` (PK), `list_id` (FK -> `task_lists.id` `ON DELETE SET NULL`), `title`, `notes`, `is_completed`, `is_flagged`, `priority`, `due_at`, `has_due_time`, `reminder_at`, `recurrence_rule`, `estimated_minutes`, `actual_minutes`, `sort_order`, `completed_at`, `created_at`, `updated_at` |
| `subtasks` | Task checklist steps | `id` (PK), `task_id` (FK -> `tasks.id` `ON DELETE CASCADE`), `title`, `is_completed`, `sort_order`, `created_at` |
| `tags` | Reusable labels | `id` (PK), `name` (`UNIQUE`), `color_value`, `created_at` |
| `task_tags` | Many-to-many join | `task_id` + `tag_id` (composite PK, `ON DELETE CASCADE`) |
| `focus_sessions` | Completed timer logs | `id` (PK), `task_id` (FK -> `tasks.id` `ON DELETE SET NULL`), `duration_minutes`, `completed_at` |

Indexes are created on `tasks(list_id)`, `tasks(due_at)`, `tasks(is_completed)`, `subtasks(task_id)`, and `focus_sessions(completed_at)`.

### User Preferences (`SharedPreferences`)
Stored by `SettingsRepository`:
- `settings.theme_mode` (`System` / `Light` / `Dark`)
- `settings.platform_style` (`device` / `ios` / `android` / `macos` / `windows`)
- `settings.liquid_glass_style` (`auto` / `on` / `off`)
- `settings.default_list_id`, `settings.default_priority`, `settings.daily_goal`, `settings.pomodoro_minutes`
- `settings.show_completed`, `settings.confirm_delete`, `settings.haptics_enabled`, `settings.sort_option`
- `app.has_seeded_v1` (ensures starter seed data runs only on first launch)

---

## Tech Stack & Dependencies

- **SDK Constraints**: Dart `^3.13.5` (tested with Flutter `>=3.44.0`)
- **Dependencies** ([`pubspec.yaml`](pubspec.yaml)):
  - `cupertino_icons: ^1.0.8`
  - `provider: ^6.1.5+1`
  - `sqflite: ^2.4.2`
  - `sqflite_common_ffi: ^2.4.7` (desktop SQLite FFI support on Windows/Linux & unit testing)
  - `shared_preferences: ^2.5.3`
  - `path: ^1.9.1`
  - `path_provider: ^2.1.5`
  - `intl: ^0.20.2`
  - `uuid: ^4.5.2`
- **Dev Dependencies**:
  - `flutter_test`
  - `flutter_lints: ^6.0.0`

---

## Getting Started

### Prerequisites
- Flutter SDK (`>=3.44.0`) with Xcode (for iOS / macOS Desktop), Visual Studio C++ Desktop workload (for Windows Desktop), and/or Android SDK (for Android).

### Setup & Run
```bash
# Install packages
flutter pub get

# Run on a mobile device/simulator
flutter run

# Run on Desktop (macOS or Windows)
flutter run -d macos
flutter run -d windows
```

To preview **iOS Cupertino**, **Android Material 3**, **macOS Desktop**, **Windows Fluent**, or **Apple Liquid Glass UI** on any device, open **Settings → Appearance → Native Platform UI** inside the app.

---

## Static Analysis & Testing

```bash
# Run static analyzer
flutter analyze

# Run unit and widget tests
flutter test -r expanded
```

Test suites cover:
- [`test/database_and_controller_test.dart`](test/database_and_controller_test.dart): First-launch seeding, transactional task/subtask CRUD with undo, recurring task next-occurrence spawning (including month-end clamping), focus session recording, JSON backup export/import, and persisted Liquid Glass & platform preferences.
- [`test/widget_test.dart`](test/widget_test.dart): iOS Cupertino + Liquid Glass dock, Android Material 3 + live Liquid Glass toggle, macOS Desktop frosted sidebar + modal dialog, Windows Fluent desktop UI, and responsive resize fallback to bottom navigation.
