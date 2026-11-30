import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/placeholder_page.dart';

/// Card collection. Built in step 4.
class CardsScreen extends StatelessWidget {
  const CardsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const PlaceholderPage(title: 'My cards', message: 'Finish a chapter to find your first card.');
}
