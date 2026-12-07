import 'package:flutter/material.dart';

void main() => runApp(const SurveillanceApp());

class SurveillanceApp extends StatelessWidget {
  const SurveillanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Surveillance SaaS',
      home: Scaffold(
        appBar: AppBar(title: const Text('Surveillance SaaS')),
        body: const Center(child: Text('TODO: alerts + feedback')),
      ),
    );
  }
}
