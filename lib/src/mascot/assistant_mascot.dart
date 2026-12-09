
import '../assistant/assistant_model.dart';
import '../assistant/assistant_panel.dart';
import 'mascot_mood.dart';
import 'neo_mascot.dart';

/// The mascot's face for an assistant mood.
MascotMood mascotMoodOf(NeoAssistantMood mood) => switch (mood) {
  NeoAssistantMood.idle || NeoAssistantMood.look => MascotMood.idle,
  NeoAssistantMood.thinking => MascotMood.thinking,
  NeoAssistantMood.waiting => MascotMood.waiting,
  NeoAssistantMood.done => MascotMood.done,
  NeoAssistantMood.blocked => MascotMood.blocked,
};

/// A [NeoAssistantHost.avatarBuilder] drawing the NeoLabs mascot, the
/// assistant's face in every app; [product] names it for screen readers.
NeoAssistantAvatarBuilder neoMascotAvatar({String product = 'NeoLabs'}) =>
    (context, mood, size, {bool animate = true}) => NeoMascot(
      mood: mascotMoodOf(mood),
      size: size,
      animate: animate,
      product: product,
    );
