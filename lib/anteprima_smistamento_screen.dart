import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'models/articolo_carico.dart';
import 'models/ordine.dart';
import 'viewmodels/ordine_view_model.dart';

class AnteprimaSmistamentoScreen extends StatefulWidget {
  final List<ArticoloCarico> listaArticoli;

  const AnteprimaSmistamentoScreen({super.key, required this.listaArticoli});

  @override
  State<AnteprimaSmistamentoScreen> createState() => _AnteprimaSmistamentoScreenState();
}

class _AnteprimaSmistamentoScreenState extends State<AnteprimaSmistamentoScreen> {
  bool _isCalcolando = true;
  List<Ordine> _ordiniEvasi = [];
  List<Ordine> _ordiniInAttesa = [];

  @override
  void initState() {
    super.initState();
    // Avvia il calcolo massivo appena si apre la schermata
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _calcolaSmistamento();
    });
  }

  Future<void> _calcolaSmistamento() async {
    final viewModel = Provider.of<OrdineViewModel>(context, listen: false);

    // Chiama la simulazione massiva passando gli articoli del camion
    await viewModel.simulaCaricoMassivo(widget.listaArticoli, (evasi, inAttesa) {
      setState(() {
        _ordiniEvasi = evasi;
        _ordiniInAttesa = inAttesa;
        _isCalcolando = false;
      });
    });
  }

  Future<void> _confermaAssegnazione() async {
    if (_ordiniEvasi.isNotEmpty) {
      final viewModel = Provider.of<OrdineViewModel>(context, listen: false);

      // Aggiorna Firebase in Batch (Blocchi da 500)
      await viewModel.applicaAssegnazione(_ordiniEvasi);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('✅ Cloud Aggiornato!\n${_ordiniEvasi.length} ordini segnati come ARRIVATI.'),
              backgroundColor: Colors.green
          ),
        );

        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nessun ordine aggiornato. La merce va tutta sugli scaffali liberi.')),
      );
      Navigator.pop(context);
    }
  }

  Widget _buildOrdineItem(Ordine ordine, bool isEvaso) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: ListTile(
        leading: Icon(
          isEvaso ? Icons.check_circle : Icons.warning_rounded,
          color: isEvaso ? Colors.green : Colors.orange,
        ),
        title: Text("Articolo: ${ordine.codiceArticolo}", style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text("Quantità: ${ordine.quantita}"),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Anteprima Smistamento', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1976D2),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isCalcolando
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text("Calcolo assegnazioni sul Cloud in corso...", style: TextStyle(color: Colors.grey)),
          ],
        ),
      )
          : Column(
        children: [
          // RIQUADRO INFO IN ALTO
          Container(
            padding: const EdgeInsets.all(20),
            width: double.infinity,
            color: Colors.blue.shade50,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("In elaborazione: ${widget.listaArticoli.length} articoli dal camion", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                Text("Assegnazioni trovate: ${_ordiniEvasi.length} ordini pronti per il ritiro.", style: const TextStyle(color: Color(0xFF5F6368))),
              ],
            ),
          ),

          // LISTE DEGLI ORDINI
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                if (_ordiniEvasi.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Text("✅ ORDINI DA EVADERE", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 16)),
                  ),
                  ..._ordiniEvasi.map((o) => _buildOrdineItem(o, true)),
                  const SizedBox(height: 16),
                ],
                if (_ordiniInAttesa.isNotEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Text("⏳ ORDINI ANCORA IN ATTESA", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange, fontSize: 16)),
                  ),
                  ..._ordiniInAttesa.map((o) => _buildOrdineItem(o, false)),
                ],
                if (_ordiniEvasi.isEmpty && _ordiniInAttesa.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32.0),
                    child: Center(
                      child: Text("Nessun ordine in attesa corrispondente alla merce arrivata.", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 16)),
                    ),
                  )
              ],
            ),
          ),


          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              height: 65,
              child: ElevatedButton(
                onPressed: _confermaAssegnazione,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1976D2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text("CONFERMA ASSEGNAZIONE", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
          )
        ],
      ),
    );
  }
}