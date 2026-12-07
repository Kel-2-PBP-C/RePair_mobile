/// A city or regency from BogorTech, as `/api/accounts/regions/` returns it.
class RegionOption {
  const RegionOption({required this.code, required this.label});

  /// Code such as `32.76`, sent back when saving the profile.
  final String code;

  /// Label such as `Kota Depok, Jawa Barat`.
  final String label;
}

/// Searches the Lengkapi Profil location dropdown.
abstract interface class RegionService {
  /// An empty [query] returns the initial list of cities, like the web.
  Future<List<RegionOption>> searchRegions(String query);
}
