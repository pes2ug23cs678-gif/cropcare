// home_page.dart — the single screen: pick a photo, choose crop/language/threshold, see the result.
import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../config.dart';
import '../core/diagnosis_service.dart';
import 'result_cards.dart';

class HomePage extends StatefulWidget {
  final DiagnosisService service;
  const HomePage({super.key, required this.service});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Uint8List? _previewBytes; // what we show
  img.Image? _decoded; // what we feed the pipeline
  String _crop = 'auto';
  String _lang = 'en';
  double _threshold = Config.defaultThreshold;
  DiagnosisResult? _result;
  bool _busy = false;
  String? _error;

  bool get _mobile => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  List<DropdownMenuEntry<String>> get _cropEntries => [
        const DropdownMenuEntry(value: 'auto', label: 'Auto (all crops)'),
        ...widget.service.crops().map(
            (c) => DropdownMenuEntry(value: c.toLowerCase(), label: c)),
      ];

  Future<void> _useBytes(Uint8List bytes) async {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      setState(() => _error = 'Could not read that image file.');
      return;
    }
    setState(() {
      _previewBytes = bytes;
      _decoded = decoded;
      _error = null;
    });
    await _run();
  }

  Future<void> _pickFromCamera() async {
    final x = await ImagePicker().pickImage(source: ImageSource.camera);
    if (x != null) await _useBytes(await x.readAsBytes());
  }

  Future<void> _pickFromFile() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    final bytes = res?.files.single.bytes;
    if (bytes != null) await _useBytes(bytes);
  }

  Future<void> _run() async {
    if (_decoded == null) return;
    setState(() => _busy = true);
    try {
      final r = await widget.service.diagnose(_decoded!, _threshold, _crop);
      setState(() => _result = r);
    } catch (e) {
      setState(() => _error = 'Diagnosis failed: $e');
    } finally {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.service.book;
    return Scaffold(
      appBar: AppBar(
        title: const Text('🌱 CropCare — Crop Leaf Doctor'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Snap or upload a crop leaf (tomato, potato, rice, cotton). Runs on-device, '
              'checks the photo is a leaf, shows its confidence, and gives a localized remedy '
              '— or sends you to an expert when unsure.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),

            // --- image preview ---
            AspectRatio(
              aspectRatio: 4 / 3,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: _previewBytes == null
                    ? const Center(child: Text('No photo yet'))
                    : Image.memory(_previewBytes!, fit: BoxFit.contain),
              ),
            ),
            const SizedBox(height: 12),

            // --- pick buttons ---
            Row(
              children: [
                if (_mobile) ...[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _pickFromCamera,
                      icon: const Icon(Icons.photo_camera),
                      label: const Text('Camera'),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _pickFromFile,
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Choose photo'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // --- crop + language ---
            Row(
              children: [
                Expanded(
                  child: DropdownMenu<String>(
                    initialSelection: _crop,
                    label: const Text('Crop (narrows the guess)'),
                    dropdownMenuEntries: _cropEntries,
                    expandedInsets: EdgeInsets.zero,
                    onSelected: (v) {
                      if (v == null) return;
                      setState(() => _crop = v);
                      _run(); // crop changes the prediction
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownMenu<String>(
                    initialSelection: _lang,
                    label: const Text('भाषा / Language'),
                    expandedInsets: EdgeInsets.zero,
                    dropdownMenuEntries: Config.langs
                        .map((e) =>
                            DropdownMenuEntry(value: e.value, label: e.key))
                        .toList(),
                    onSelected: (v) {
                      if (v == null) return;
                      setState(() => _lang = v); // only re-renders the card
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // --- threshold ---
            Text(
                'Confidence threshold (below this → ask an expert): '
                '${_threshold.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.labelLarge),
            Slider(
              value: _threshold,
              min: 0.3,
              max: 0.95,
              divisions: 13,
              label: _threshold.toStringAsFixed(2),
              onChanged: (v) => setState(() => _threshold = v),
              onChangeEnd: (_) => _run(), // threshold changes the gate
            ),
            const SizedBox(height: 8),

            if (_busy) const LinearProgressIndicator(),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(_error!,
                    style: const TextStyle(color: Colors.redAccent)),
              ),

            // --- result ---
            if (_result != null) ...[
              const SizedBox(height: 8),
              PredictionBars(book: book, result: _result!, lang: _lang),
              const SizedBox(height: 12),
              ResultCard(book: book, result: _result!, lang: _lang),
            ],
            const SizedBox(height: 24),
            Text(
              'Advice is indicative — confirm dosages with your KVK / product label before '
              'spraying. Trained on PlantVillage + PlantDoc + field rice/cotton datasets.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
            ),
          ),
        ),
      ),
    );
  }
}
