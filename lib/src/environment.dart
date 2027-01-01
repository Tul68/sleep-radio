import 'environment_io.dart'
    if (dart.library.js_interop) 'environment_web.dart'
    as backend;

/// Profile language supplied by Gizlet OS, such as `zh-CN` or `en`.
String? gizletLanguage() => backend.gizletLanguage();

/// Whether the app runs on a Gizlet handheld started by Gizlet OS.
bool isGizletDevice() => backend.isGizletDevice();

/// Whether a real `gizlet/input` or browser `gizletInput` source is present.
bool hasGizletInput() => backend.hasGizletInput();
