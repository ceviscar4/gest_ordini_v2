import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'models/articolo_carico.dart';
import 'anteprima_smistamento_screen.dart';


class CaricoMagazzinoScreen extends StatefulWidget {
  const CaricoMagazzinoScreen({super.key});

  @override
  State<CaricoMagazzinoScreen> createState() => _CaricoMagazzinoScreenState();
}

class _CaricoMagazzinoScreenState extends State<CaricoMagazzinoScreen> {
  String _messaggioRiepilogo = "Nessun file selezionato.\n\nScarica l'ultimo file dal Cloud o scegline uno dal tuo dispositivo.";
  bool _isAvviaAbilitato = false;
  bool _isUploadVisibile = false;
  bool _isLoading = false;

  List<ArticoloCarico> _listaArticoliCarico = [];
  File? _fileLocale;
  bool _isFileDalTelefono = false;

  // 1. SCARICA DAL CLOUD
  Future<void> _scaricaDaFirebase() async {
    setState(() {
      _messaggioRiepilogo = "☁️ Connessione al Cloud...\nDownload del file in corso...";
      _isAvviaAbilitato = false;
      _isUploadVisibile = false;
      _isLoading = true;
    });

    try {
      final storageRef = FirebaseStorage.instance.ref().child("carico_magazzino_recente.xlsx");


      final tempDir = Directory.systemTemp;
      final tempFile = File('${tempDir.path}/carico_temp.xlsx');

      await storageRef.writeToFile(tempFile);

      _isFileDalTelefono = false;
      _fileLocale = tempFile;

      setState(() => _messaggioRiepilogo = "✅ Download completato!\nLettura dati in corso...");

      await _leggiFileExcel(tempFile.readAsBytesSync());
    } catch (e) {
      setState(() {
        _messaggioRiepilogo = "❌ Nessun file trovato sul Cloud.\nSeleziona un file dal telefono e clicca su 'Condividi file sul Cloud' per crearne uno!\n\nDettaglio: $e";
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // selezione file dal telefono
  Future<void> _selezionaFileExcel() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xls', 'xlsx'],
    );

    if (result != null && result.files.single.path != null) {
      File file = File(result.files.single.path!);
      _isFileDalTelefono = true;
      _fileLocale = file;

      setState(() => _isLoading = true);
      await _leggiFileExcel(file.readAsBytesSync());
      setState(() => _isLoading = false);
    }
  }

  // 3. CARICA SUL CLOUD
  Future<void> _caricaSuFirebase() async {
    if (_fileLocale == null) return;

    setState(() {
      _messaggioRiepilogo = "⬆️ Caricamento del file sul Cloud in corso...\nAttendere prego.";
      _isUploadVisibile = false;
      _isAvviaAbilitato = false;
      _isLoading = true;
    });

    try {
      final storageRef = FirebaseStorage.instance.ref().child("carico_magazzino_recente.xlsx");
      await storageRef.putFile(_fileLocale!);

      setState(() {
        _messaggioRiepilogo = "🎉 SUCCESSO!\nIl file è stato caricato sul Cloud.\nOra è disponibile per i colleghi!";
        _isUploadVisibile = true;
        _isAvviaAbilitato = true;
      });
    } catch (e) {
      setState(() {
        _messaggioRiepilogo = "❌ Errore durante l'upload.\n\nDettaglio: $e";
        _isUploadVisibile = true;
        _isAvviaAbilitato = true;
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // LETTURA ED ESTRAZIONE DATI EXCEL
  Future<void> _leggiFileExcel(List<int> bytes) async {
    try {

      await Future.delayed(const Duration(milliseconds: 100));
      var excel = Excel.decodeBytes(bytes);
      var sheet = excel.tables[excel.tables.keys.first]; // Prende il primo foglio

      if (sheet == null) throw Exception("Il file Excel è vuoto o non valido.");

      Map<String, int> mappaArticoli = {};

      //lettura colonne excel
      for (int i = 1; i < sheet.maxRows; i++) {
        var row = sheet.row(i);
        if (row.length < 12) continue;

        // verifica codice
        var cellaCodice = row[5];
        String codice = cellaCodice?.value?.toString().trim() ?? '';

        if (codice.isEmpty) continue;

        // verifica quantità
        var cellaQuantita = row[11];
        int quantita = 0;
        if (cellaQuantita?.value != null) {
          // parsing sia come int che double convertito
          quantita = double.tryParse(cellaQuantita!.value.toString())?.toInt() ?? 0;
        }

        if (quantita > 0) {
          mappaArticoli[codice] = (mappaArticoli[codice] ?? 0) + quantita;
        }
      }


      _listaArticoliCarico.clear();
      mappaArticoli.forEach((cod, qta) {
        _listaArticoliCarico.add(ArticoloCarico(codice: cod, quantita: qta));
      });

      if (_listaArticoliCarico.isNotEmpty) {
        int totalePezzi = _listaArticoliCarico.fold(0, (sum, item) => sum + item.quantita);
        setState(() {
          _messaggioRiepilogo = "✅ ELABORAZIONE COMPLETATA!\n\n📦 Articoli Differenti Trovati: ${_listaArticoliCarico.length}\n🔢 Totale Pezzi nel Camion: $totalePezzi";
          _isAvviaAbilitato = true;
          _isUploadVisibile = _isFileDalTelefono;
        });
      } else {
        setState(() {
          _messaggioRiepilogo = "❌ Errore: Il file non contiene dati validi. Controlla che le colonne siano corrette.";
          _isAvviaAbilitato = false;
          _isUploadVisibile = false;
        });
      }
    } catch (e) {
      setState(() {
        _messaggioRiepilogo = "❌ Errore lettura File (Assicurati che sia il file corretto):\n$e";
        _isAvviaAbilitato = false;
        _isUploadVisibile = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Gestione File Magazzino', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1976D2),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // PULSANTE SCARICA
            SizedBox(
              height: 65,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _scaricaDaFirebase,
                icon: const Icon(Icons.cloud_download, color: Colors.white),
                label: const Text("1. Scarica Excel dal Cloud", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // PULSANTE SELEZIONA
            SizedBox(
              height: 65,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _selezionaFileExcel,
                icon: const Icon(Icons.folder, color: Colors.white),
                label: const Text("2. Scegli Excel dal Telefono", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF217346), // Verde Excel
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // PULSANTE UPLOAD
            if (_isUploadVisibile)
              SizedBox(
                height: 65,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _caricaSuFirebase,
                  icon: const Icon(Icons.cloud_upload, color: Colors.white),
                  label: const Text("3. Condividi file sul Cloud", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),

            const SizedBox(height: 24),

            // RIEPILOGO DATI
            Expanded(
              child: Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Center(
                    child: _isLoading
                        ? const CircularProgressIndicator()
                        : Text(
                      _messaggioRiepilogo,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16, color: Color(0xFF5F6368)),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),


            SizedBox(
              height: 65,
              child: ElevatedButton(
                onPressed: _isAvviaAbilitato
                    ? () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AnteprimaSmistamentoScreen(listaArticoli: _listaArticoliCarico),
                    ),
                  );

                }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1976D2),
                  disabledBackgroundColor: Colors.grey,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text(
                    "VEDI ANTEPRIMA SMISTAMENTO",
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)
                ),

              ),
            ),
          ],
        ),
      ),
    );
  }
}