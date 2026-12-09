class AppCategory {
  const AppCategory(this.value, this.labelEn, this.labelAr);
  final String value;
  final String labelEn;
  final String labelAr;

  String label(bool isArabic) => isArabic ? labelAr : labelEn;
}

abstract class AppCategories {
  static const List<AppCategory> all = [
    AppCategory('design', 'Design', 'تصميم'),
    AppCategory('development', 'Development', 'تطوير'),
    AppCategory('marketing', 'Marketing', 'تسويق'),
    AppCategory('writing', 'Writing', 'كتابة'),
    AppCategory('video', 'Video', 'فيديو'),
    AppCategory('photography', 'Photography', 'تصوير'),
    AppCategory('translation', 'Translation', 'ترجمة'),
    AppCategory('data', 'Data', 'بيانات'),
    AppCategory('business', 'Business', 'أعمال'),
  ];

  static String labelFor(String value, bool isArabic) {
    for (final category in all) {
      if (category.value == value) return category.label(isArabic);
    }
    return value;
  }
}
