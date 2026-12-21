import 'package:material_ui/material_ui.dart';

class OrganizerEventsScreen extends StatelessWidget {
  const OrganizerEventsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Events (Organizer)')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Organizer Dashboard — Event management & QR scanner coming in Phases 2 & 5.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
