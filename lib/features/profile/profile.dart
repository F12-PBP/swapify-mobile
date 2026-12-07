class Profile {
  Profile.fromJson(Map<String, dynamic> json)
    : username = json['username'] as String? ?? '',
      displayName = json['display_name'] as String? ?? '',
      bio = json['bio'] as String? ?? '',
      preferences = List<String>.from(json['preferences'] as List? ?? []),
      photoUrl = json['profile_picture_url'] as String?,
      district = json['district'] as String? ?? '',
      city = json['city'] as String? ?? '',
      province = json['province'] as String? ?? '',
      onboardingCompleted = json['onboarding_completed'] as bool? ?? false;
  final String username, displayName, bio, district, city, province;
  final String? photoUrl;
  final List<String> preferences;
  final bool onboardingCompleted;
}

const styleChoices = <String, String>{
  'tops': 'Tops',
  'bottoms': 'Bottoms',
  'dresses': 'Dresses',
  'outerwear': 'Outerwear',
  'shoes': 'Shoes',
  'bags': 'Bags',
  'accessories': 'Accessories',
};
