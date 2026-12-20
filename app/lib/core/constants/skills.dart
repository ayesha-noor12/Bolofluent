import 'package:flutter/material.dart';

/// The five skills used everywhere in Bolo Fluent (UI_SPEC §6): placement, progress, home, plans.
enum Skill {
  vocabulary('Vocabulary', Icons.menu_book_rounded),
  grammar('Grammar', Icons.rule_rounded),
  writing('Writing', Icons.edit_note_rounded),
  speaking('Speaking', Icons.record_voice_over_rounded),
  pronunciation('Pronunciation', Icons.graphic_eq_rounded);

  const Skill(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// The 3 skills shown in every radar chart and skill list (grammar folds into Writing,
/// pronunciation into Speaking), in display order.
const List<Skill> displaySkills = [Skill.vocabulary, Skill.writing, Skill.speaking];

extension SkillDisplayGroup on Skill {
  /// Which of the 3 [displaySkills] this skill's score counts toward.
  Skill get displaySkill => switch (this) {
        Skill.grammar => Skill.writing,
        Skill.pronunciation => Skill.speaking,
        _ => this,
      };
}
