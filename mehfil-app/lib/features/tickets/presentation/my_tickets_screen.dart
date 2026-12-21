import 'package:material_ui/material_ui.dart';

class MyTicketsScreen extends StatelessWidget {
  const MyTicketsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Tickets')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'My Tickets — QR passes & booking history coming in Phase 4.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
