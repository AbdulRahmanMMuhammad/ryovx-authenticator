import 'ServiceCodec.utils.dart';

class Item {
  final String id, issuer, name, type;
  final List<String> tags;
  final String note;
  const Item(
    this.id,
    this.issuer,
    this.name,
    this.type, [
    this.tags = const [],
    this.note = '',
  ]);
  String get title => prettyService(issuer.isEmpty ? name : issuer);
  String get subtitle => issuer.isEmpty ? '' : name;
  String get display => issuer.isEmpty ? title : '$title ($name)';
}

class CodeInfo {
  final String code;
  final int left, period;
  final String next;
  const CodeInfo(this.code, this.left, this.period, [this.next = '']);
}
