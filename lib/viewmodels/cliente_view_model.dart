import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/cliente.dart';

class ClienteViewModel extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  List<Cliente> _clienti = [];
  List<Cliente> get clienti => _clienti;

  ClienteViewModel() {
    _ascoltaClienti();
  }

  // LETTURA IN TEMPO REALE
  void _ascoltaClienti() {
    _db.collection('clienti')
        .orderBy('data_inserimento', descending: true)
        .snapshots()
        .listen((snapshot) {
      _clienti = snapshot.docs.map((doc) {
        return Cliente.fromMap(doc.data(), doc.id);
      }).toList();
      notifyListeners(); // Avvisa l'interfaccia di aggiornarsi
    });
  }

  // RICERCA IN TEMPO REALE
  void cercaCliente(String testo) {
    if (testo.isEmpty) {
      _ascoltaClienti(); // Torna alla lista completa
      return;
    }

    _db.collection('clienti').snapshots().listen((snapshot) {
      _clienti = snapshot.docs.map((doc) => Cliente.fromMap(doc.data(), doc.id))
          .where((cliente) => cliente.nomeCompleto.toLowerCase().contains(testo.toLowerCase()))
          .toList();
      notifyListeners();
    });
  }

  // ID INCREMENTALE E SALVATAGGIO TRANSAZIONALE
  Future<void> inserisciCliente(Cliente cliente) async {
    if (cliente.id.isEmpty) {
      // Nuovo Cliente: Calcola l'ID +1 con Transazione
      final contatoriRef = _db.collection('impostazioni').doc('contatore_clienti');

      await _db.runTransaction((transaction) async {
        final snapshot = await transaction.get(contatoriRef);

        int ultimoId = 0;
        if (snapshot.exists && snapshot.data() != null) {
          ultimoId = snapshot.data()!['ultimo_valore'] ?? 0;
        }

        int nuovoId = ultimoId + 1;

        // Salva il nuovo contatore
        transaction.set(contatoriRef, {'ultimo_valore': nuovoId});

        // Salva il nuovo cliente
        final nuovoClienteRef = _db.collection('clienti').doc(nuovoId.toString());
        transaction.set(nuovoClienteRef, cliente.toMap());
      });
    } else {
      // Modifica Cliente Esistente
      await _db.collection('clienti').doc(cliente.id).set(cliente.toMap());
    }
  }

 
  Future<void> aggiornaStato(String clienteId, String nuovoStato) async {
    await _db.collection('clienti').doc(clienteId).update({'stato_contatto': nuovoStato});
  }

  // ELIMINAZIONE A CASCATA (Cliente + i suoi Ordini)
  Future<void> eliminaCliente(Cliente cliente) async {
    // 1. Elimina il cliente
    await _db.collection('clienti').doc(cliente.id).delete();

    // 2. Cerca ed elimina tutti gli ordini collegati
    final ordiniSnapshot = await _db.collection('ordini')
        .where('cliente_id', isEqualTo: cliente.id)
        .get();

    for (var doc in ordiniSnapshot.docs) {
      await doc.reference.delete();
    }
  }
}