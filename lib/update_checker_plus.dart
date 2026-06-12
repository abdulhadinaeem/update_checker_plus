/// update_checker_plus — The most powerful, developer-friendly app update
/// checker for Flutter.
///
/// ## Quick Start
/// ```dart
/// await UpdateChecker.check(context: context);
/// ```
///
/// ## Features
/// - One-line API for simple use cases
/// - Smart Play Store + App Store detection
/// - Firebase Remote Config, Supabase, Appwrite, or custom HTTP backends
/// - Force update, soft update, maintenance mode
/// - Beautiful Material 3 + Cupertino adaptive dialogs
/// - In-app update on Android (Play In-App Update API)
/// - Skip / "Don't ask again" with smart persistence
/// - Offline support with caching
/// - Analytics hooks, callbacks, debug logging
library update_checker_plus;

// Core
export 'src/update_checker.dart';

// Models
export 'src/models/update_info.dart';
export 'src/models/update_config.dart';
export 'src/models/update_result.dart';
export 'src/models/remote_config_schema.dart';
export 'src/models/update_type.dart';
export 'src/models/update_status.dart';

// Config sources (remote)
export 'src/config/remote_config_source.dart';
export 'src/config/http_remote_config_source.dart';
export 'src/config/firebase_remote_config_source.dart';
export 'src/config/supabase_remote_config_source.dart';
export 'src/config/appwrite_remote_config_source.dart';

// Store services
export 'src/services/store_version_service.dart';

// UI
export 'src/ui/update_dialog.dart';
export 'src/ui/update_bottom_sheet.dart';
export 'src/ui/update_ui_builder.dart';
export 'src/ui/update_theme.dart';

// Utils
export 'src/utils/version_utils.dart';
export 'src/utils/logger.dart';
