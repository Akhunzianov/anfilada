/// Which server the app talks to, chosen when the app is built:
///
///   flutter build web --dart-define=ANFILADA_SERVER=auto
///   flutter build web --dart-define=ANFILADA_SERVER=http://192.168.1.20:8000
///
/// `auto` means "the machine this web app was loaded from, port 8000", which is how the
/// demo works on a local network: the laptop serves both the app and the API. With no
/// server set, the app runs on the built-in demo client and needs no sign-in.
const String _serverSetting = String.fromEnvironment('ANFILADA_SERVER');

String? serverBaseUrl() {
  if (_serverSetting.isEmpty) return null;
  if (_serverSetting == 'same-origin') return '${Uri.base.origin}/api';
  if (_serverSetting == 'auto') return 'http://${Uri.base.host}:8000';
  return _serverSetting;
}
