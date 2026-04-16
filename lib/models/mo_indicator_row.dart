class MoIndicatorRow {
  const MoIndicatorRow({
    required this.name,
    required this.indicatorToMoId,
    required this.parentId,
    required this.order,
  });

  final String name;
  final int indicatorToMoId;
  final int parentId;
  final int order;

  MoIndicatorRow copyWith({
    String? name,
    int? indicatorToMoId,
    int? parentId,
    int? order,
  }) {
    return MoIndicatorRow(
      name: name ?? this.name,
      indicatorToMoId: indicatorToMoId ?? this.indicatorToMoId,
      parentId: parentId ?? this.parentId,
      order: order ?? this.order,
    );
  }

  static MoIndicatorRow fromJson(Map<String, dynamic> json) {
    return MoIndicatorRow(
      name: json['name'] as String? ?? '',
      indicatorToMoId: (json['indicator_to_mo_id'] as num).toInt(),
      parentId: (json['parent_id'] as num).toInt(),
      order: (json['order'] as num).toInt(),
    );
  }
}

int compareTasks(MoIndicatorRow a, MoIndicatorRow b) {
  final byOrder = a.order.compareTo(b.order);
  if (byOrder != 0) return byOrder;
  return a.indicatorToMoId.compareTo(b.indicatorToMoId);
}
