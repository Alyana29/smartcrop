import 'classifier.dart';

/// Offline, rule-based management tips (works with no internet).
String guidanceFor(Prediction p) {
  if (p.isHealthy) {
    return 'The leaf looks healthy. Keep checking your plants regularly, '
        'water at the base instead of over the leaves, and keep good airflow '
        'between plants.';
  }

  final c = p.condition.toLowerCase();

  if (c.contains('virus') || c.contains('mosaic') || c.contains('greening')) {
    return 'Viral and similar diseases have no cure. Remove and destroy '
        'infected plants, control insect carriers (whiteflies, aphids, '
        'psyllids), disinfect tools, and use resistant varieties next season.';
  }
  if (c.contains('bacterial')) {
    return 'Remove infected leaves, avoid overhead watering, and do not work '
        'in the field when plants are wet. Rotate crops and use clean seed. '
        'Copper-based sprays may help; follow label directions.';
  }
  if (c.contains('mite')) {
    return 'Spray leaf undersides with water to knock mites off, encourage '
        'natural predators, and avoid dusty, drought-stressed conditions. '
        'Use miticide only if the infestation is heavy.';
  }
  return 'Likely a fungal disease. Remove and dispose of infected leaves, '
      'improve spacing and airflow, avoid wetting the foliage, and rotate '
      'crops. A suitable fungicide may be needed if it spreads; follow label '
      'directions.';
}

const String kGuidanceDisclaimer =
    'General guidance only. For a confirmed diagnosis, consult your local '
    'agriculturist.';
