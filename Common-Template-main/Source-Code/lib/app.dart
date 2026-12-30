import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'core/models/recycling_catalog.dart';
import 'core/models/recycling_symbol.dart';
import 'core/utils/recycling_search.dart';

class RecyclingSymbolDecoderApp extends StatefulWidget {
  const RecyclingSymbolDecoderApp({super.key});

  @override
  State<RecyclingSymbolDecoderApp> createState() =>
      _RecyclingSymbolDecoderAppState();
}

class _RecyclingSymbolDecoderAppState extends State<RecyclingSymbolDecoderApp> {
  static const _bookmarksKey = 'recycling_bookmarks';
  static const _notesKey = 'recycling_notes';
  static const _recentKey = 'recycling_recent';
  static const _darkModeKey = 'recycling_dark_mode';

  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  Set<String> _bookmarks = {};
  Map<String, String> _notes = {};
  List<String> _recentIds = [];
  bool _darkMode = false;
  bool _loaded = false;
  Object? _loadError;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final rawNotes = preferences.getString(_notesKey);
      final decodedNotes = rawNotes == null
          ? <String, String>{}
          : Map<String, String>.from(
              jsonDecode(rawNotes) as Map<String, dynamic>,
            );
      if (!mounted) return;
      setState(() {
        _bookmarks = preferences.getStringList(_bookmarksKey)?.toSet() ?? {};
        _notes = decodedNotes;
        _recentIds = preferences.getStringList(_recentKey) ?? [];
        _darkMode = preferences.getBool(_darkModeKey) ?? false;
        _loaded = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _loaded = true;
      });
    }
  }

  Future<SharedPreferences> _preferences() => SharedPreferences.getInstance();

  Future<void> _toggleBookmark(RecyclingSymbol symbol) async {
    final next = Set<String>.from(_bookmarks);
    if (!next.add(symbol.id)) next.remove(symbol.id);
    try {
      final saved = await (await _preferences()).setStringList(
        _bookmarksKey,
        next.toList(),
      );
      if (!saved) throw StateError('The bookmark could not be saved.');
      if (mounted) setState(() => _bookmarks = next);
    } catch (error) {
      _showMessage('Could not save this bookmark: $error');
    }
  }

  Future<void> _saveNote(RecyclingSymbol symbol, String note) async {
    final next = Map<String, String>.from(_notes);
    if (note.trim().isEmpty) {
      next.remove(symbol.id);
    } else {
      next[symbol.id] = note.trim();
    }
    try {
      final saved = await (await _preferences()).setString(
        _notesKey,
        jsonEncode(next),
      );
      if (!saved) throw StateError('The note could not be saved.');
      if (mounted) setState(() => _notes = next);
    } catch (error) {
      _showMessage('Could not save this note: $error');
    }
  }

  Future<void> _setDarkMode(bool value) async {
    try {
      final saved = await (await _preferences()).setBool(_darkModeKey, value);
      if (!saved) throw StateError('The appearance preference was not saved.');
      if (mounted) setState(() => _darkMode = value);
    } catch (error) {
      _showMessage('Could not save the appearance preference: $error');
    }
  }

  Future<void> _openSymbol(BuildContext context, RecyclingSymbol symbol) async {
    final navigator = Navigator.of(context);
    final next = [
      symbol.id,
      ..._recentIds.where((id) => id != symbol.id),
    ].take(5).toList();
    try {
      final saved = await (await _preferences()).setStringList(
        _recentKey,
        next,
      );
      if (!saved) throw StateError('Recently viewed items could not be saved.');
    } catch (error) {
      _showMessage('Could not save this recent lookup: $error');
      return;
    }
    if (!mounted) return;
    setState(() => _recentIds = next);
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => _SymbolDetailScreen(
            symbol: symbol,
            isBookmarked: _bookmarks.contains(symbol.id),
            note: _notes[symbol.id] ?? '',
            onBookmark: () => _toggleBookmark(symbol),
            onSaveNote: (note) => _saveNote(symbol, note),
          ),
        ),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    _messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF176B4B),
      brightness: _darkMode ? Brightness.dark : Brightness.light,
    );
    return MaterialApp(
      title: 'Recycling Symbol Decoder',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        colorScheme: colorScheme,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7FAF7),
        cardTheme: const CardThemeData(
          elevation: 0,
          color: Colors.white,
          margin: EdgeInsets.zero,
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: colorScheme,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF101A16),
        cardTheme: const CardThemeData(elevation: 0, margin: EdgeInsets.zero),
      ),
      home: !_loaded
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _AppShell(
              tabIndex: _tabIndex,
              onTabSelected: (index) => setState(() => _tabIndex = index),
              bookmarks: _bookmarks,
              notes: _notes,
              recentIds: _recentIds,
              loadError: _loadError,
              onOpenSymbol: _openSymbol,
              onToggleBookmark: _toggleBookmark,
              onSaveNote: _saveNote,
              darkMode: _darkMode,
              onDarkModeChanged: _setDarkMode,
              onDismissError: () => setState(() => _loadError = null),
            ),
    );
  }
}

