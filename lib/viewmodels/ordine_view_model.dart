import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/ordine.dart';
import '../models/articolo_carico.dart';

class OrdineViewModel extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;


  Stream<List<Ordine>> getOrdiniDiCliente(String clienteId) {
    return _db
        .collection('ordini')
        .where('cliente_id', isEqualTo: clienteId)
        .snapshots()
        .map((snapshot) {
      final lista = snapshot.docs
          .map((doc) => Ordine.fromMap(doc.data(), doc.id))
          .toList();

      // Ordinamento locale dal più recente
      lista.sort((a, b) => b.dataOrdine.compareTo(a.dataOrdine));
      return lista;
    });
  }

  Future<void> inserisciOrdine(Ordine ordine) async {
    if (ordine.id.isEmpty) {
      final contatoriRef = _db.collection('impostazioni').doc('contatore_ordini');

      await _db.runTransaction((transaction) async {
        final snapshot = await transaction.get(contatoriRef);

        int ultimoId = 0;
        if (snapshot.exists && snapshot.data() != null) {
          ultimoId = snapshot.data()!['ultimo_valore'] ?? 0;
        }

        int nuovoId = ultimoId + 1;
        transaction.set(contatoriRef, {'ultimo_valore': nuovoId});

        final nuovoOrdineRef = _db.collection('ordini').doc(nuovoId.toString());
        transaction.set(nuovoOrdineRef, ordine.toMap());
      });
    } else {
      await _db.collection('ordini').doc(ordine.id).set(ordine.toMap());
    }
  }


  Future<void> eliminaOrdine(Ordine ordine) async {
    await _db.collection('ordini').doc(ordine.id).delete();
  }

  Future<void> aggiornaStato(String ordineId, String nuovoStato) async {
    await _db.collection('ordini').doc(ordineId).update({'stato_logistico': nuovoStato});
  }


  Future<void> simulaCaricoMassivo(
      List<ArticoloCarico> articoliArrivati,
      Function(List<Ordine> evasi, List<Ordine> inAttesa) onCalcolato,
      ) async {
    final snapshot = await _db
        .collection('ordini')
        .where('stato_logistico', isEqualTo: 'ORDINATO')
        .get();

    List<Ordine> ordiniEvasi = [];
    List<Ordine> ordiniInAttesa = [];

    // Creiamo una mappa dell'inventario e un Set di codici arrivati
    Map<String, int> inventario = {
      for (var art in articoliArrivati) art.codice: art.quantita
    };
    Set<String> codiciArrivati = articoliArrivati.map((a) => a.codice).toSet();

    // Trasformiamo i documenti e ordiniamo per data (Il primo che ordina è il primo a ricevere)
    List<Ordine> tuttiGliOrdiniInCoda = snapshot.docs
        .map((doc) => Ordine.fromMap(doc.data(), doc.id))
        .toList();
    tuttiGliOrdiniInCoda.sort((a, b) => a.dataOrdine.compareTo(b.dataOrdine));

    // Smistamento logico
    for (var ordine in tuttiGliOrdiniInCoda) {
      if (codiciArrivati.contains(ordine.codiceArticolo)) {
        int qtaDisponibile = inventario[ordine.codiceArticolo] ?? 0;

        if (qtaDisponibile >= ordine.quantita) {
          inventario[ordine.codiceArticolo] = qtaDisponibile - ordine.quantita;
          ordiniEvasi.add(ordine);
        } else {
          ordiniInAttesa.add(ordine);
        }
      }
    }

    onCalcolato(ordiniEvasi, ordiniInAttesa);
  }


  Future<void> applicaAssegnazione(List<Ordine> ordiniDaEvadere) async {
    // Firebase Batch supporta un massimo di 500 operazioni alla volta
    for (var i = 0; i < ordiniDaEvadere.length; i += 500) {
      var fine = (i + 500 < ordiniDaEvadere.length) ? i + 500 : ordiniDaEvadere.length;
      var pacchetto = ordiniDaEvadere.sublist(i, fine);

      WriteBatch batch = _db.batch();

      for (var ordine in pacchetto) {
        var docRef = _db.collection('ordini').doc(ordine.id);
        batch.update(docRef, {'stato_logistico': 'ARRIVATO'});
      }

      await batch.commit();
    }
  }
}