// result_cards.dart — renders a DiagnosisResult as Flutter widgets (mirrors Python `CardRenderer`).
import 'package:flutter/material.dart';

import '../config.dart';
import '../core/diagnosis_service.dart';
import '../data/remedy_book.dart';

// ---- top-3 confidence bars (mirrors the gr.Label widget) ----
class PredictionBars extends StatelessWidget {
  final RemedyBook book;
  final DiagnosisResult result;
  final String lang;
  const PredictionBars(
      {super.key, required this.book, required this.result, required this.lang});

  @override
  Widget build(BuildContext context) {
    if (result.scores.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Prediction (confidence)',
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 6),
        for (final s in result.scores)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                SizedBox(
                  width: 190,
                  child: Text(RemedyBook.englishPretty(s.label),
                      style: const TextStyle(fontSize: 12),
                      overflow: TextOverflow.ellipsis),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                        value: s.prob, minHeight: 8),
                  ),
                ),
                const SizedBox(width: 8),
                Text('${(s.prob * 100).round()}%',
                    style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
      ],
    );
  }
}

// ---- the advice card ----
class ResultCard extends StatelessWidget {
  final RemedyBook book;
  final DiagnosisResult result;
  final String lang;
  const ResultCard(
      {super.key, required this.book, required this.result, required this.lang});

  Color _severityColor(String label) {
    final sev = book.disease(label)['severity'] as String? ?? 'Moderate';
    return Config.severityColor[sev] ?? const Color(0xFFB4690E);
  }

  @override
  Widget build(BuildContext context) {
    switch (result.kind) {
      case DiagnosisKind.notLeaf:
        return _notLeaf(context);
      case DiagnosisKind.lowConfidence:
        return _lowConfidence(context);
      case DiagnosisKind.remedy:
        return lang == 'en'
            ? _englishCard(context, result.label!)
            : _localizedCard(context, result.label!);
    }
  }

  // shell with a coloured left border
  Widget _shell(Color color, List<Widget> children) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: color, width: 6)),
          borderRadius: BorderRadius.circular(10),
          color: color.withValues(alpha: 0.06),
        ),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );

  Widget _badge(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(20)),
        child: Text(text,
            style: const TextStyle(
                color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
      );

  Widget _bullets(String title, List list) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Text(title,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          for (final i in list)
            Padding(
              padding: const EdgeInsets.only(left: 6, bottom: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  '),
                  Expanded(child: Text(i.toString())),
                ],
              ),
            ),
        ],
      );

  Widget _urgency(String text, Color color) => Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8)),
        child: Text('⏱ $text',
            style: const TextStyle(fontWeight: FontWeight.w700)),
      );

  Widget _disclaimer(String text) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(text,
            style: const TextStyle(fontSize: 11, color: Colors.grey)),
      );

  // -- English full-detail card --
  Widget _englishCard(BuildContext context, String label) {
    final r = book.disease(label);
    if (r.isEmpty) return _shell(Colors.grey, [Text('No remedy entry for $label.')]);
    final color = _severityColor(label);
    final conf = (result.confidence * 100).toStringAsFixed(1);
    return _shell(color, [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(r['display_name'] ?? label,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold)),
          ),
          Text(RemedyBook.englishPretty(label),
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
      const SizedBox(height: 6),
      Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [
        _badge('${r['severity']} severity', color),
        Text('${r['type']} · model confidence $conf%',
            style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ]),
      if ((r['pathogen'] ?? '').toString().isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(r['pathogen'],
              style: const TextStyle(
                  fontSize: 12, color: Colors.grey, fontStyle: FontStyle.italic)),
        ),
      const Padding(
        padding: EdgeInsets.only(top: 10, bottom: 4),
        child: Text('Symptoms', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      Text(r['symptoms'] ?? ''),
      _bullets('🌿 Organic / cultural', r['organic_cultural'] ?? const []),
      _bullets('🧪 Chemical control', r['chemical_control'] ?? const []),
      _urgency(r['urgency_note'] ?? '', color),
      _disclaimer(book.disclaimer()),
    ]);
  }

  // -- localized concise card --
  Widget _localizedCard(BuildContext context, String label) {
    final loc = book.localized(label, lang);
    if (loc == null) return _englishCard(context, label); // fallback: never hide advice
    final color = _severityColor(label);
    final conf = (result.confidence * 100).toStringAsFixed(1);
    final fullNote = book.uiText(lang, 'full_detail_note');
    return _shell(color, [
      Text(loc['name'] ?? label,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [
        _badge('${loc['severity']} ${book.uiText(lang, 'severity_suffix')}', color),
        Text('${book.uiText(lang, 'confidence')} $conf%',
            style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ]),
      Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 4),
        child: Text(book.uiText(lang, 'symptoms'),
            style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
      Text(loc['symptoms_short'] ?? ''),
      _bullets('🌿 ${book.uiText(lang, 'actions')}', loc['actions'] ?? const []),
      _urgency(loc['urgency'] ?? '', color),
      if (fullNote.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text('ℹ️ $fullNote',
              style: const TextStyle(fontSize: 13, color: Color(0xFF2563A0))),
        ),
      _disclaimer(book.uiText(lang, 'disclaimer_short')),
    ]);
  }

  // -- low-confidence (consult KVK) --
  Widget _lowConfidence(BuildContext context) {
    final guesses = result.top
        .map((s) =>
            '${book.prettyName(s.label, lang)} (${(s.prob * 100).round()}%)')
        .join(', ');
    return _shell(const Color(0xFF6C6F75), [
      Text(book.uiText(lang, 'low_conf_title'),
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Text(book.uiText(lang, 'low_conf_body')),
      const SizedBox(height: 6),
      Text('${book.uiText(lang, 'low_conf_guesses')} $guesses',
          style: const TextStyle(fontSize: 13, color: Colors.grey)),
      const SizedBox(height: 6),
      Text(book.uiText(lang, 'low_conf_tips'),
          style: const TextStyle(fontSize: 12, color: Colors.grey)),
    ]);
  }

  // -- not a leaf --
  Widget _notLeaf(BuildContext context) {
    final sig = result.signals;
    final pct = sig == null
        ? ''
        : ' (green ${(sig.green * 100).round()}% / foliage ${(sig.broad * 100).round()}%)';
    return _shell(const Color(0xFFB4690E), [
      Text(book.uiText(lang, 'not_leaf_title'),
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Text(book.uiText(lang, 'not_leaf_body')),
      const SizedBox(height: 6),
      Text('${book.uiText(lang, 'not_leaf_tips')}$pct',
          style: const TextStyle(fontSize: 12, color: Colors.grey)),
    ]);
  }
}
