import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'main.dart';

/* ============ Palette tirée du dépliant Word ============ */
const kBg = Color(0xFFFBF8F3); // fond crème
const kInk = Color(0xFF1E223F); // bleu nuit (textes + bordures)
const kBlue = Color(0xFF4369F5);
const kRed = Color(0xFFE64B54);
const kTeal = Color(0xFF10A393);
const kOrange = Color(0xFFFEAF00);
const kYellow = Color(0xFFFEC119);
const kPurple = Color(0xFF7A5AF9);
const kGreen = Color(0xFF16A34A);
// pastels (fonds des pastilles)
const kBlueSoft = Color(0xFFE0EDFF);
const kPurpleSoft = Color(0xFFE8E2FF);
const kGreenSoft = Color(0xFFDBF4E8);
const kTealSoft = Color(0xFFD6F2ED);
const kGreySoft = Color(0xFFEAEAF4);

const kBorder = 2.5; // épaisseur des contours
const kRadius = 16.0;

/// Gardé pour compatibilité (plus de dégradé : aplat bleu).
const kGrad = LinearGradient(colors: [kBlue, kBlue]);

/// Police : titres très gras, texte en Poppins (proche de celle du dépliant).
TextTheme _text() {
  final base = GoogleFonts.poppinsTextTheme().apply(bodyColor: kInk, displayColor: kInk);
  return base;
}

OutlineInputBorder _ob(Color c) =>
    OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c, width: kBorder));

ThemeData appTheme() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: kBlue).copyWith(
    primary: kBlue,
    onPrimary: Colors.white,
    secondary: kPurple,
    surface: kBg,
    onSurface: kInk,
    outline: kInk,
  ),
  scaffoldBackgroundColor: kBg,
  textTheme: _text(),
  primaryTextTheme: _text(),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: kBlue,
      foregroundColor: Colors.white,
      elevation: 0,
      textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: kInk, width: kBorder)),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: kInk,
      backgroundColor: Colors.white,
      textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w700),
      side: const BorderSide(color: kInk, width: kBorder),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(foregroundColor: kBlue, textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
  ),
  floatingActionButtonTheme: FloatingActionButtonThemeData(
    backgroundColor: kOrange,
    foregroundColor: kInk,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: kInk, width: kBorder)),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    labelStyle: GoogleFonts.poppins(color: kInk.withValues(alpha: .7), fontWeight: FontWeight.w500),
    enabledBorder: _ob(kInk),
    focusedBorder: _ob(kBlue),
    border: _ob(kInk),
  ),
  cardTheme: CardThemeData(
    color: Colors.white,
    elevation: 0,
    margin: const EdgeInsets.symmetric(vertical: 6),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadius), side: const BorderSide(color: kInk, width: kBorder)),
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadius), side: const BorderSide(color: kInk, width: kBorder)),
    titleTextStyle: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w800, color: kInk),
  ),
  checkboxTheme: CheckboxThemeData(
    side: const BorderSide(color: kInk, width: 2),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? kInk : Colors.white),
    checkColor: const WidgetStatePropertyAll(Colors.white),
  ),
  switchTheme: SwitchThemeData(
    trackOutlineColor: const WidgetStatePropertyAll(kInk),
    trackOutlineWidth: const WidgetStatePropertyAll(2),
    thumbColor: const WidgetStatePropertyAll(kInk),
    trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? kYellow : Colors.white),
  ),
  snackBarTheme: SnackBarThemeData(
    backgroundColor: kInk,
    contentTextStyle: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(color: kBlue, linearTrackColor: kBlueSoft),
  dividerTheme: const DividerThemeData(color: kInk, thickness: 1.5),
  navigationBarTheme: NavigationBarThemeData(
    height: 72,
    backgroundColor: Colors.white,
    indicatorColor: kYellow,
    indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: kInk, width: 2)),
    elevation: 0,
    labelTextStyle: WidgetStatePropertyAll(GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700, color: kInk)),
    iconTheme: const WidgetStatePropertyAll(IconThemeData(color: kInk)),
  ),
);

/// Carte "brutaliste" : fond, contour épais bleu nuit, ombre dure décalée.
BoxDecoration panel({Color color = Colors.white, double radius = kRadius, double shadow = 5}) => BoxDecoration(
  color: color,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: kInk, width: kBorder),
  boxShadow: [BoxShadow(color: kInk, offset: Offset(shadow, shadow))],
);

