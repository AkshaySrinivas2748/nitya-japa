import 'package:material_ui/material_ui.dart';

class MantraInputs extends StatelessWidget {
  final TextEditingController enController;
  final TextEditingController hiController;
  final TextEditingController knController;

  const MantraInputs({
    super.key,
    required this.enController,
    required this.hiController,
    required this.knController,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: enController,
          decoration: const InputDecoration(
            labelText: 'Mantra (English)',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
        const SizedBox(height: 10),
        TextField(
          controller: hiController,
          decoration: const InputDecoration(
            labelText: 'Mantra (हिन्दी)',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
        const SizedBox(height: 10),
        TextField(
          controller: knController,
          decoration: const InputDecoration(
            labelText: 'Mantra (ಕನ್ನಡ)',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
      ],
    );
  }
}
