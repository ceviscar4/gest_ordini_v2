class Ordine {
  String id;
  String clienteId;
  String codiceArticolo;
  String numeroScontrino;
  int quantita;
  String statoLogistico;
  int dataOrdine;

  Ordine({
    this.id = '',
    this.clienteId = '',
    this.codiceArticolo = '',
    this.numeroScontrino = '',
    this.quantita = 0,
    this.statoLogistico = 'ORDINATO',
    this.dataOrdine = 0,
  });

  factory Ordine.fromMap(Map<String, dynamic> data, String documentId) {
    return Ordine(
      id: documentId,
      clienteId: data['cliente_id'] ?? '',
      codiceArticolo: data['codice_articolo'] ?? '',
      numeroScontrino: data['numero_scontrino'] ?? '',
      quantita: data['quantita'] ?? 0,
      statoLogistico: data['stato_logistico'] ?? 'ORDINATO',
      dataOrdine: data['data_ordine'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'cliente_id': clienteId,
      'codice_articolo': codiceArticolo,
      'numero_scontrino': numeroScontrino,
      'quantita': quantita,
      'stato_logistico': statoLogistico,
      'data_ordine': dataOrdine,
    };
  }
}