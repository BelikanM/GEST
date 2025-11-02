class TileOption {
  final String name;
  final String url;
  final String attribution;
  final List<String>? subdomains;
  final int maxZoom;

  TileOption({
    required this.name,
    required this.url,
    required this.attribution,
    this.subdomains,
    this.maxZoom = 18,
  });

  static List<TileOption> getAllOptions() {
    return [
      TileOption(
        name: 'OpenStreetMap',
        url: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
        attribution: '© OpenStreetMap',
        subdomains: ['a', 'b', 'c'],
      ),
      TileOption(
        name: 'OpenTopoMap',
        url: 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
        attribution: '© OpenTopoMap',
        subdomains: ['a', 'b', 'c'],
      ),
      TileOption(
        name: 'Carto Positron',
        url: 'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
        attribution: '© Carto',
        subdomains: ['a', 'b', 'c', 'd'],
      ),
      TileOption(
        name: 'Carto Dark Matter',
        url: 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png',
        attribution: '© Carto',
        subdomains: ['a', 'b', 'c', 'd'],
        maxZoom: 19,
      ),
      TileOption(
        name: 'Esri World Imagery (Satellite)',
        url: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
        attribution: 'Tiles © Esri',
        maxZoom: 19,
      ),
      TileOption(
        name: 'OSM Humanitarian',
        url: 'https://{s}.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
        attribution: '© OSM France',
        subdomains: ['a', 'b', 'c'],
        maxZoom: 20,
      ),
      TileOption(
        name: 'OpenCycleMap',
        url: 'https://{s}.tile.thunderforest.com/cycle/{z}/{x}/{y}.png?apikey=1c98397b543d4d3088ae23354ebf4e95',
        attribution: '© Thunderforest © OpenStreetMap',
        subdomains: ['a', 'b', 'c'],
        maxZoom: 22,
      ),
      TileOption(
        name: 'Transport',
        url: 'https://{s}.tile.thunderforest.com/transport/{z}/{x}/{y}.png?apikey=1c98397b543d4d3088ae23354ebf4e95',
        attribution: '© Thunderforest © OpenStreetMap',
        subdomains: ['a', 'b', 'c'],
        maxZoom: 22,
      ),
      TileOption(
        name: 'Paysage',
        url: 'https://{s}.tile.thunderforest.com/landscape/{z}/{x}/{y}.png?apikey=1c98397b543d4d3088ae23354ebf4e95',
        attribution: '© Thunderforest © OpenStreetMap',
        subdomains: ['a', 'b', 'c'],
        maxZoom: 22,
      ),
      TileOption(
        name: 'En plein air',
        url: 'https://{s}.tile.thunderforest.com/outdoors/{z}/{x}/{y}.png?apikey=1c98397b543d4d3088ae23354ebf4e95',
        attribution: '© Thunderforest © OpenStreetMap',
        subdomains: ['a', 'b', 'c'],
        maxZoom: 22,
      ),
      TileOption(
        name: 'Transport sombre',
        url: 'https://{s}.tile.thunderforest.com/transport-dark/{z}/{x}/{y}.png?apikey=1c98397b543d4d3088ae23354ebf4e95',
        attribution: '© Thunderforest © OpenStreetMap',
        subdomains: ['a', 'b', 'c'],
        maxZoom: 22,
      ),
      TileOption(
        name: 'Atlas',
        url: 'https://{s}.tile.thunderforest.com/atlas/{z}/{x}/{y}.png?apikey=1c98397b543d4d3088ae23354ebf4e95',
        attribution: '© Thunderforest © OpenStreetMap',
        subdomains: ['a', 'b', 'c'],
        maxZoom: 22,
      ),
    ];
  }
}
