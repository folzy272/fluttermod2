import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'notes/notes_repository.dart';
import 'notes/notes_screen.dart';
import 'search/search_history_service.dart';
import 'search/search_screen.dart';
import 'ui.dart';
import 'users/users_repository.dart';
import 'users/users_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ModuleApp(prefs: prefs, notes: NotesRepository(), client: http.Client()),
  );
}

class ModuleApp extends StatelessWidget {
  const ModuleApp({
    super.key,
    required this.prefs,
    required this.notes,
    required this.client,
  });
  final SharedPreferences prefs;
  final NotesRepository notes;
  final http.Client client;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Записник',
      locale: const Locale('uk'),
      supportedLocales: const [Locale('uk')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: teal).copyWith(
          primary: teal,
          surface: Colors.white,
          onSurface: ink,
          secondaryContainer: mist,
        ),
        scaffoldBackgroundColor: const Color(0xfff4f7f7),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: mist,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xffcfdbdc)),
          ),
        ),
      ),
      home: Home(prefs: prefs, notes: notes, client: client),
    );
  }
}

class Home extends StatefulWidget {
  const Home({
    super.key,
    required this.prefs,
    required this.notes,
    required this.client,
  });
  final SharedPreferences prefs;
  final NotesRepository notes;
  final http.Client client;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _selected = 0;
  late final _history = SearchHistoryService(widget.prefs);
  late final _users = UsersRepository(widget.client, widget.prefs);
  final _visited = {0};

  @override
  void dispose() {
    widget.client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: IndexedStack(
                index: _selected,
                children: [
                  SearchScreen(service: _history),
                  if (_visited.contains(1))
                    NotesScreen(repository: widget.notes)
                  else
                    const SizedBox.shrink(),
                  if (_visited.contains(2))
                    UsersScreen(repository: _users)
                  else
                    const SizedBox.shrink(),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selected,
        onDestinationSelected: (index) {
          FocusScope.of(context).unfocus();
          setState(() {
            _selected = index;
            _visited.add(index);
          });
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.search), label: 'Пошук'),
          NavigationDestination(
            icon: Icon(Icons.edit_note_outlined),
            label: 'Нотатки',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            label: 'Люди',
          ),
        ],
      ),
    );
  }
}
