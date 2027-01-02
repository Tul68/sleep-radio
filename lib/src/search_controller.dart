import 'package:flutter/widgets.dart';
import 'package:gizlet_device_input/gizlet_device_input.dart';

import 'radio_controller.dart';
import 'radio_directory.dart';
import 'stations.dart';
import 'strings.dart';

enum SearchRegion { keyboard, results }

/// State for the offline directory browser. D-pad focus stays with
/// GizletInputScope; this controller only owns the app-level button commands.
class StationSearchController extends ChangeNotifier {
  StationSearchController({
    required this.directory,
    required this.library,
    required this.l10n,
  });

  final RadioDirectory directory;
  final RadioLibrary library;
  L10n l10n;

  void updateL10n(L10n value) {
    l10n = value;
    notifyListeners();
  }

  String query = '';
  String? tag;
  StationGroup addGroup = StationGroup.relax;
  bool groupFilter = false;
  SearchRegion region = SearchRegion.keyboard;

  final FocusNode keyboardNode = FocusNode(debugLabel: 'search-keyboard');
  final FocusNode resultsNode = FocusNode(debugLabel: 'search-results');

  List<DirectoryEntry> get results => directory.search(
        query,
        tag: tag,
        group: groupFilter ? addGroup : null,
      );

  bool isAdded(String id) => library.stationById(id) != null;

  String get tagLabel => tag ?? (l10n.zh ? '全部标签' : 'All tags');

  String get addGroupLabel =>
      addGroup == StationGroup.relax ? l10n.tabRelax : l10n.tabRegular;

  void dispose() {
    keyboardNode.dispose();
    resultsNode.dispose();
    super.dispose();
  }

  void type(String char) {
    final next = query + char;
    query = next.length > 64 ? next.substring(0, 64) : next;
    notifyListeners();
  }

  void backspace() {
    if (query.isEmpty) return;
    query = query.substring(0, query.length - 1);
    notifyListeners();
  }

  void clear() {
    query = '';
    tag = null;
    notifyListeners();
  }

  void cycleTag(int direction) {
    final options = <String?>[null, ...RadioDirectory.featuredTags];
    final index = options.indexOf(tag);
    tag = options[(index + direction + options.length) % options.length];
    notifyListeners();
  }

  void setTag(String? value) {
    tag = value;
    notifyListeners();
  }

  void toggleAddGroup() {
    addGroup = addGroup == StationGroup.relax
        ? StationGroup.regular
        : StationGroup.relax;
    notifyListeners();
  }

  void toggleGroupFilter() {
    groupFilter = !groupFilter;
    notifyListeners();
  }

  /// Called when the search overlay opens.
  void open() {
    region = SearchRegion.keyboard;
    notifyListeners();
    _focusRegion();
  }

  void toggleRegion() {
    region = region == SearchRegion.keyboard
        ? SearchRegion.results
        : SearchRegion.keyboard;
    notifyListeners();
    _focusRegion();
  }

  void _focusRegion() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final node =
          region == SearchRegion.keyboard ? keyboardNode : resultsNode;
      if (node.canRequestFocus) node.requestFocus();
    });
  }

  /// Returns true when the button was consumed; B falls through to the shell.
  bool onButton(GizletButton button) {
    switch (button) {
      case GizletButton.select:
        toggleRegion();
        return true;
      case GizletButton.l1:
        cycleTag(-1);
        return true;
      case GizletButton.r1:
        cycleTag(1);
        return true;
      case GizletButton.x:
        clear();
        return true;
      case GizletButton.y:
        toggleAddGroup();
        return true;
      case GizletButton.start:
        toggleGroupFilter();
        return true;
      default:
        return false;
    }
  }
}
