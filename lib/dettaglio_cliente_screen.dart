import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'models/cliente.dart';
import 'models/ordine.dart';
import 'viewmodels/cliente_view_model.dart';
import 'viewmodels/ordine_view_model.dart';

class DettaglioClienteScreen extends StatelessWidget {
  final Cliente cliente;

  const DettaglioClienteScreen({super.key, required this.cliente});

  // Mostra il popup per aggiungere o modificare un prodotto/ordine
  void _mostraDialogOrdine(BuildContext context, [Ordine? ordineEsistente]) {
    final codiceController = TextEditingController(text: ordineEsistente?.codiceArticolo ?? '');
    final quantitaController = TextEditingController(text: ordineEsistente?.quantita.toString() ?? '');
    final scontrinoController = TextEditingController(text: ordineEsistente?.numeroScontrino ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(ordineEsistente == null ? "📦 Nuovo Prodotto" : "✏️ Modifica Prodotto"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codiceController,
              decoration: const InputDecoration(labelText: "Codice Articolo", hintText: "Es. A123"),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: quantitaController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Quantità", hintText: "Solo numeri"),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: scontrinoController,
              decoration: const InputDecoration(labelText: "Numero Scontrino", hintText: "Es. 12345 (Opzionale)"),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Annulla")),
          ElevatedButton(
            onPressed: () {
              final codice = codiceController.text.trim();
              final quantita = int.tryParse(quantitaController.text.trim()) ?? 0;
              final scontrino = scontrinoController.text.trim();

              if (codice.isNotEmpty && quantita > 0) {
                final viewModel = Provider.of<OrdineViewModel>(context, listen: false);

                final nuovoOrdine = Ordine(
                  id: ordineEsistente?.id ?? '',
                  clienteId: cliente.id,
                  codiceArticolo: codice,
                  numeroScontrino: scontrino,
                  quantita: quantita,
                  dataOrdine: ordineEsistente?.dataOrdine ?? DateTime.now().millisecondsSinceEpoch,
                  statoLogistico: ordineEsistente?.statoLogistico ?? 'ORDINATO',
                );

                viewModel.inserisciOrdine(nuovoOrdine);
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Inserisci un codice e una quantità validi!'), backgroundColor: Colors.orange),
                );
              }
            },
            child: const Text("Salva"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // chiamata cliente viewmodel per stato
    final viewModelCliente = Provider.of<ClienteViewModel>(context);

    // Cerchiamo il cliente aggiornato nella lista del ViewModel
    final clienteCorrente = viewModelCliente.clienti.firstWhere(
          (c) => c.id == cliente.id,
      orElse: () => cliente,
    );

    final data = DateTime.fromMillisecondsSinceEpoch(clienteCorrente.dataInserimento);
    String dataFormattata = "${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year} ${data.hour.toString().padLeft(2, '0')}:${data.minute.toString().padLeft(2, '0')}";

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(clienteCorrente.nomeCompleto, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1976D2),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Scheda Info Cliente
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _buildInfoRow(Icons.badge, "ID Cliente", clienteCorrente.id),
                    const Divider(),
                    _buildInfoRow(Icons.phone, "Telefono", clienteCorrente.telefono),
                    const Divider(),
                    _buildInfoRow(Icons.calendar_today, "Data Inserimento", dataFormattata),
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Stato Contatto", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),

                // Selezione Stato
                Wrap(
                  spacing: 8,
                  children: [
                    _buildStatoChip(context, viewModelCliente, clienteCorrente, "DA CONTATTARE", Colors.blue),
                    _buildStatoChip(context, viewModelCliente, clienteCorrente, "IN ATTESA", Colors.orange),
                    _buildStatoChip(context, viewModelCliente, clienteCorrente, "ACQUISITO", Colors.green),
                  ],
                ),

                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),

                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Ordini del Cliente", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Icon(Icons.shopping_cart, color: Colors.grey),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),

          // Sezione Ordini
          Expanded(
            child: StreamBuilder<List<Ordine>>(
              stream: Provider.of<OrdineViewModel>(context, listen: false).getOrdiniDiCliente(clienteCorrente.id),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text("Errore: ${snapshot.error}"));
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.assignment_late_outlined, size: 64, color: Colors.grey),
                        SizedBox(height: 8),
                        Text("Nessun ordine presente.", style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  );
                }

                final ordini = snapshot.data!;

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: ordini.length,
                  itemBuilder: (context, index) {
                    final ordine = ordini[index];
                    final isArrivato = ordine.statoLogistico == 'ARRIVATO';

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      elevation: 1,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      child: ListTile(
                        title: Text("Articolo: ${ordine.codiceArticolo}", style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text("Quantità: ${ordine.quantita}"),
                            if (ordine.numeroScontrino.isNotEmpty)
                              Text("Scontrino: ${ordine.numeroScontrino}", style: const TextStyle(color: Colors.grey)),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              ordine.statoLogistico,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isArrivato ? Colors.green : Colors.orange,
                              ),
                            ),
                            PopupMenuButton<int>(
                              icon: const Icon(Icons.more_vert),
                              onSelected: (valore) {
                                final viewModel = Provider.of<OrdineViewModel>(context, listen: false);
                                if (valore == 1) {
                                  viewModel.aggiornaStato(ordine.id, isArrivato ? 'ORDINATO' : 'ARRIVATO');
                                } else if (valore == 2) {
                                  _mostraDialogOrdine(context, ordine);
                                } else if (valore == 3) {
                                  viewModel.eliminaOrdine(ordine);
                                }
                              },
                              itemBuilder: (context) => [
                                PopupMenuItem(
                                    value: 1,
                                    child: Text(isArrivato ? '📦 Segna come Ordinato' : '✅ Segna come Arrivato')
                                ),
                                const PopupMenuItem(value: 2, child: Text('✏️ Modifica')),
                                const PopupMenuItem(value: 3, child: Text('🗑️ Elimina', style: TextStyle(color: Colors.red))),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      // Il bottone ora apre la finestra per il Nuovo Ordine!
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _mostraDialogOrdine(context),
        label: const Text("Nuovo Ordine", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        icon: const Icon(Icons.add_shopping_cart, color: Colors.white),
        backgroundColor: const Color(0xFF1976D2),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF1976D2)),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatoChip(BuildContext context, ClienteViewModel viewModel, Cliente cliente, String stato, Color colore) {
    bool selezionato = cliente.statoContatto == stato;

    return ChoiceChip(
      label: Text(
          stato,
          style: TextStyle(
              color: selezionato ? colore : Colors.black87,
              fontWeight: selezionato ? FontWeight.bold : FontWeight.normal
          )
      ),
      selected: selezionato,
      selectedColor: colore.withOpacity(0.2),
      backgroundColor: Colors.grey.shade200,
      showCheckmark: false, // Rimuove la spunta di default per un design più pulito
      onSelected: (bool selected) {
        if (selected) {
          viewModel.aggiornaStato(cliente.id, stato);
        }
      },
    );
  }
}