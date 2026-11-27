import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:barcode/barcode.dart' as bc;
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as im;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as pth;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:sqflite/sqflite.dart';
import 'ui.dart';

const modes = {
  'strict': 'Stricte (1 case fausse = 0)',
  'prop': 'Proportionnelle sans pénalité',
  'pen': 'Proportionnelle avec pénalité',
  'all': 'Tout ou rien',
};
String L(int i) => String.fromCharCode(65 + i);
List qs(Map e) => jsonDecode(e['questions']);
List? vs(Map e) => e['vers'] == null ? null : jsonDecode(e['vers']);
String fmt(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.day}/${d.month}/${d.year} ${d.hour}:${d.minute.toString().padLeft(2, '0')}';
}

/// Crée automatiquement les versions A (ordre d'origine) et B (même questions, ordre différent).
List<Map> genVers(List q, bool shuffleOptions) {
  final r = Random();
  List<int> idx(int n) => List<int>.generate(n, (i) => i);
  final n = q.length;
  final ob = idx(n);
  if (n > 1) {
    var t = 0;
    do {
      ob.shuffle(r);
      t++;
    } while (t < 20 && List.generate(n, (i) => ob[i] == i).every((x) => x));
  }
  return [
    {'l': 'A', 'order': idx(n), 'oo': q.map((x) => idx((x['options'] as List).length)).toList()},
    {
      'l': 'B',
      'order': ob,
      'oo': ob.map((qi) {
        final o = idx((q[qi]['options'] as List).length);
        if (shuffleOptions) o.shuffle(r);
        return o;
      }).toList(),
    },
  ];
}

/* ---------------- Mise en page de la grille (partagée PDF + scanner) ---------------- */
/// Positions en points (pt) sur la grille 300x290.
/// Le PDF et le scanner utilisent exactement les mêmes valeurs.
class Lay {
  static const w = 300.0, h = 290.0;
  static const qx = 236.0, qy = 8.0, qsz = 56.0; // QR code
  static const gx = 12.0, gy = 100.0; // début de la grille
  static const pitch = 15.0, box = 12.0, bp = 14.0, colGap = 130.0;
  static const scale = 3.0; // pixels par pt dans l'image redressée

  /// Coin haut-gauche de la case (question i, proposition j).
  static Offset boxTL(int i, int j, int n) {
    final per = (n / 2).ceil();
    return Offset(gx + (i ~/ per) * colGap + 16 + j * bp, gy + 12 + (i % per) * pitch);
  }
}

/* ---------------- Traitement d'image ---------------- */
double lum(im.Image m, num x, num y) {
  final p = m.getPixelSafe(x.round(), y.round());
  return 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
}

/// Redresse la feuille à partir des coins du QR (haut-gauche, haut-droit, bas-droit, bas-gauche).
im.Image warpSheet(im.Image src, List<Point<int>> p, double sc) {
  final o = im.Image(width: (Lay.w * sc).round(), height: (Lay.h * sc).round());
  final ux = (p[1].x - p[0].x).toDouble(), uy = (p[1].y - p[0].y).toDouble();
  final vx = (p[3].x - p[0].x).toDouble(), vy = (p[3].y - p[0].y).toDouble();
  for (var y = 0; y < o.height; y++) {
    for (var x = 0; x < o.width; x++) {
      final u = (x / sc - Lay.qx) / Lay.qsz, v = (y / sc - Lay.qy) / Lay.qsz;
      final sx = (p[0].x + u * ux + v * vx).round(), sy = (p[0].y + u * uy + v * vy).round();
      if (sx < 0 || sy < 0 || sx >= src.width || sy >= src.height) {
        o.setPixelRgb(x, y, 255, 255, 255);
      } else {
        final q = src.getPixel(sx, sy);
        o.setPixelRgb(x, y, q.r.toInt(), q.g.toInt(), q.b.toInt());
      }
    }
  }
  return o;
}

