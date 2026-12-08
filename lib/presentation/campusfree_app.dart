import 'package:flutter/material.dart';

class CampusFreeApp extends StatelessWidget {
  const CampusFreeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CampusFree',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176B58)),
      ),
      home: Scaffold(
        appBar: AppBar(title: const Text('CampusFree')),
        body: const SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: SizedBox(
                width: 480,
                child: Text(
                  'La creación de grupos y la carga de horarios '
                  'estarán disponibles en la siguiente etapa.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