class _AppShell extends StatelessWidget {
  const _AppShell({
    required this.tabIndex,
    required this.onTabSelected,
    required this.bookmarks,
    required this.notes,
    required this.recentIds,
    required this.loadError,
    required this.onOpenSymbol,
    required this.onToggleBookmark,
    required this.onSaveNote,
    required this.darkMode,
    required this.onDarkModeChanged,
    required this.onDismissError,
  });

  final int tabIndex;
  final ValueChanged<int> onTabSelected;
  final Set<String> bookmarks;
  final Map<String, String> notes;
  final List<String> recentIds;
  final Object? loadError;
  final void Function(BuildContext, RecyclingSymbol) onOpenSymbol;
  final ValueChanged<RecyclingSymbol> onToggleBookmark;
  final void Function(RecyclingSymbol, String) onSaveNote;
  final bool darkMode;
  final ValueChanged<bool> onDarkModeChanged;
  final VoidCallback onDismissError;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _LookupScreen(
        bookmarks: bookmarks,
        recentIds: recentIds,
        onOpenSymbol: (symbol) => onOpenSymbol(context, symbol),
        onToggleBookmark: onToggleBookmark,
      ),
      _SavedScreen(
        bookmarks: bookmarks,
        notes: notes,
        onOpenSymbol: (symbol) => onOpenSymbol(context, symbol),
        onToggleBookmark: onToggleBookmark,
        onSaveNote: onSaveNote,
      ),
      _GuideScreen(onOpenSymbol: (symbol) => onOpenSymbol(context, symbol)),
    ];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Row(
          children: [
            Icon(Icons.recycling, color: Color(0xFF168354)),
            SizedBox(width: 9),
            Flexible(
              child: Text(
                'Recycling Symbol Decoder',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: darkMode ? 'Switch to light mode' : 'Switch to dark mode',
            onPressed: () => onDarkModeChanged(!darkMode),
            icon: Icon(darkMode ? Icons.light_mode : Icons.dark_mode),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          if (loadError != null)
            MaterialBanner(
              content: Text(
                'Saved preferences could not be loaded: $loadError',
              ),
              actions: [
                TextButton(
                  onPressed: onDismissError,
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          Expanded(
            child: IndexedStack(index: tabIndex, children: pages),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tabIndex,
        onDestinationSelected: onTabSelected,
        destinations: const [
          NavigationDestination(
            key: Key('tab-lookup'),
            icon: Icon(Icons.search),
            label: 'Lookup',
          ),
          NavigationDestination(
            key: Key('tab-saved'),
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark),
            label: 'Saved',
          ),
          NavigationDestination(
            key: Key('tab-guide'),
            icon: Icon(Icons.menu_book_outlined),
            label: 'Guide',
          ),
        ],
      ),
    );
  }
}

class _LookupScreen extends StatefulWidget {
  const _LookupScreen({
    required this.bookmarks,
    required this.recentIds,
    required this.onOpenSymbol,
    required this.onToggleBookmark,
  });

  final Set<String> bookmarks;
  final List<String> recentIds;
  final ValueChanged<RecyclingSymbol> onOpenSymbol;
  final ValueChanged<RecyclingSymbol> onToggleBookmark;

  @override
  State<_LookupScreen> createState() => _LookupScreenState();
}

class _LookupScreenState extends State<_LookupScreen> {
  String _query = '';
  RecyclingCategory? _category;
  ArrowStyle? _arrowStyle;

  @override
  Widget build(BuildContext context) {
    final symbols = filterSymbols(
      recyclingSymbols,
      query: _query,
      category: _category,
      arrowStyle: _arrowStyle,
    );
    final recent = widget.recentIds
        .map((id) => recyclingSymbols.where((symbol) => symbol.id == id))
        .where((matches) => matches.isNotEmpty)
        .map((matches) => matches.first)
        .toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 1000
            ? 4
            : width >= 640
            ? 3
            : 2;
        return ListView(
          padding: EdgeInsets.symmetric(
            horizontal: width >= 700 ? 28 : 16,
            vertical: 18,
          ),
          children: [
            TextField(
              key: const Key('symbol-search'),
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search code, material, or item…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () => setState(() => _query = ''),
                        icon: const Icon(Icons.close),
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                filled: true,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _filterChip('All', null),
                  ...RecyclingCategory.values.map(
                    (category) =>
                        _filterChip(categoryLabel(category), category),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  key: const Key('quick-number-pad'),
                  onPressed: _showQuickNumberPad,
                  icon: const Icon(Icons.dialpad, size: 18),
                  label: const Text('Quick Number Pad'),
                ),
                PopupMenuButton<ArrowStyle?>(
                  tooltip: 'Filter by symbol style',
                  onSelected: (value) => setState(() => _arrowStyle = value),
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: null, child: Text('All arrow styles')),
                    PopupMenuItem(
                      value: ArrowStyle.solid,
                      child: Text('Solid arrows'),
                    ),
                    PopupMenuItem(
                      value: ArrowStyle.thin,
                      child: Text('Thin arrows'),
                    ),
                    PopupMenuItem(
                      value: ArrowStyle.crossedOutBin,
                      child: Text('Crossed-out bin'),
                    ),
                  ],
                  child: Chip(
                    avatar: const Icon(Icons.filter_alt_outlined, size: 17),
                    label: Text(
                      _arrowStyle == null
                          ? 'Visual Filter'
                          : _arrowLabel(_arrowStyle!),
                    ),
                  ),
                ),
              ],
            ),
            if (recent.isNotEmpty) ...[
              const SizedBox(height: 20),
              const _SectionHeading(
                title: 'Recently Viewed',
                subtitle: 'Your last five lookups',
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 88,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: recent.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 9),
                  itemBuilder: (context, index) {
                    final symbol = recent[index];
                    return ActionChip(
                      avatar: SizedBox(
                        width: 34,
                        child: RecyclingSymbolMark(symbol: symbol, size: 36),
                      ),
                      label: Text('${symbol.code} · ${symbol.abbreviation}'),
                      onPressed: () => widget.onOpenSymbol(symbol),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 20),
            _SectionHeading(
              title: 'Material symbols',
              subtitle: '${symbols.length} codes to explore',
            ),
            const SizedBox(height: 12),
            if (symbols.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 38),
                child: Center(child: Text('No symbols match that search.')),
              )
            else
              GridView.builder(
                key: const Key('symbol-grid'),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: symbols.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 232,
                ),
                itemBuilder: (context, index) {
                  final symbol = symbols[index];
                  return _SymbolCard(
                    key: Key('symbol-card-${symbol.id}'),
                    symbol: symbol,
                    isBookmarked: widget.bookmarks.contains(symbol.id),
                    onTap: () => widget.onOpenSymbol(symbol),
                    onBookmark: () => widget.onToggleBookmark(symbol),
                  );
                },
              ),
          ],
        );
      },
    );
  }

  Widget _filterChip(String label, RecyclingCategory? category) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: _category == category,
        onSelected: (_) => setState(() => _category = category),
      ),
    );
  }

  Future<void> _showQuickNumberPad() async {
    final code = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Quick Number Pad',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.4,
                children: List.generate(7, (index) {
                  final number = index + 1;
                  return FilledButton.tonal(
                    onPressed: () => Navigator.pop(context, '$number'),
                    child: Text(
                      '$number',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || code == null) return;
    final symbol = recyclingSymbols.firstWhere(
      (item) =>
          item.category == RecyclingCategory.plastics && item.code == code,
    );
    widget.onOpenSymbol(symbol);
  }
}

class _SymbolCard extends StatelessWidget {
  const _SymbolCard({
    super.key,
    required this.symbol,
    required this.isBookmarked,
    required this.onTap,
    required this.onBookmark,
  });

  final RecyclingSymbol symbol;
  final bool isBookmarked;
  final VoidCallback onTap;
  final VoidCallback onBookmark;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  tooltip: isBookmarked ? 'Remove bookmark' : 'Save symbol',
                  visualDensity: VisualDensity.compact,
                  onPressed: onBookmark,
                  icon: Icon(
                    isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                  ),
                ),
              ),
              Center(child: RecyclingSymbolMark(symbol: symbol, size: 70)),
              const SizedBox(height: 12),
              Text(
                '${symbol.code} · ${symbol.name}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              _StatusBadge(status: symbol.status),
            ],
          ),
        ),
      ),
    );
  }
}