/// Teste les 4 rotations possibles de l'ordre des coins : la bonne donne des cases
/// "centre clair, bord sombre".
List<Point<int>> bestCorners(im.Image src, List<Point<int>> c, Map vv) {
  const sc = 2.0;
  final oo = vv['oo'] as List, n = oo.length;
  var best = c;
  var bestS = -1e9;
  for (var r = 0; r < 4; r++) {
    final p = [for (var k = 0; k < 4; k++) c[(k + r) % 4]];
    final w = warpSheet(src, p, sc);
    double s = 0;
    int k = 0;
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < (oo[i] as List).length; j++) {
        final t = Lay.boxTL(i, j, n);
        var edge = 255.0;
        for (var d = -1; d <= 1; d++) {
          edge = min(edge, lum(w, (t.dx + 0.4) * sc + d, (t.dy + 6) * sc));
        }
        s += lum(w, (t.dx + 6) * sc, (t.dy + 6) * sc) - edge;
        k++;
      }
    }
    s /= max(1, k);
    if (s > bestS) {
      bestS = s;
      best = p;
    }
  }
  return best;
}

/// Lit les cases noircies sur la feuille redressée.
Set<String> readMarks(im.Image w, Map vv) {
  final oo = vv['oo'] as List, n = oo.length, s = Lay.scale;
  final vals = <String, double>{};
  for (var i = 0; i < n; i++) {
    for (var j = 0; j < (oo[i] as List).length; j++) {
      final t = Lay.boxTL(i, j, n);
      double sum = 0;
      for (var a = 0; a < 6; a++) {
        for (var b = 0; b < 6; b++) {
          sum += lum(w, (t.dx + 3.5 + a) * s, (t.dy + 3.5 + b) * s);
        }
      }
      vals['${i}_$j'] = sum / 36;
    }
  }
  if (vals.isEmpty) return {};
  final sorted = vals.values.toList()..sort();
  final paper = sorted[(sorted.length * 0.85).floor().clamp(0, sorted.length - 1)];
  // Seuil : monte 0.8 vers 0.85 si des cases remplies sont ratées
  return {for (final kv in vals.entries) if (kv.value < paper * 0.8) kv.key};
}

/* ---------------- Base de données locale ---------------- */
class DB {
  static late Database db;
  static Future<void> init() async {
    db = await openDatabase(pth.join(await getDatabasesPath(), 'qcm.db'),
        version: 1, onCreate: (d, _) async {
          await d.execute(
              'CREATE TABLE exams(id INTEGER PRIMARY KEY AUTOINCREMENT,title TEXT,mode TEXT,questions TEXT,vers TEXT)');
          await d.execute(
              'CREATE TABLE results(id INTEGER PRIMARY KEY AUTOINCREMENT,examId INTEGER,exam TEXT,ver TEXT,mode TEXT,name TEXT,date INTEGER,score REAL,total INTEGER,photo BLOB)');
        });
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DB.init();
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'QCM',
    theme: appTheme(),
    home: const AppShell(),
  ));
}

/* ---------------- Liste des examens ---------------- */
class ExamsPage extends StatefulWidget {
  const ExamsPage({super.key});
  @override
  State<ExamsPage> createState() => _ExamsState();
}

