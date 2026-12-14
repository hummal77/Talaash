/// Build-time settings, passed with --dart-define (see README).
/// If SUPABASE_URL is empty the app runs in demo mode with sample data.
class Config {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Talaash AI API, e.g. https://your-space.hf.space (no trailing slash).
  static const apiUrl = String.fromEnvironment('API_URL');

  static bool get hasSupabase => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
  static bool get hasApi => apiUrl.isNotEmpty;
}

/// Districts with map coordinates (used for the talent map).
class District {
  final String name;
  final double lat;
  final double lng;
  const District(this.name, this.lat, this.lng);
}

const districts = <District>[
  District('Bahawalpur', 29.3956, 71.6836),
  District('Chichawatni', 30.5300, 72.6911),
  District('D.G. Khan', 30.0561, 70.6348),
  District('Faisalabad', 31.4504, 73.1350),
  District('Hyderabad', 25.3960, 68.3578),
  District('Islamabad', 33.6844, 73.0479),
  District('Jhang', 31.2681, 72.3181),
  District('Kamalia', 30.7258, 72.6464),
  District('Karachi', 24.8607, 67.0011),
  District('Khanewal', 30.3017, 71.9321),
  District('Lahore', 31.5204, 74.3587),
  District('Lodhran', 29.5339, 71.6324),
  District('Mardan', 34.1986, 72.0404),
  District('Multan', 30.1575, 71.5249),
  District('Okara', 30.8138, 73.4534),
  District('Peshawar', 34.0151, 71.5249),
  District('Pir Mahal', 30.7667, 72.4333),
  District('Quetta', 30.1798, 66.9750),
  District('Rawalpindi', 33.5651, 73.0169),
  District('Sahiwal', 30.6682, 73.1114),
  District('Sialkot', 32.4945, 74.5229),
  District('Sukkur', 27.7052, 68.8574),
  District('Toba Tek Singh', 30.9709, 72.4826),
  District('Vehari', 30.0445, 72.3556),
];

District? findDistrict(String? name) {
  for (final d in districts) {
    if (d.name == name) return d;
  }
  return null;
}
