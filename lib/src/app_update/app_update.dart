/// NeoLabs apps updating themselves from their GitHub releases: finding a
/// newer release, checking it against the release's signed manifest,
/// installing it per platform, and the banner and settings panel for it.
library;

export 'installer.dart'
    show
        NeoAppUpdateException,
        NeoAppUpdateFailure,
        NeoAppUpdateHandoff,
        NeoAppUpdatePhase,
        NeoAppUpdateProgress;
export 'release.dart';
export 'source.dart';
export 'updater.dart';
export 'version.dart';
export 'widgets.dart';