class _ExamsState extends State<ExamsPage> {
  List<Map> ex = [];
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final r = await DB.db.query('exams', orderBy: 'id DESC');
    setState(() => ex = r);
  }

  /// Grille de réponses en positions absolues (mêmes valeurs que le scanner).
  pw.Widget sheet(Map e, Map ver, int n) {
    final oo = ver['oo'] as List;
    final mx = qs(e).map((x) => (x['options'] as List).length).reduce(max);
    final per = (n / 2).ceil();
    pw.Widget at(double x, double y, pw.Widget w) => pw.Positioned(left: x, top: y, child: w);
    const s7 = pw.TextStyle(fontSize: 7);
    final b8 = pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold);
    return pw.Container(
      width: Lay.w,
      height: Lay.h,
      decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.3, color: PdfColors.grey600)),
      child: pw.Stack(children: [
        at(12, 8, pw.Text('GRILLE DE REPONSES - QCM', style: b8)),
        at(12, 20, pw.Text('${e['title']}', style: s7)),
        at(12, 30, pw.Text('Version ${ver['l']}', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold))),
        at(12, 43, pw.Text('Noircissez la case entierement (pas de croix). Nom en MAJUSCULES.', style: const pw.TextStyle(fontSize: 5))),
        at(12, 56, pw.Text('Nom et prenom : ________________________________', style: s7)),
        at(12, 72, pw.Text('Classe / Groupe : ____________   Date : ____________', style: s7)),
        at(Lay.qx, Lay.qy,
            pw.BarcodeWidget(barcode: bc.Barcode.qrCode(), data: '${e['id']}|${ver['l']}', width: Lay.qsz, height: Lay.qsz)),
        for (var c = 0; c < 2; c++)
          for (var j = 0; j < mx; j++)
            at(Lay.gx + c * Lay.colGap + 16 + j * Lay.bp, Lay.gy,
                pw.SizedBox(width: 12, child: pw.Center(child: pw.Text(L(j), style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold))))),
        for (var i = 0; i < n; i++) ...[
          at(Lay.gx + (i ~/ per) * Lay.colGap, Lay.boxTL(i, 0, n).dy + 2, pw.Text('${i + 1}', style: s7)),
          for (var j = 0; j < (oo[i] as List).length; j++)
            at(Lay.boxTL(i, j, n).dx, Lay.boxTL(i, j, n).dy,
                pw.Container(width: Lay.box, height: Lay.box, decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.8)))),
        ],
        at(12, 268, pw.Text('Note : ______ / $n     Signature : ______________', style: s7)),
      ]),
    );
  }

  Future<void> makePdf(Map e) async {
    try {
      final q = qs(e), v = vs(e)!, n = q.length;
      final doc = pw.Document();
      // 1) Sujets (questions) de chaque version
      for (final ver in v) {
        final order = ver['order'] as List, oo = ver['oo'] as List;
        doc.addPage(pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          build: (_) => [
            pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text('${e['title']}', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                pw.Text('Version ${ver['l']}'),
                pw.SizedBox(height: 8),
                pw.Text('Nom et prenom : ______________________'),
              ]),
              pw.BarcodeWidget(barcode: bc.Barcode.qrCode(), data: '${e['id']}|${ver['l']}', width: 70, height: 70),
            ]),
            pw.Divider(),
            for (var i = 0; i < order.length; i++)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                  pw.Text('${i + 1}. ${q[order[i]]['q']}'),
                  for (var j = 0; j < (oo[i] as List).length; j++)
                    pw.Text('     ${L(j)}. ${q[order[i]]['options'][oo[i][j]]}'),
                ]),
              ),
          ],
        ));
      }
      // 2) Grilles de réponses : une page par version
      for (final ver in v) {
        doc.addPage(pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(14),
          build: (_) => pw.Align(
            alignment: pw.Alignment.topCenter,
            child: sheet(e, ver, n),
          ),
        ));
      }
      final bytes = await doc.save();
      final name = '${e['title']}'.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
      await Printing.layoutPdf(onLayout: (_) async => bytes, name: name);
    } catch (err, st) {
      debugPrint('PDF: $err\n$st');
      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(title: const Text('Erreur PDF'), content: SelectableText('$err')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: gradAppBar('Examens QCM'),
    floatingActionButton: FloatingActionButton(
      onPressed: () async {
        await Navigator.push(c, MaterialPageRoute(builder: (_) => const NewExam()));
        load();
      },
      child: const Icon(Icons.add),
    ),
    body: ex.isEmpty
        ? const EmptyState(icon: Icons.note_add, title: 'Aucun examen', text: 'Appuie sur + pour créer ton premier QCM')
        : ListView(
      children: ex
          .map((e) => ExamCard(
        title: Text(e['title']),
        subtitle: Text('${qs(e).length} questions · ${e['vers'] == null ? 0 : vs(e)!.length} version(s)'),
        trailing: PopupMenuButton<String>(
          onSelected: (a) async {
            if (a == 'p' && e['vers'] != null) await makePdf(e);
            if (a == 'd') {
              await DB.db.delete('exams', where: 'id=?', whereArgs: [e['id']]);
              load();
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'p', child: Text('Exporter le PDF (versions A et B)')),
            PopupMenuItem(value: 'd', child: Text('Supprimer')),
          ],
        ),
      ))
          .toList(),
    ),
  );
}

/* ---------------- Nouvel examen (manuel ou JSON) ---------------- */
class NewExam extends StatefulWidget {
  const NewExam({super.key});
  @override
  State<NewExam> createState() => _NewExamState();
}

class _NewExamState extends State<NewExam> {
  final t = TextEditingController();
  List<Map> q = [];
  String mode = 'strict';
  bool so = true;

