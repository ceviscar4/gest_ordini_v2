import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'login_screen.dart';
import 'models/cliente.dart';
import 'viewmodels/cliente_view_model.dart';
import 'dettaglio_cliente_screen.dart';
import 'carico_magazzino_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  // funzione Logout
  void _esci(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  // Finestra di dialogo per Aggiungere o Modificare un Cliente
  void _mostraDialogCliente(BuildContext context, [Cliente? clienteEsistente]) {
    final nomeController = TextEditingController(text: clienteEsistente?.nomeCompleto ?? '');
    final telController = TextEditingController(text: clienteEsistente?.telefono ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(clienteEsistente == null ? "👤 Nuovo Cliente" : "✏️ Modifica Cliente"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nomeController,
              decoration: const InputDecoration(labelText: "Nome e Cognome", hintText: "Es. Mario Rossi"),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: telController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: "Numero di Telefono", hintText: "Es. 3331234567"),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Annulla")
          ),
          ElevatedButton(
            onPressed: () {
              if (nomeController.text.trim().isNotEmpty && telController.text.trim().isNotEmpty) {
                final viewModel = Provider.of<ClienteViewModel>(context, listen: false);

                final nuovoCliente = Cliente(
                  id: clienteEsistente?.id ?? '', // Se è vuoto, il ViewModel calcolerà il nuovo ID
                  nomeCompleto: nomeController.text.trim(),
                  telefono: telController.text.trim(),
                  dataInserimento: clienteEsistente?.dataInserimento ?? DateTime.now().millisecondsSinceEpoch,
                  statoContatto: clienteEsistente?.statoContatto ?? 'DA CONTATTARE',
                );

                viewModel.inserisciCliente(nuovoCliente);
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Compila tutti i campi!'), backgroundColor: Colors.orange),
                );
              }
            },
            child: const Text("Salva"),
          ),
        ],
      ),
    );
  }


  void _mostraDialogStato(BuildContext context, Cliente cliente) {

    final stati = ['DA CONTATTARE', 'IN ATTESA', 'ACQUISITO'];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("🔄 Cambia Stato"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: stati.map((stato) {
            return ListTile(
              title: Text(stato, style: const TextStyle(fontWeight: FontWeight.w500)),
              trailing: cliente.statoContatto == stato ? const Icon(Icons.check, color: Colors.green) : null,
              onTap: () {
                Provider.of<ClienteViewModel>(context, listen: false).aggiornaStato(cliente.id, stato);
                Navigator.pop(context);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('GestOrdini', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1976D2),
        iconTheme: const IconThemeData(color: Colors.white), // Colore icona menu (hamburger)
      ),

      // menu drawer
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Color(0xFF1976D2)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.inventory_2, color: Colors.white, size: 48),
                  SizedBox(height: 12),
                  Text('Menu GestOrdini', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.upload_file),
              title: const Text('Carico Magazzino'),
              onTap: () {
                Navigator.pop(context); // Chiude il drawer

                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CaricoMagazzinoScreen()),
                );
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.exit_to_app, color: Colors.red),
              title: const Text('Esci', style: TextStyle(color: Colors.red)),
              onTap: () => _esci(context),
            ),
          ],
        ),
      ),

      body: Column(
        children: [
          // BARRA DI RICERCA
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Material(
              elevation: 2,
              borderRadius: BorderRadius.circular(30),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Cerca cliente...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (testo) {
                  // Chiama la ricerca sul ViewModel
                  Provider.of<ClienteViewModel>(context, listen: false).cercaCliente(testo);
                },
              ),
            ),
          ),

          // LISTA DEI CLIENTI
          Expanded(
            child: Consumer<ClienteViewModel>(
              builder: (context, viewModel, child) {
                if (viewModel.clienti.isEmpty) {
                  return const Center(
                    child: Text('Nessun cliente trovato.', style: TextStyle(color: Colors.grey, fontSize: 16)),
                  );
                }

                return ListView.builder(
                  itemCount: viewModel.clienti.length,
                  itemBuilder: (context, index) {
                    final cliente = viewModel.clienti[index];

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFF1976D2),
                          child: Icon(Icons.person, color: Colors.white),
                        ),
                        title: Text(cliente.nomeCompleto, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text("📞 ${cliente.telefono}"),
                            Text("Stato: ${cliente.statoContatto}", style: const TextStyle(color: Color(0xFF1976D2), fontWeight: FontWeight.w500)),
                          ],
                        ),
                        onTap: () {
                          // <-- Naviga verso il Dettaglio passandogli il cliente
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => DettaglioClienteScreen(cliente: cliente),
                            ),
                          );
                        },
                        trailing: PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert),
                          onSelected: (valore) {
                            if (valore == 'MODIFICA') {
                              _mostraDialogCliente(context, cliente);
                            } else if (valore == 'ELIMINA') {
                              viewModel.eliminaCliente(cliente);
                            } else {
                              // Aggiorna lo stato
                              viewModel.aggiornaStato(cliente.id, valore);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(value: 'MODIFICA', child: Text('✏️ Modifica')),
                            const PopupMenuDivider(),
                            const PopupMenuItem(value: 'DA CONTATTARE', child: Text('🔵 Da Contattare')),
                            const PopupMenuItem(value: 'IN ATTESA', child: Text('🟡 In Attesa')),
                            const PopupMenuItem(value: 'ACQUISITO', child: Text('🟢 Acquisito')),
                            const PopupMenuDivider(),
                            const PopupMenuItem(value: 'ELIMINA', child: Text('🗑️ Elimina', style: TextStyle(color: Colors.red))),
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

      // PULSANTE AGGIUNGI (FAB)
      floatingActionButton: FloatingActionButton(
        onPressed: () => _mostraDialogCliente(context),
        backgroundColor: const Color(0xFF1976D2),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}