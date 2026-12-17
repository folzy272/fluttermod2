class Address {
  const Address({required this.street, required this.city, this.suite = ''});

  final String street;
  final String city;
  final String suite;

  factory Address.fromJson(Map<String, dynamic> json) {
    if (json case {'street': String street, 'city': String city}) {
      final suite = json['suite'];
      return Address(
        street: street,
        city: city,
        suite: suite is String ? suite : '',
      );
    }
    throw const FormatException('Некоректна адреса');
  }

  String get label =>
      [city, street, suite].where((s) => s.isNotEmpty).join(', ');
}

class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.address,
  });

  final int id;
  final String name;
  final String email;
  final Address address;

  factory User.fromJson(Map<String, dynamic> json) {
    if (json case {
      'id': int id,
      'name': String name,
      'email': String email,
      'address': Map<String, dynamic> address,
    } when name.trim().isNotEmpty) {
      return User(
        id: id,
        name: name.trim(),
        email: email,
        address: Address.fromJson(address),
      );
    }
    throw const FormatException('Некоректні дані користувача');
  }
}