  void snack(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));

  Future<void> imp() async {
    final f = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['json']);
    if (f == null) return;
    try {
      final j = jsonDecode(utf8.decode(await f.readAsBytes()));
      if (t.text.isEmpty) t.text = j['title'] ?? '';
      setState(() => q = (j['questions'] as List)
          .map<Map>((x) => {
        'q': x['q'] ?? x['question'],
        'options': List<String>.from(x['options']),
        'ok': List<int>.from(x['correct'] ?? x['ok']),
      })
          .toList());
    } catch (_) {
      snack('JSON invalide');
    }
  }

  Future<void> add() async {
    final a = TextEditingController();
    final opts = [TextEditingController(), TextEditingController()];
    final good = [false, false];
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('Nouvelle question'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: a, decoration: const InputDecoration(labelText: 'Question')),
              const SizedBox(height: 8),
              const Align(alignment: Alignment.centerLeft, child: Text('Coche les bonnes réponses :')),
              for (var i = 0; i < opts.length; i++)
                Row(children: [
                  Checkbox(value: good[i], onChanged: (v) => set(() => good[i] = v!)),
                  Expanded(child: TextField(controller: opts[i], decoration: InputDecoration(labelText: 'Proposition ${L(i)}'))),
                ]),
              TextButton.icon(
                onPressed: () => set(() {
                  opts.add(TextEditingController());
                  good.add(false);
                }),
                icon: const Icon(Icons.add),
                label: const Text('Ajouter une proposition'),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Ajouter')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final o = <String>[];
    final g = <int>[];
    for (var i = 0; i < opts.length; i++) {
      final x = opts[i].text.trim();
      if (x.isEmpty) continue;
      if (good[i]) g.add(o.length);
      o.add(x);
    }
    if (a.text.trim().isEmpty || o.length < 2 || g.isEmpty) {
      return snack('Question, 2 propositions et au moins 1 bonne réponse requises');
    }
    setState(() => q.add({'q': a.text.trim(), 'options': o, 'ok': g}));
  }

  Future<void> save() async {
    if (t.text.trim().isEmpty || q.isEmpty) return snack('Titre et questions requis');
    if (q.length > 20) return snack('Maximum 20 questions par grille');
    await DB.db.insert('exams', {
      'title': t.text.trim(),
      'mode': mode,
      'questions': jsonEncode(q),
      'vers': jsonEncode(genVers(q, so)), // versions A et B créées automatiquement
    });
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: gradAppBar('Nouvel examen', actions: [
      IconButton(onPressed: save, icon: const Icon(Icons.save)),
    ]),
    body: ListView(padding: const EdgeInsets.all(12), children: [
      TextField(controller: t, decoration: const InputDecoration(labelText: "Titre de l'examen")),
      const SizedBox(height: 8),
      DropdownButton<String>(
        isExpanded: true,
        value: mode,
        items: modes.entries.map((x) => DropdownMenuItem(value: x.key, child: Text(x.value))).toList(),
        onChanged: (v) => setState(() => mode = v!),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Version B : mélanger aussi les propositions'),
        value: so,
        onChanged: (v) => setState(() => so = v),
      ),
      const Text('Les versions A et B sont créées automatiquement (mêmes questions, ordre différent).', style: TextStyle(fontSize: 12)),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: OutlinedButton.icon(onPressed: imp, icon: const Icon(Icons.upload_file), label: const Text('Importer JSON'))),
        const SizedBox(width: 8),
        Expanded(child: OutlinedButton.icon(onPressed: add, icon: const Icon(Icons.add), label: const Text('Question'))),
      ]),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text('Format JSON : {"title":"...","questions":[{"q":"...","options":["a","b"],"correct":[0]}]}',
            style: TextStyle(fontSize: 12)),
      ),
      for (var i = 0; i < q.length; i++)
        Card(
          child: ListTile(
            title: Text('${i + 1}. ${q[i]['q']}'),
            subtitle: Text([
              for (var j = 0; j < (q[i]['options'] as List).length; j++)
                '${(q[i]['ok'] as List).contains(j) ? '✔' : '•'} ${L(j)}. ${q[i]['options'][j]}'
            ].join('\n')),
            trailing: IconButton(icon: const Icon(Icons.delete), onPressed: () => setState(() => q.removeAt(i))),
          ),
        ),
    ]),
  );
}

/* ---------------- Correction d'une copie ---------------- */
double pts(List ok, List<int> s, String m) {
  final c = s.where(ok.contains).length, w = s.length - c, n = ok.length;
  switch (m) {
    case 'strict':
      return w > 0 ? 0 : c / n;
    case 'prop':
      return c / n;
    case 'pen':
      return max(0.0, (c - w) / n);
    default:
      return (w == 0 && c == n) ? 1 : 0;
  }
}

