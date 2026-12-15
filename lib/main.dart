import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'classifier.dart';
import 'guidance.dart';

void main() => runApp(const SmartCropApp());

class SmartCropApp extends StatelessWidget {
  const SmartCropApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartCrop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _classifier = PlantClassifier();
  final _picker = ImagePicker();

  File? _image;
  List<Prediction>? _results;
  String? _error;
  bool _ready = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _classifier.load().then((_) {
      if (mounted) setState(() => _ready = true);
    }).catchError((e) {
      if (mounted) setState(() => _error = 'Model failed to load: $e');
    });
  }

  @override
  void dispose() {
    if (_ready) _classifier.close();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 90,
      );
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not open camera or gallery: $e');
      return;
    }
    if (picked == null) return;
    final file = File(picked.path);

    setState(() {
      _image = file;
      _results = null;
      _error = null;
      _busy = true;
    });

    try {
      final r = await _classifier.classify(_image!);
      if (mounted) setState(() => _results = r);
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not classify image: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canScan = _ready && !_busy;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SmartCrop'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: Chip(
              avatar: Icon(Icons.offline_bolt, size: 18),
              label: Text('Offline'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _preview(),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: canScan ? () => _pick(ImageSource.camera) : null,
                  icon: const Icon(Icons.photo_camera),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: canScan ? () => _pick(ImageSource.gallery) : null,
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Gallery'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (!_ready && _error == null)
            const Center(child: Text('Loading model...')),
          if (_busy) const Center(child: CircularProgressIndicator()),
          if (_error != null)
            Text(_error!, style: TextStyle(color: Colors.red.shade700)),
          if (_classifier.labelWarning != null && _ready)
            Text(_classifier.labelWarning!,
                style: TextStyle(color: Colors.orange.shade800)),
          if (_results != null) _resultCard(_results!),
        ],
      ),
    );
  }

  Widget _preview() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 280,
        color: Colors.green.shade50,
        child: _image == null
            ? const Center(
                child: Text('Take or choose a photo of a single leaf'),
              )
            : Image.file(_image!, fit: BoxFit.cover, width: double.infinity),
      ),
    );
  }

  Widget _resultCard(List<Prediction> results) {
    final top = results.first;
    final pct = (top.confidence * 100).toStringAsFixed(1);
    final unsure = top.confidence < 0.6;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(top.crop, style: Theme.of(context).textTheme.labelLarge),
            Text(
              top.isHealthy ? 'Healthy' : top.condition,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: top.confidence),
            const SizedBox(height: 4),
            Text('Confidence: $pct%'),
            if (unsure) ...[
              const SizedBox(height: 8),
              Text(
                'Not very sure. Retake the photo with one leaf, good light, '
                'and a plain background.',
                style: TextStyle(color: Colors.orange.shade800),
              ),
            ],
            const Divider(height: 24),
            Text('Other possibilities',
                style: Theme.of(context).textTheme.titleSmall),
            for (final p in results.skip(1))
              Text(
                '${p.crop} - ${p.isHealthy ? 'Healthy' : p.condition} '
                '(${(p.confidence * 100).toStringAsFixed(1)}%)',
              ),
            const Divider(height: 24),
            Text('What to do', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(guidanceFor(top)),
            const SizedBox(height: 8),
            Text(kGuidanceDisclaimer,
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