class _SymbolDetailScreen extends StatelessWidget {
  const _SymbolDetailScreen({
    required this.symbol,
    required this.isBookmarked,
    required this.note,
    required this.onBookmark,
    required this.onSaveNote,
  });

  final RecyclingSymbol symbol;
  final bool isBookmarked;
  final String note;
  final VoidCallback onBookmark;
  final ValueChanged<String> onSaveNote;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(symbol.status);
    return Scaffold(
      key: Key('symbol-detail-${symbol.id}'),
      appBar: AppBar(
        title: Text('${symbol.code} · ${symbol.abbreviation}'),
        actions: [
          IconButton(
            tooltip: isBookmarked ? 'Remove bookmark' : 'Save symbol',
            onPressed: onBookmark,
            icon: Icon(isBookmarked ? Icons.bookmark : Icons.bookmark_border),
          ),
          IconButton(
            tooltip: 'Copy disposal summary',
            onPressed: () => _copySummary(context),
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: ListView(
            key: const Key('symbol-detail-content'),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      RecyclingSymbolMark(symbol: symbol, size: 150),
                      const SizedBox(height: 18),
                      Text(
                        symbol.name,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${categoryLabel(symbol.category)} · ${symbol.abbreviation}',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 13,
                          horizontal: 18,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          statusLabel(symbol.status),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(symbol.description, textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _InfoCard(
                title: 'Common Items',
                icon: Icons.inventory_2_outlined,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: symbol.examples
                      .map((item) => Chip(label: Text(item)))
                      .toList(),
                ),
              ),
              const SizedBox(height: 14),
              _InfoCard(
                title: 'How to Dispose',
                icon: Icons.checklist,
                child: _DisposalChecklist(steps: symbol.disposalSteps),
              ),
              const SizedBox(height: 14),
              _InfoCard(
                title: 'Why It Matters',
                icon: Icons.eco_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Decomposition: ${symbol.decompositionTime}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(symbol.impact),
                  ],
                ),
              ),
              if (symbol.dropOffSearch case final query?) ...[
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () => _findDropOff(context, query),
                  icon: const Icon(Icons.location_on_outlined),
                  label: const Text('Find Drop-off Nearby'),
                ),
              ],
              if (note.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Text('Your note: $note'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _copySummary(BuildContext context) async {
    final summary =
        '${symbol.code} ${symbol.name}: ${statusLabel(symbol.status)}. '
        '${symbol.disposalSteps.join(' ')}';
    await Clipboard.setData(ClipboardData(text: summary));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Disposal summary copied')));
  }

  Future<void> _findDropOff(BuildContext context, String query) async {
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': query,
    });
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open Google Maps.')),
      );
    }
  }
}

class _DisposalChecklist extends StatefulWidget {
  const _DisposalChecklist({required this.steps});
  final List<String> steps;

