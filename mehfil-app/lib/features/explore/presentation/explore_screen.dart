import 'package:material_ui/material_ui.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Explore Events')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Explore Feed — Event discovery, search & filters coming in Phase 3.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