class FixPage extends StatefulWidget {
  final VoidCallback done;
  const FixPage({super.key, required this.done});
  @override
  State<FixPage> createState() => _FixState();
}

class _FixState extends State<FixPage> {
  List<Map> ex = [];
  Map? e;
  String? ver;
  String mode = 'strict';
  final nm = TextEditingController();
  Uint8List? img;
  Uint8List? nameCrop;
  bool qrOk = false;
  bool busy = false;
  String? msg;
  Set<String> a = {};

  @override
  void initState() {
    super.initState();
    DB.db.query('exams').then((r) => setState(() => ex = r));
  }

  Map? get v => (e == null || ver == null) ? null : vs(e!)!.firstWhere((x) => x['l'] == ver, orElse: () => null);

  Future<void> pick(ImageSource s) async {
    final f = await ImagePicker().pickImage(source: s, imageQuality: 90, maxWidth: 2800);
    if (f == null) return;
    // Recharge la liste des examens (au cas où un examen vient d'être créé)
    ex = await DB.db.query('exams');
    setState(() {
      busy = true;
      msg = null;
      nameCrop = null;
    });
    try {
      final raw0 = await f.readAsBytes();
      var src = im.decodeImage(raw0)!;
      src = im.bakeOrientation(src);
      final tmp = File('${Directory.systemTemp.path}/scan_src.jpg')..writeAsBytesSync(im.encodeJpg(src, quality: 92));

      // 1) Lecture du QR code
      final sc = BarcodeScanner(formats: [BarcodeFormat.qrCode]);
      final codes = await sc.processImage(InputImage.fromFilePath(tmp.path));
      await sc.close();
      Barcode? code;
      for (final x in codes) {
        if ((x.rawValue ?? '').contains('|') && x.cornerPoints.length >= 4) {
          code = x;
          break;
        }
      }
      if (code == null) {
        setState(() {
          img = raw0;
          qrOk = false;
          msg = 'Aucun QR lisible : rapproche-toi, évite les reflets, cadre toute la feuille.';
        });
        return;
      }
      final pp = code.rawValue!.split('|');
      // Accepte aussi l'ancien format "QCM1" : on garde seulement les chiffres
      final idStr = pp[0].replaceAll(RegExp(r'[^0-9]'), '');
      final m = ex.where((x) => x['id'].toString() == idStr);
      if (m.isEmpty) {
        // Pas bloquant : correction manuelle (choisis l'examen et la version ci-dessus)
        setState(() {
          img = raw0;
          qrOk = false;
          msg = "QR lu (${pp[0]}) mais examen introuvable. "
              "Choisis l'examen et la version ci-dessus, puis coche les cases à la main.";
        });
        return;
      }
      final ee = m.first;
      final vv = vs(ee)!.firstWhere((x) => x['l'] == (pp.length > 1 ? pp[1] : 'A'), orElse: () => null);
      if (vv == null) {
        setState(() {
          e = ee;
          ver = null;
          img = raw0;
          qrOk = false;
          msg = 'Version introuvable : choisis-la ci-dessus, puis coche les cases à la main.';
        });
        return;
      }
      final oldFormat = !RegExp(r'^[0-9]+$').hasMatch(pp[0]);

      // 2) Redressement de la feuille + lecture des cases
      final corners = bestCorners(src, List<Point<int>>.from(code.cornerPoints), vv);
      final sheetImg = warpSheet(src, corners, Lay.scale);
      final marks = readMarks(sheetImg, vv);

      // 3) Nom : découpe de la ligne "Nom et prénom" puis OCR
      const k = Lay.scale;
      final crop = im.copyCrop(sheetImg, x: (72 * k).round(), y: (46 * k).round(), width: (160 * k).round(), height: (24 * k).round());
      final cropBytes = Uint8List.fromList(im.encodeJpg(crop, quality: 90));
      String name = '';
      try {
        final cf = File('${Directory.systemTemp.path}/scan_name.jpg')..writeAsBytesSync(cropBytes);
        final rec = TextRecognizer(script: TextRecognitionScript.latin);
        final res = await rec.processImage(InputImage.fromFilePath(cf.path));
        await rec.close();
        name = res.text.replaceAll(RegExp(r'[_:\n]+'), ' ').trim();
      } catch (_) {}

      setState(() {
        e = ee;
        ver = vv['l'] as String;
        mode = ee['mode'] ?? 'strict';
        a = marks;
        qrOk = true;
        img = Uint8List.fromList(im.encodeJpg(sheetImg, quality: 85)); // photo redressée
        nameCrop = cropBytes;
        if (name.isNotEmpty) nm.text = name;
        msg = oldFormat
            ? "Ancien format de QR : vérifie que l'examen « ${ee['title']} » est le bon et contrôle les cases."
            : null;
      });
    } catch (err) {
      setState(() => msg = 'Erreur de scan : $err');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    final vv = v;
    if (e == null || vv == null) return;
    final q = qs(e!), order = vv['order'] as List, oo = vv['oo'] as List;
    double t = 0;
    for (var i = 0; i < order.length; i++) {
      final s = <int>[
        for (var j = 0; j < (oo[i] as List).length; j++)
          if (a.contains('${i}_$j')) oo[i][j] as int
      ];
      t += pts(q[order[i]]['ok'], s, mode);
    }
    t = (t * 100).round() / 100;
    await DB.db.insert('results', {
      'examId': e!['id'],
      'exam': e!['title'],
      'ver': ver,
      'mode': mode,
      'name': nm.text.trim().isEmpty ? '(sans nom)' : nm.text.trim(),
      'date': DateTime.now().millisecondsSinceEpoch,
      'score': t,
      'total': q.length,
      'photo': img,
    });
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Note'),
        content: Text('$t / ${q.length}', style: const TextStyle(fontSize: 32)),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
      ),
    );
    widget.done();
  }

  @override
  Widget build(BuildContext c) {
    final vv = v;
    return Scaffold(
      appBar: gradAppBar('Corriger une copie'),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        DropdownButton<int>(
          isExpanded: true,
          hint: const Text("Choisir l'examen"),
          value: e?['id'] as int?,
          items: ex.map((x) => DropdownMenuItem(value: x['id'] as int, child: Text(x['title']))).toList(),
          onChanged: (id) => setState(() {
            e = ex.firstWhere((x) => x['id'] == id);
            ver = null;
            mode = e!['mode'] ?? 'strict';
            a = {};
          }),
        ),
        if (e != null)
          DropdownButton<String>(
            isExpanded: true,
            hint: const Text('Choisir la version'),
            value: ver,
            items: vs(e!)!.map((x) => DropdownMenuItem(value: x['l'] as String, child: Text('Version ${x['l']}'))).toList(),
            onChanged: (s) => setState(() {
              ver = s;
              a = {};
            }),
          ),
        DropdownButton<String>(
          isExpanded: true,
          value: mode,
          items: modes.entries.map((x) => DropdownMenuItem(value: x.key, child: Text(x.value))).toList(),
          onChanged: (s) => setState(() => mode = s!),
        ),
        TextField(controller: nm, decoration: const InputDecoration(labelText: 'Nom et prénom')),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: FilledButton.icon(onPressed: busy ? null : () => pick(ImageSource.camera), icon: const Icon(Icons.photo_camera), label: const Text('Photo'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton.icon(onPressed: busy ? null : () => pick(ImageSource.gallery), icon: const Icon(Icons.image), label: const Text('Galerie'))),
        ]),
        if (busy) const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator()),
        if (msg != null) Padding(padding: const EdgeInsets.all(8), child: Text(msg!, style: const TextStyle(color: Colors.red))),
        if (nameCrop != null) Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Image.memory(nameCrop!)),
        if (img != null) ...[
          Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Image.memory(img!)),
          Text(qrOk ? 'QR détecté : version $ver' : 'QR non détecté : choisis la version.'),
          const Text('Vérifie les cases ci-dessous, corrige si besoin.'),
        ],
        if (vv != null) ...[
          const Divider(),
          for (var i = 0; i < (vv['oo'] as List).length; i++)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                SizedBox(width: 44, child: Text('Q${i + 1}')),
                for (var j = 0; j < (vv['oo'][i] as List).length; j++)
                  Column(children: [
                    Text(L(j)),
                    Checkbox(
                      value: a.contains('${i}_$j'),
                      onChanged: (x) => setState(() => x! ? a.add('${i}_$j') : a.remove('${i}_$j')),
                    ),
                  ]),
              ]),
            ),
          const SizedBox(height: 12),
          FilledButton(onPressed: save, child: const Text('Corriger et enregistrer')),
        ],
      ]),
    );
  }
}