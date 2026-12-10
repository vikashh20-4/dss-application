import 'app_config.dart';
import 'cocon_config.dart';
import 'nasik_config.dart';

/// ====================================================================
///  THE ONE LINE TO CHANGE.
///  Pick which app this build is:
///    - coconConfig  -> Cocon DSS
///    - nasikConfig  -> Nasik DSS
/// ====================================================================
const AppConfig activeConfig = nasikConfig;

/// Every config, so switching above is just swapping the name and nothing
/// is reported as "unused".
const List<AppConfig> allConfigs = [coconConfig, nasikConfig];