  @override
  State<_DisposalChecklist> createState() => _DisposalChecklistState();
}

class _DisposalChecklistState extends State<_DisposalChecklist> {
  late List<bool> _checked;

  @override
  void initState() {
    super.initState();
    _checked = List<bool>.filled(widget.steps.length, false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(widget.steps.length, (index) {
        return CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _checked[index],
          onChanged: (value) => setState(() {
            _checked[index] = value ?? false;
          }),
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(widget.steps[index]),
        );
      }),
    );
  }
}

class _SavedScreen extends StatelessWidget {
  const _SavedScreen({
    required this.bookmarks,
    required this.notes,
    required this.onOpenSymbol,
    required this.onToggleBookmark,
    required this.onSaveNote,
  });

  final Set<String> bookmarks;
  final Map<String, String> notes;
  final ValueChanged<RecyclingSymbol> onOpenSymbol;
  final ValueChanged<RecyclingSymbol> onToggleBookmark;
  final void Function(RecyclingSymbol, String) onSaveNote;

  @override
  Widget build(BuildContext context) {
    final savedSymbols = recyclingSymbols
        .where((symbol) => bookmarks.contains(symbol.id))
        .toList();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const _SectionHeading(
          title: 'Saved symbols',
          subtitle: 'Your bookmarks and personal reminders',
        ),
        const SizedBox(height: 14),
        if (savedSymbols.isEmpty)
          const _EmptyState(
            icon: Icons.bookmark_border,
            title: 'Nothing saved yet',
            message: 'Bookmark a symbol to keep it handy here.',
          )
        else
          ...savedSymbols.map(
            (symbol) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  leading: RecyclingSymbolMark(symbol: symbol, size: 48),
                  title: Text(
                    '${symbol.code} · ${symbol.name}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    notes[symbol.id]?.isNotEmpty == true
                        ? notes[symbol.id]!
                        : 'Tap note to add a reminder',
                  ),
                  onTap: () => onOpenSymbol(symbol),
                  trailing: Wrap(
                    spacing: 0,
                    children: [
                      IconButton(
                        tooltip: 'Edit note',
                        onPressed: () => _editNote(
                          context,
                          symbol,
                          notes[symbol.id] ?? '',
                          onSaveNote,
                        ),
                        icon: const Icon(Icons.edit_note),
                      ),
                      IconButton(
                        tooltip: 'Remove bookmark',
                        onPressed: () => onToggleBookmark(symbol),
                        icon: const Icon(Icons.bookmark_remove_outlined),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _editNote(
    BuildContext context,
    RecyclingSymbol symbol,
    String initial,
    void Function(RecyclingSymbol, String) onSave,
  ) async {
    final note = await showDialog<String>(
      context: context,
      builder: (_) => _NoteEditorDialog(
        abbreviation: symbol.abbreviation,
        initial: initial,
      ),
    );
    if (note != null) onSave(symbol, note);
  }
}

class _NoteEditorDialog extends StatefulWidget {
  const _NoteEditorDialog({required this.abbreviation, required this.initial});

  final String abbreviation;
  final String initial;

  @override
  State<_NoteEditorDialog> createState() => _NoteEditorDialogState();
}

class _NoteEditorDialogState extends State<_NoteEditorDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Note for ${widget.abbreviation}'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 60,
        decoration: const InputDecoration(hintText: 'e.g., Shampoo bottle'),
        onSubmitted: (value) => Navigator.pop(context, value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _GuideScreen extends StatefulWidget {
  const _GuideScreen({required this.onOpenSymbol});
  final ValueChanged<RecyclingSymbol> onOpenSymbol;

  @override
  State<_GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<_GuideScreen> {
  int _questionIndex = 0;
  int? _selectedAnswer;
  int _score = 0;

  static const _questions = <_QuizQuestion>[
    _QuizQuestion('What should you do before recycling a food container?', [
      'Rinse it clean',
      'Fill it with water',
      'Put it in a plastic bag',
    ], 0),
    _QuizQuestion('Where should clean plastic shopping bags go?', [
      'Loose in the curbside bin',
      'A participating store drop-off',
      'In paper recycling',
    ], 1),
    _QuizQuestion('What is “wish-cycling”?', [
      'Checking local rules',
      'Putting uncertain items in recycling and hoping',
      'Reusing a jar',
    ], 1),
    _QuizQuestion(
      'What is the best first step when a label says “check locally”?',
      [
        'Assume every town accepts it',
        'Look up your local collection rules',
        'Put it in glass',
      ],
      1,
    ),
    _QuizQuestion('How should cardboard boxes be prepared?', [
      'Flatten and keep dry',
      'Leave them full',
      'Soak them first',
    ], 0),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('guide-content'),
      padding: const EdgeInsets.all(20),
      children: [
        const _SectionHeading(
          title: 'Recycling Guide',
          subtitle: 'A few small habits make a cleaner recycling stream',
        ),
        const SizedBox(height: 14),
        const _FaqCard(
          question: 'Rinse & Dry',
          answer: 'Empty containers and give them a quick rinse. Let them drain so food and liquid do not contaminate paper or other recyclables.',
        ),
        const _FaqCard(
          question: 'No Plastic Bags',
          answer: 'Keep recyclables loose in the bin. Bags and stretchy film can wrap around sorting equipment; use a store film drop-off when available.',
        ),
        const _FaqCard(
          question: 'Wish-cycling',
          answer: 'When unsure, check your local waste service instead of tossing an item into recycling “just in case.” A wrong item can contaminate a whole load.',
        ),
        const _FaqCard(
          question: 'Flatten Cardboard',
          answer: 'Break down clean, dry boxes to save room. Keep waxed, greasy, or food-soiled cardboard out unless your local program says otherwise.',
        ),
        const SizedBox(height: 22),
        _SectionHeading(
          title: _questionIndex == _questions.length
              ? 'Quiz complete'
              : 'Recycling Quiz',
          subtitle: _questionIndex == _questions.length
              ? 'You scored $_score out of ${_questions.length}'
              : 'Question ${_questionIndex + 1} of ${_questions.length}',
        ),
        const SizedBox(height: 10),
        if (_questionIndex == _questions.length)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Icon(
                    _score >= 4 ? Icons.emoji_events_outlined : Icons.eco,
                    size: 42,
                    color: const Color(0xFF188254),
                  ),
                  const SizedBox(height: 10),
                  Text('$_score / ${_questions.length} correct'),
                  TextButton(
                    onPressed: () => setState(() {
                      _questionIndex = 0;
                      _selectedAnswer = null;
                      _score = 0;
                    }),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          )
        else
          _quizCard(),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: () {
            final item = recyclingSymbols.firstWhere(
              (symbol) => symbol.id == 'battery',
            );
            widget.onOpenSymbol(item);
          },
          icon: const Icon(Icons.location_on_outlined),
          label: const Text('Find battery drop-off guidance'),
        ),
      ],
    );
  }

  Widget _quizCard() {
    final question = _questions[_questionIndex];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              question.prompt,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ...List.generate(question.choices.length, (index) {
              final selected = _selectedAnswer == index;
              final correct = index == question.answer;
              final color = _selectedAnswer == null
                  ? null
                  : correct
                  ? Colors.green
                  : selected
                  ? Colors.red
                  : null;
              return Padding(
                padding: const EdgeInsets.only(top: 7),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    foregroundColor: color,
                    side: color == null ? null : BorderSide(color: color),
                  ),
                  onPressed: _selectedAnswer != null
                      ? null
                      : () => setState(() {
                          _selectedAnswer = index;
                          if (index == question.answer) _score++;
                        }),
                  child: Text(question.choices[index]),
                ),
              );
            }),
            if (_selectedAnswer != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _selectedAnswer == question.answer
                          ? 'That’s right!'
                          : 'Not quite — ${question.choices[question.answer]}',
                    ),
                  ),
                  FilledButton.tonal(
                    onPressed: () => setState(() {
                      _questionIndex++;
                      _selectedAnswer = null;
                    }),
                    child: Text(
                      _questionIndex == _questions.length - 1
                          ? 'Finish'
                          : 'Next',
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuizQuestion {
  const _QuizQuestion(this.prompt, this.choices, this.answer);
  final String prompt;
  final List<String> choices;
  final int answer;
}

class _FaqCard extends StatelessWidget {
  const _FaqCard({required this.question, required this.answer});
  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        leading: const Icon(Icons.tips_and_updates_outlined),
        title: Text(
          question,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [Text(answer)],
      ),
    );
  }
}

class RecyclingSymbolMark extends StatelessWidget {
  const RecyclingSymbolMark({required this.symbol, this.size = 64, super.key});

  final RecyclingSymbol symbol;
  final double size;

  @override
  Widget build(BuildContext context) {
    final label = symbol.arrowStyle == ArrowStyle.crossedOutBin
        ? '${symbol.name}, crossed-out bin'
        : '${symbol.code} ${symbol.abbreviation} recycling symbol';
    return Semantics(
      label: label,
      image: true,
      child: ExcludeSemantics(
        child: SizedBox(
          width: size + 22,
          height: size + 20,
          child: CustomPaint(
            painter: _RecyclingMarkPainter(
              symbol: symbol,
              color: _categoryColor(symbol.category),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecyclingMarkPainter extends CustomPainter {
  const _RecyclingMarkPainter({required this.symbol, required this.color});
  final RecyclingSymbol symbol;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final markHeight = size.height - 19;
    final markWidth = size.width;
    final center = Offset(markWidth / 2, markHeight / 2);
    final scale = markHeight / 100;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5 * scale
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    if (symbol.arrowStyle == ArrowStyle.crossedOutBin) {
      final bin = Rect.fromCenter(
        center: center,
        width: 48 * scale,
        height: 56 * scale,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(bin, Radius.circular(3 * scale)),
        paint,
      );
      canvas.drawLine(
        Offset(center.dx - 18 * scale, center.dy - 34 * scale),
        Offset(center.dx + 18 * scale, center.dy - 34 * scale),
        paint,
      );
      canvas.drawLine(
        Offset(center.dx - 9 * scale, center.dy - 41 * scale),
        Offset(center.dx + 9 * scale, center.dy - 41 * scale),
        paint,
      );
      canvas.drawLine(
        Offset(center.dx - 33 * scale, center.dy - 41 * scale),
        Offset(center.dx + 33 * scale, center.dy + 41 * scale),
        paint..strokeWidth = 7 * scale,
      );
    } else {
      final triangle = Path()
        ..moveTo(center.dx, 5 * scale)
        ..lineTo(markWidth - 8 * scale, markHeight - 8 * scale)
        ..lineTo(8 * scale, markHeight - 8 * scale)
        ..close();
      paint
        ..strokeWidth =
            (symbol.arrowStyle == ArrowStyle.solid ? 6 : 2.8) * scale
        ..style = PaintingStyle.stroke;
      canvas.drawPath(triangle, paint);
      _drawArrowHead(
        canvas,
        Offset(center.dx, 5 * scale),
        Offset(markWidth - 8 * scale, markHeight - 8 * scale),
        color,
        scale,
      );
      _drawArrowHead(
        canvas,
        Offset(markWidth - 8 * scale, markHeight - 8 * scale),
        Offset(8 * scale, markHeight - 8 * scale),
        color,
        scale,
      );
      _drawArrowHead(
        canvas,
        Offset(8 * scale, markHeight - 8 * scale),
        Offset(center.dx, 5 * scale),
        color,
        scale,
      );
      final text = TextPainter(
        text: TextSpan(
          text: symbol.code,
          style: TextStyle(
            color: color,
            fontSize: symbol.code.length > 2 ? 19 * scale : 27 * scale,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: markWidth - 18 * scale);
      text.paint(
        canvas,
        Offset(
          center.dx - text.width / 2,
          center.dy - text.height / 2 + 5 * scale,
        ),
      );
    }
    final abbreviationPainter = TextPainter(
      text: TextSpan(
        text: symbol.abbreviation,
        style: TextStyle(
          color: color,
          fontSize: 10 * scale,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: size.width);
    abbreviationPainter.paint(
      canvas,
      Offset((size.width - abbreviationPainter.width) / 2, size.height - 15),
    );
  }

  void _drawArrowHead(
    Canvas canvas,
    Offset start,
    Offset end,
    Color color,
    double scale,
  ) {
    final direction = end - start;
    final angle = direction.direction;
    final tip = Offset.lerp(start, end, 0.48)!;
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(
        tip.dx - 12 * scale * math.cos(angle - 0.62),
        tip.dy - 12 * scale * math.sin(angle - 0.62),
      )
      ..lineTo(
        tip.dx - 12 * scale * math.cos(angle + 0.62),
        tip.dy - 12 * scale * math.sin(angle + 0.62),
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _RecyclingMarkPainter oldDelegate) =>
      oldDelegate.symbol != symbol || oldDelegate.color != color;
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final RecyclingStatus status;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        statusLabel(status),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: const Color(0xFF168254)),
                const SizedBox(width: 9),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 13),
            child,
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Icon(icon, size: 42, color: const Color(0xFF168254)),
            const SizedBox(height: 8),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

Color _categoryColor(RecyclingCategory category) => switch (category) {
  RecyclingCategory.plastics => const Color(0xFF148355),
  RecyclingCategory.paper => const Color(0xFF427A4A),
  RecyclingCategory.metal => const Color(0xFF526B88),
  RecyclingCategory.glass => const Color(0xFF278477),
  RecyclingCategory.special => const Color(0xFFAD6C25),
};

Color _statusColor(RecyclingStatus status) => switch (status) {
  RecyclingStatus.recyclable => const Color(0xFF168254),
  RecyclingStatus.checkLocally => const Color(0xFFAA6B13),
  RecyclingStatus.trash => const Color(0xFFB33838),
};

String _arrowLabel(ArrowStyle style) => switch (style) {
  ArrowStyle.solid => 'Solid arrows',
  ArrowStyle.thin => 'Thin arrows',
  ArrowStyle.crossedOutBin => 'Crossed-out bin',
};
