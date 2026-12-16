import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_text.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/cue_card.dart';
import '../../../data/models/person.dart';

/// A centred card with a big avatar, a title and one more line of content.
class PersonHeroCard extends StatelessWidget {
  const PersonHeroCard({
    required this.person,
    required this.title,
    required this.child,
    super.key,
  });

  final Person person;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CueCard(
      padding: const EdgeInsets.all(20),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Avatar.person(person, size: 72),
            const SizedBox(height: 8),
            Semantics(header: true, child: Text(title, style: AppText.title)),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}
