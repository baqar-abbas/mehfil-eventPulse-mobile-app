import 'package:material_ui/material_ui.dart';

class CreateEventScreen extends StatelessWidget {
  const CreateEventScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Event')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Create Event Form — Banner upload & Pay-at-Venue settings coming in Phase 2.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
