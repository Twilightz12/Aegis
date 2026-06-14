/// A country and its primary public emergency number. When an emergency fires,
/// Aegis always contacts this number FIRST, ahead of the user's personal
/// contacts.
class Country {
  final String code; // ISO 3166-1 alpha-2
  final String name;
  final String dialCode; // e.g. +91
  final String emergency; // primary emergency number, e.g. 112

  const Country(this.code, this.name, this.dialCode, this.emergency);

  /// The number Aegis actually dials/texts for the public emergency line.
  /// Short codes (911, 112, 000…) are used as-is.
  String get emergencyNumber => emergency;

  @override
  String toString() => "$name ($dialCode) • emergency $emergency";
}

/// A practical subset of countries with their primary emergency numbers.
/// India is first so it is the sensible default for this project.
const List<Country> kCountries = [
  Country("IN", "India", "+91", "112"),
  Country("US", "United States", "+1", "911"),
  Country("GB", "United Kingdom", "+44", "999"),
  Country("CA", "Canada", "+1", "911"),
  Country("AU", "Australia", "+61", "000"),
  Country("AE", "United Arab Emirates", "+971", "999"),
  Country("SG", "Singapore", "+65", "999"),
  Country("DE", "Germany", "+49", "112"),
  Country("FR", "France", "+33", "112"),
  Country("IT", "Italy", "+39", "112"),
  Country("ES", "Spain", "+34", "112"),
  Country("NL", "Netherlands", "+31", "112"),
  Country("ZA", "South Africa", "+27", "10111"),
  Country("NZ", "New Zealand", "+64", "111"),
  Country("JP", "Japan", "+81", "110"),
  Country("CN", "China", "+86", "110"),
  Country("BR", "Brazil", "+55", "190"),
  Country("MX", "Mexico", "+52", "911"),
  Country("SA", "Saudi Arabia", "+966", "999"),
  Country("PK", "Pakistan", "+92", "15"),
  Country("BD", "Bangladesh", "+880", "999"),
  Country("LK", "Sri Lanka", "+94", "119"),
];

Country countryByCode(String code) =>
    kCountries.firstWhere((c) => c.code == code, orElse: () => kCountries.first);
