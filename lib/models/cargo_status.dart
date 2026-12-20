enum CargoStatus {
  registered('Бүртгүүлсэн'),
  atWarehouse('Агуулахад ирсэн'),
  transporting('Тээвэрлэж байна'),
  arrivedInUb('УБ-д ирсэн'),
  delivered('Олгосон');

  const CargoStatus(this.label);
  final String label;

  CargoStatus? get next => index + 1 < values.length ? values[index + 1] : null;
}
