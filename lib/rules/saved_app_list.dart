class SavedAppList {
  SavedAppList({
    required this.id,
    required this.name,
    required Iterable<String> apps,
  }) : apps = Set.unmodifiable(apps);

  final String id;
  final String name;
  final Set<String> apps;

  factory SavedAppList.fromJson(Map<Object?, Object?> json) => SavedAppList(
    id: json['id'] as String,
    name: json['name'] as String,
    apps: (json['apps'] as List).whereType<String>(),
  );

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'apps': apps.toList(),
  };

  Set<String> availableAmong(Set<String> available) =>
      apps.intersection(available);
}
