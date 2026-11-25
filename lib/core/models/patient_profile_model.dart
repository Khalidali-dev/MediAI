import 'dart:convert';

class PatientProfile {
  final String name;
  final String age;
  final String gender;
  final String fitzpatrickType;
  final String city;

  const PatientProfile({
    this.name = 'Clinical Patient',
    this.age = '34',
    this.gender = 'Unspecified',
    this.fitzpatrickType = 'Type III',
    this.city = 'Faisalabad',
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'age': age,
      'gender': gender,
      'fitzpatrickType': fitzpatrickType,
      'city': city,
    };
  }

  factory PatientProfile.fromMap(Map<String, dynamic> map) {
    return PatientProfile(
      name: map['name'] as String? ?? 'Clinical Patient',
      age: map['age'] as String? ?? '34',
      gender: map['gender'] as String? ?? 'Unspecified',
      fitzpatrickType: map['fitzpatrickType'] as String? ?? 'Type III',
      city: map['city'] as String? ?? 'Faisalabad',
    );
  }

  String toJson() => json.encode(toMap());

  factory PatientProfile.fromJson(String source) =>
      PatientProfile.fromMap(json.decode(source) as Map<String, dynamic>);

  PatientProfile copyWith({
    String? name,
    String? age,
    String? gender,
    String? fitzpatrickType,
    String? city,
  }) {
    return PatientProfile(
      name: name ?? this.name,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      fitzpatrickType: fitzpatrickType ?? this.fitzpatrickType,
      city: city ?? this.city,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PatientProfile &&
        other.name == name &&
        other.age == age &&
        other.gender == gender &&
        other.fitzpatrickType == fitzpatrickType &&
        other.city == city;
  }

  @override
  int get hashCode => Object.hash(name, age, gender, fitzpatrickType, city);
}
