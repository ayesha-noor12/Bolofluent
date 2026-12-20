/// CEFR bands used by Bolo Fluent, from lowest to highest.
const List<String> cefrBands = ['A1', 'A2', 'B1', 'B2', 'C1'];

/// Position of a band in [cefrBands] (unknown → 0 = A1).
int cefrIndex(String band) {
  final index = cefrBands.indexOf(band);
  return index < 0 ? 0 : index;
}

/// What a learner at this band can do, in one friendly sentence.
String cefrMeaning(String band) => switch (band) {
      'A1' => 'Beginner: you understand everyday words and very simple sentences.',
      'A2' => 'Elementary: you can handle simple, routine conversations about familiar things.',
      'B1' => 'Intermediate: you can talk about work, study and travel, and explain your opinion.',
      'B2' => 'Upper intermediate: you speak fluently with native speakers and follow complex ideas.',
      _ => 'Advanced: you use English flexibly and precisely, even on demanding topics.',
    };
