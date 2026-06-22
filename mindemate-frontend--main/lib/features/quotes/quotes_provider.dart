import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class QuranQuote {
  final String verse;
  final String surah;

  const QuranQuote({required this.verse, required this.surah});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuranQuote &&
          runtimeType == other.runtimeType &&
          verse == other.verse &&
          surah == other.surah;

  @override
  int get hashCode => verse.hashCode ^ surah.hashCode;
}

const List<QuranQuote> quranQuotes = [
  QuranQuote(
    verse: "أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ",
    surah: "الرعد: 28",
  ),
  QuranQuote(
    verse: "فَإِنَّ مَعَ الْعُسْرِ يُسْرًا * إِنَّ مَعَ الْعُسْرِ يُسْرًا",
    surah: "الشرح: 5-6",
  ),
  QuranQuote(
    verse: "لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا",
    surah: "البقرة: 286",
  ),
  QuranQuote(
    verse: "وَمَن يَتَوَكَّلْ عَلَى اللَّهِ فَهُوَ حَسْبُهُ",
    surah: "الطلاق: 3",
  ),
  QuranQuote(
    verse: "وَإِذَا سَأَلَكَ عِبَادِي عَنِّي فَإِنِّي قَرِيبٌ",
    surah: "البقرة: 186",
  ),
  QuranQuote(
    verse: "لَا تَدْرِي لَعَلَّ اللَّهَ يُحْدِثُ بَعْدَ ذَلِكَ أَمْرًا",
    surah: "الطلاق: 1",
  ),
  QuranQuote(
    verse: "إِنَّ رَحْمَتَ اللَّهِ قَرِيبٌ مِّنَ الْمُحْسِنِينَ",
    surah: "الأعراف: 56",
  ),
  QuranQuote(
    verse: "فَلَا خَوْفٌ عَلَيْهِمْ وَلَا هُمْ يَحْزَنُونَ",
    surah: "البقرة: 38",
  ),
];

class QuranQuoteNotifier extends StateNotifier<QuranQuote> {
  QuranQuoteNotifier() : super(_getRandomQuote(null));

  static QuranQuote _getRandomQuote(QuranQuote? current) {
    final random = Random();
    if (quranQuotes.isEmpty) {
      return const QuranQuote(verse: "", surah: "");
    }
    if (quranQuotes.length <= 1) {
      return quranQuotes.first;
    }
    QuranQuote next;
    do {
      next = quranQuotes[random.nextInt(quranQuotes.length)];
    } while (next == current);
    return next;
  }

  void nextQuote() {
    state = _getRandomQuote(state);
  }
}

final quranQuoteProvider = StateNotifierProvider<QuranQuoteNotifier, QuranQuote>((ref) {
  return QuranQuoteNotifier();
});