/// Petite étiquette arrondie (comme « OBJECTIF » / « Équipe » du dépliant).
Widget tag(String t, Color bg, {Color fg = kInk}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
  decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20), border: Border.all(color: kInk, width: 2)),
  child: Text(t, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w800)),
);

Color noteColor(double n) => n >= 14 ? kTeal : (n >= 10 ? kOrange : kRed);
double note20(Map x) => (x['score'] as num) / (x['total'] as num) * 20;

/// Barre du haut : fond crème, titre noir très gras, trait épais en dessous.
PreferredSizeWidget gradAppBar(String t, {List<Widget>? actions}) => AppBar(
  title: Text(t, style: GoogleFonts.poppins(fontWeight: FontWeight.w900, fontSize: 22, color: kInk)),
  foregroundColor: kInk,
  backgroundColor: kBg,
  surfaceTintColor: Colors.transparent,
  actions: actions,
  elevation: 0,
  scrolledUnderElevation: 0,
  shape: const Border(bottom: BorderSide(color: kInk, width: kBorder)),
);

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, text;
  const EmptyState({super.key, required this.icon, required this.title, required this.text});
  @override
  Widget build(BuildContext c) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            color: kYellow,
            shape: BoxShape.circle,
            border: Border.all(color: kInk, width: kBorder),
            boxShadow: const [BoxShadow(color: kInk, offset: Offset(4, 4))],
          ),
          child: Icon(icon, color: kInk, size: 46),
        ),
        const SizedBox(height: 22),
        Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text(text, textAlign: TextAlign.center, style: TextStyle(color: kInk.withValues(alpha: .7))),
      ]),
    ),
  );
}

/// Carte d'un examen (mêmes paramètres qu'un ListTile).
class ExamCard extends StatelessWidget {
  final Widget title, subtitle, trailing;
  final Color color;
  const ExamCard({super.key, required this.title, required this.subtitle, required this.trailing, this.color = kBlue});
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 20, 10),
    child: Container(
      decoration: panel(),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      child: Row(children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12), border: Border.all(color: kInk, width: 2)),
          child: const Icon(Icons.quiz, color: Colors.white),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            DefaultTextStyle.merge(style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800), child: title),
            const SizedBox(height: 3),
            DefaultTextStyle.merge(style: TextStyle(color: kInk.withValues(alpha: .65), fontSize: 13), child: subtitle),
          ]),
        ),
        trailing,
      ]),
    ),
  );
}

/// Coque de l'app : 3 onglets, barre blanche avec trait épais au-dessus.
class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int i = 0;
  @override
  Widget build(BuildContext c) {
    final pages = [const ExamsPage(), FixPage(done: () => setState(() => i = 2)), const ResultsScreen()];
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: KeyedSubtree(key: ValueKey(i), child: pages[i]),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: kInk, width: kBorder))),
        child: NavigationBar(
          selectedIndex: i,
          onDestinationSelected: (v) => setState(() => i = v),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.library_books_outlined), selectedIcon: Icon(Icons.library_books), label: 'Examens'),
            NavigationDestination(icon: Icon(Icons.document_scanner_outlined), selectedIcon: Icon(Icons.document_scanner), label: 'Corriger'),
            NavigationDestination(icon: Icon(Icons.emoji_events_outlined), selectedIcon: Icon(Icons.emoji_events), label: 'Résultats'),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String v, l;
  final Color bg;
  const _Stat(this.v, this.l, this.bg);
  @override
  Widget build(BuildContext c) => Expanded(
    child: Container(
      margin: const EdgeInsets.fromLTRB(5, 0, 9, 6),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: panel(color: bg, radius: 14, shadow: 4),
      child: Column(children: [
        Text(v, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: kInk)),
        Text(l, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kInk)),
      ]),
    ),
  );
}

