import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'login_screen.dart';
import 'viewmodels/cliente_view_model.dart';
import 'viewmodels/ordine_view_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint("Errore inizializzazione Firebase: $e");
  }

  runApp(const GestOrdiniApp());
}

class GestOrdiniApp extends StatelessWidget {
  const GestOrdiniApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ClienteViewModel()),
        ChangeNotifierProvider(create: (_) => OrdineViewModel()),
      ],
      child: MaterialApp(
        title: 'GestOrdini',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          primaryColor: const Color(0xFF1976D2),
          scaffoldBackgroundColor: const Color(0xFFF8F9FA),
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1976D2)),
          useMaterial3: true,
        ),
        home: const LoginScreen(),
      ),
    );
  }
}