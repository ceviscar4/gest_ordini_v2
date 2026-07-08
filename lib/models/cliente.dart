class Cliente {
  String id;
  String nomeCompleto;
  String telefono;
  String statoContatto;
  int dataInserimento;

  Cliente({
    this.id = '',
    this.nomeCompleto = '',
    this.telefono = '',
    this.statoContatto = 'DA CONTATTARE',
    this.dataInserimento = 0,
  });

  // Converte il documento di Firebase in un oggetto Dart
  factory Cliente.fromMap(Map<String, dynamic> data, String documentId) {
    return Cliente(
      id: documentId,
      nomeCompleto: data['nome_completo'] ?? '',
      telefono: data['telefono'] ?? '',
      statoContatto: data['stato_contatto'] ?? 'DA CONTATTARE',
      dataInserimento: data['data_inserimento'] ?? 0,
    );
  }

  // Prepara i dati per essere salvati su Firebase
  Map<String, dynamic> toMap() {
    return {
      'nome_completo': nomeCompleto,
      'telefono': telefono,
      'stato_contatto': statoContatto,
      'data_inserimento': dataInserimento,
    };
  }
}