/// Résultats : statistiques + galerie des copies avec la note en badge.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});
  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  List<Map> r = [];
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final x = await DB.db.query('results', orderBy: 'id DESC');
    setState(() => r = x);
  }

  @override
  Widget build(BuildContext c) {
    final notes = r.map(note20).toList();
    final avg = notes.isEmpty ? 0.0 : notes.reduce((a, b) => a + b) / notes.length;
    final best = notes.isEmpty ? 0.0 : notes.reduce((a, b) => a > b ? a : b);
    return Scaffold(
      appBar: gradAppBar('Résultats'),
      body: r.isEmpty
          ? const EmptyState(icon: Icons.emoji_events, title: 'Aucun résultat', text: 'Corrige une copie : sa note et sa photo apparaîtront ici.')
          : Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(11, 16, 11, 6),
          child: Row(children: [
            _Stat('${r.length}', 'copies', kPurpleSoft),
            _Stat(avg.toStringAsFixed(1), 'moyenne /20', kBlueSoft),
            _Stat(best.toStringAsFixed(1), 'meilleure', kGreenSoft),
          ]),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 20, 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 16, mainAxisSpacing: 16, childAspectRatio: 0.8),
            itemCount: r.length,
            itemBuilder: (_, i) {
              final x = r[i], n = note20(x);
              return InkWell(
                borderRadius: BorderRadius.circular(kRadius),
                onTap: () async {
                  await Navigator.push(c, MaterialPageRoute(builder: (_) => ResultDetail(x)));
                  load();
                },
                child: Container(
                  decoration: panel(),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(kRadius - 2),
                    child: Stack(fit: StackFit.expand, children: [
                      x['photo'] != null
                          ? Image.memory(x['photo'] as Uint8List, fit: BoxFit.cover, alignment: Alignment.topCenter, cacheWidth: 400)
                          : Container(color: kBlueSoft, child: const Icon(Icons.description, color: kInk, size: 48)),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                              begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, kInk], stops: [0.5, 1]),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: noteColor(n), borderRadius: BorderRadius.circular(20), border: Border.all(color: kInk, width: 2)),
                          child: Text('${n.toStringAsFixed(1)}/20', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 10,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                          Text('${x['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                          Text('${x['exam']} · V${x['ver']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        ]),
                      ),
                    ]),
                  ),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

/// Détail d'un résultat : jauge de note, infos en pastilles, photo, suppression.
class ResultDetail extends StatelessWidget {
  final Map x;
  const ResultDetail(this.x, {super.key});

  Widget chip(IconData i, String t, Color bg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20), border: Border.all(color: kInk, width: 2)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(i, size: 16, color: kInk),
      const SizedBox(width: 6),
      Flexible(child: Text(t, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
    ]),
  );

  @override
  Widget build(BuildContext c) {
    final n = note20(x), col = noteColor(n);
    return Scaffold(
      appBar: gradAppBar('${x['name']}'),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 21, 16), children: [
        Container(
          decoration: panel(),
          padding: const EdgeInsets.all(22),
          child: Column(children: [
            SizedBox(
              width: 160,
              height: 160,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: (n / 20).clamp(0.0, 1.0),
                    strokeWidth: 14,
                    strokeCap: StrokeCap.round,
                    color: col,
                    backgroundColor: kGreySoft,
                  ),
                ),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(n.toStringAsFixed(1), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: kInk)),
                  Text('/ 20', style: TextStyle(color: kInk.withValues(alpha: .65), fontWeight: FontWeight.w600)),
                ]),
              ]),
            ),
            const SizedBox(height: 14),
            Text('${x['score']} / ${x['total']} points', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
              chip(Icons.menu_book, '${x['exam']}', kBlueSoft),
              chip(Icons.layers, 'Version ${x['ver']}', kPurpleSoft),
              chip(Icons.rule, '${modes[x['mode']]}', kTealSoft),
              chip(Icons.event, fmt(x['date'] as int), kGreenSoft),
            ]),
          ]),
        ),
        if (x['photo'] != null) ...[
          const SizedBox(height: 20),
          Container(
            decoration: panel(),
            child: ClipRRect(borderRadius: BorderRadius.circular(kRadius - 2), child: Image.memory(x['photo'] as Uint8List)),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: kRed),
          icon: const Icon(Icons.delete_outline),
          label: const Text('Supprimer ce résultat'),
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: c,
              builder: (d) => AlertDialog(
                title: const Text('Supprimer ce résultat ?'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Non')),
                  TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Oui')),
                ],
              ),
            );
            if (ok == true) {
              await DB.db.delete('results', where: 'id=?', whereArgs: [x['id']]);
              if (c.mounted) Navigator.pop(c);
            }
          },
        ),
      ]),
    );
  }
}