import 'dart:js_interop';

@JS('clic30IsStandalone')
external JSBoolean? _clic30IsStandalone();

@JS('clic30OpenInstall')
external void _clic30OpenInstall();

bool isPwaInstallAvailable() {
  try {
    final standalone = _clic30IsStandalone()?.toDart ?? false;
    return !standalone;
  } catch (_) {
    return true;
  }
}

void triggerPwaInstall() {
  try {
    _clic30OpenInstall();
  } catch (_) {}
}
