import 'package:cloud_firestore/cloud_firestore.dart';

class Course {
  final String id;
  final String title;
  final String description;
  final String level;
  final int durationWeeks;
  final double rating;
  final int studentsEnrolled;
  final String targetCollege;
  final String? imageUrl;
  final String? thumbnailUrl;
  final String? instructorId;
  final String? instructorName;
  final String? instructorImageUrl;
  final double price;
  final bool isFeatured;
  final bool isPopular;
  final List<String> subjects;
  final List<String> learningOutcomes;
  final List<String> prerequisites;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final bool isActive;
  final int totalLessons;
  final int completedLessons;

  Course({
    required this.id,
    required this.title,
    required this.description,
    required this.level,
    required this.durationWeeks,
    this.rating = 4.5,
    this.studentsEnrolled = 0,
    required this.targetCollege,
    this.imageUrl,
    this.thumbnailUrl,
    this.instructorId,
    this.instructorName,
    this.instructorImageUrl,
    this.price = 0.0,
    this.isFeatured = false,
    this.isPopular = false,
    this.subjects = const [],
    this.learningOutcomes = const [],
    this.prerequisites = const [],
    this.createdAt,
    this.updatedAt,
    this.isActive = true,
    this.totalLessons = 0,
    this.completedLessons = 0,
  });

  // Factory constructor for creating Course from Firestore document
  factory Course.fromFirestore(Map<String, dynamic> data, String documentId) {
    return Course(
      id: documentId,
      title: data['title']?.toString() ?? '',
      description: data['description']?.toString() ?? '',
      level: data['level']?.toString() ?? 'intermediate',
      durationWeeks: (data['durationWeeks'] ?? 12).toInt(),
      rating: (data['rating'] ?? 4.5).toDouble(),
      studentsEnrolled: (data['studentsEnrolled'] ?? 0).toInt(),
      targetCollege: data['targetCollege']?.toString() ?? 'All Colleges',
      imageUrl: data['imageUrl']?.toString(),
      thumbnailUrl: data['thumbnailUrl']?.toString(),
      instructorId: data['instructorId']?.toString(),
      instructorName: data['instructorName']?.toString(),
      instructorImageUrl: data['instructorImageUrl']?.toString(),
      price: (data['price'] ?? 0.0).toDouble(),
      isFeatured: data['isFeatured'] == true,
      isPopular: data['isPopular'] == true,
      subjects: List<String>.from(data['subjects'] ?? []),
      learningOutcomes: List<String>.from(data['learningOutcomes'] ?? []),
      prerequisites: List<String>.from(data['prerequisites'] ?? []),
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : null,
      isActive: data['isActive'] != false,
      totalLessons: (data['totalLessons'] ?? 0).toInt(),
      completedLessons: (data['completedLessons'] ?? 0).toInt(),
    );
  }

  // Convert Course to Map for Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'level': level,
      'durationWeeks': durationWeeks,
      'rating': rating,
      'studentsEnrolled': studentsEnrolled,
      'targetCollege': targetCollege,
      'imageUrl': imageUrl,
      'thumbnailUrl': thumbnailUrl,
      'instructorId': instructorId,
      'instructorName': instructorName,
      'instructorImageUrl': instructorImageUrl,
      'price': price,
      'isFeatured': isFeatured,
      'isPopular': isPopular,
      'subjects': subjects,
      'learningOutcomes': learningOutcomes,
      'prerequisites': prerequisites,
      'createdAt': createdAt ?? DateTime.now(),
      'updatedAt': DateTime.now(),
      'isActive': isActive,
      'totalLessons': totalLessons,
      'completedLessons': completedLessons,
    };
  }

  // Copy with method for updates
  Course copyWith({
    String? id,
    String? title,
    String? description,
    String? level,
    int? durationWeeks,
    double? rating,
    int? studentsEnrolled,
    String? targetCollege,
    String? imageUrl,
    String? thumbnailUrl,
    String? instructorId,
    String? instructorName,
    String? instructorImageUrl,
    double? price,
    bool? isFeatured,
    bool? isPopular,
    List<String>? subjects,
    List<String>? learningOutcomes,
    List<String>? prerequisites,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isActive,
    int? totalLessons,
    int? completedLessons,
  }) {
    return Course(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      level: level ?? this.level,
      durationWeeks: durationWeeks ?? this.durationWeeks,
      rating: rating ?? this.rating,
      studentsEnrolled: studentsEnrolled ?? this.studentsEnrolled,
      targetCollege: targetCollege ?? this.targetCollege,
      imageUrl: imageUrl ?? this.imageUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      instructorId: instructorId ?? this.instructorId,
      instructorName: instructorName ?? this.instructorName,
      instructorImageUrl: instructorImageUrl ?? this.instructorImageUrl,
      price: price ?? this.price,
      isFeatured: isFeatured ?? this.isFeatured,
      isPopular: isPopular ?? this.isPopular,
      subjects: subjects ?? this.subjects,
      learningOutcomes: learningOutcomes ?? this.learningOutcomes,
      prerequisites: prerequisites ?? this.prerequisites,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
      totalLessons: totalLessons ?? this.totalLessons,
      completedLessons: completedLessons ?? this.completedLessons,
    );
  }

  // Emoji for course level
  String get levelEmoji {
    switch (level.toLowerCase()) {
      case 'matric':
        return '🎓';
      case 'fsc part 1':
        return '🔬';
      case 'fsc part 2':
        return '🧪';
      case 'entry test':
        return '📝';
      case 'cadet prep':
        return '⚔️';
      case 'o-level':
        return '📘';
      case 'a-level':
        return '📗';
      case 'beginner':
        return '🌱';
      case 'intermediate':
        return '🌿';
      case 'advanced':
        return '🌳';
      default:
        return '📚';
    }
  }

  // Emoji for target college
  String get collegeEmoji {
    final lowerCollege = targetCollege.toLowerCase();
    if (lowerCollege.contains('cch')) return '🏰';
    if (lowerCollege.contains('mcj')) return '⚔️';
    if (lowerCollege.contains('mcm')) return '🏔️';
    if (lowerCollege.contains('cadet')) return '🎖️';
    if (lowerCollege.contains('medical')) return '⚕️';
    if (lowerCollege.contains('engineering')) return '⚙️';
    if (lowerCollege.contains('all colleges') || lowerCollege.contains('all')) return '🎯';
    if (lowerCollege.contains('federal')) return '🏛️';
    return '🏫';
  }

  // Get difficulty level based on course level
  String get difficultyLevel {
    final lowerLevel = level.toLowerCase();
    if (lowerLevel.contains('matric') || lowerLevel.contains('o-level')) {
      return 'Beginner';
    } else if (lowerLevel.contains('fsc part 1') || lowerLevel.contains('intermediate')) {
      return 'Intermediate';
    } else if (lowerLevel.contains('fsc part 2') ||
        lowerLevel.contains('entry test') ||
        lowerLevel.contains('advanced')) {
      return 'Advanced';
    } else if (lowerLevel.contains('cadet') || lowerLevel.contains('expert')) {
      return 'Expert';
    }
    return 'Intermediate';
  }

  // Calculate completion time in hours
  int get totalHours {
    return durationWeeks * 6; // 6 hours per week
  }

  // Format price with currency
  String get formattedPrice {
    if (price == 0.0) return 'Free';
    if (price < 1000) return 'Rs. ${price.toStringAsFixed(0)}';
    if (price < 100000) return 'Rs. ${(price / 1000).toStringAsFixed(1)}K';
    return 'Rs. ${(price / 1000000).toStringAsFixed(1)}M';
  }

  // Get rating stars (for UI display)
  String get ratingStars {
    int fullStars = rating.floor();
    bool hasHalfStar = (rating - fullStars) >= 0.5;
    String stars = '⭐' * fullStars;
    if (hasHalfStar) stars += '½';
    return stars.padRight(5, '☆');
  }

  // Get filled star count for rating widgets
  int get filledStarCount => rating.floor();

  // Get has half star for rating widgets
  bool get hasHalfStar => (rating - rating.floor()) >= 0.5;

  // Check if course is new (less than 30 days old)
  bool get isNew {
    if (createdAt == null) return false;
    return DateTime.now().difference(createdAt!).inDays < 30;
  }

  // Get course category based on target college and level
  String get category {
    final lowerTarget = targetCollege.toLowerCase();
    final lowerLevel = level.toLowerCase();

    if (lowerTarget.contains('cadet') || lowerLevel.contains('cadet')) {
      return 'Cadet College Preparation';
    } else if (lowerLevel.contains('fsc')) {
      return 'FSC Board Exams';
    } else if (lowerLevel.contains('matric')) {
      return 'Matriculation';
    } else if (lowerTarget.contains('medical')) {
      return 'Medical Entry Tests';
    } else if (lowerTarget.contains('engineering')) {
      return 'Engineering Entry Tests';
    } else if (lowerLevel.contains('entry test')) {
      return 'Entry Test Preparation';
    }
    return 'Academic Courses';
  }

  // Generate sample learning outcomes if empty
  List<String> get effectiveLearningOutcomes {
    if (learningOutcomes.isNotEmpty) return learningOutcomes;

    return [
      'Master key concepts and theories',
      'Develop problem-solving skills',
      'Prepare for board/entry exams',
      'Build strong foundation for advanced studies',
      'Improve analytical thinking abilities',
      'Enhance exam performance and time management',
    ];
  }

  // Get course duration in readable format
  String get formattedDuration {
    if (durationWeeks < 4) {
      return '$durationWeeks ${durationWeeks == 1 ? 'week' : 'weeks'}';
    } else if (durationWeeks < 12) {
      final months = durationWeeks / 4;
      return '${months.toStringAsFixed(months.truncateToDouble() == months ? 0 : 1)} months';
    } else {
      final years = durationWeeks / 12;
      return '${years.toStringAsFixed(years.truncateToDouble() == years ? 0 : 1)} year${years.truncateToDouble() == years && years > 1 ? 's' : ''}';
    }
  }

  // Validate course data
  bool get isValid {
    return title.isNotEmpty &&
        description.isNotEmpty &&
        level.isNotEmpty &&
        targetCollege.isNotEmpty &&
        durationWeeks > 0;
  }

  // Get course progress percentage (for enrolled students)
  double get progressPercentage {
    if (totalLessons == 0) return 0.0;
    return (completedLessons / totalLessons) * 100;
  }

  // Get progress in formatted string
  String get formattedProgress {
    return '${progressPercentage.toStringAsFixed(0)}%';
  }

  // Get estimated study time per week
  String get weeklyStudyTime {
    final hoursPerWeek = totalHours / durationWeeks;
    return '${hoursPerWeek.ceil()} hours/week';
  }

  // Get enrollment status
  String get enrollmentStatus {
    if (studentsEnrolled == 0) return 'New';
    if (studentsEnrolled < 50) return 'Limited Seats';
    if (studentsEnrolled < 200) return 'Popular';
    return 'Highly Enrolled';
  }

  // Get best image URL (thumbnail first, then image)
  String? get bestImageUrl => thumbnailUrl ?? imageUrl;

  // Get color for difficulty level
  String get difficultyColor {
    switch (difficultyLevel) {
      case 'Beginner':
        return '4CAF50'; // Green
      case 'Intermediate':
        return 'FF9800'; // Orange
      case 'Advanced':
        return 'F44336'; // Red
      case 'Expert':
        return '9C27B0'; // Purple
      default:
        return '2196F3'; // Blue
    }
  }

  // Get icon for course category
  String get categoryIcon {
    switch (category) {
      case 'Cadet College Preparation':
        return '🎖️';
      case 'FSC Board Exams':
        return '📚';
      case 'Matriculation':
        return '🎓';
      case 'Medical Entry Tests':
        return '⚕️';
      case 'Engineering Entry Tests':
        return '⚙️';
      case 'Entry Test Preparation':
        return '📝';
      default:
        return '📖';
    }
  }

  // Get formatted creation date
  String get formattedCreatedAt {
    if (createdAt == null) return 'Recently';
    final now = DateTime.now();
    final difference = now.difference(createdAt!);

    if (difference.inDays == 0) return 'Today';
    if (difference.inDays == 1) return 'Yesterday';
    if (difference.inDays < 7) return '${difference.inDays} days ago';
    if (difference.inDays < 30) return '${(difference.inDays / 7).floor()} weeks ago';
    if (difference.inDays < 365) return '${(difference.inDays / 30).floor()} months ago';
    return '${(difference.inDays / 365).floor()} years ago';
  }

  // Check if course has discount (for UI)
  bool get hasDiscount {
    return price > 0 && isFeatured;
  }

  // Get discount price (example: 20% off for featured courses)
  double get discountPrice {
    if (!hasDiscount) return price;
    return price * 0.8; // 20% discount
  }

  // Get formatted discount price
  String get formattedDiscountPrice {
    if (!hasDiscount) return formattedPrice;
    return 'Rs. ${discountPrice.toStringAsFixed(0)}';
  }

  // Get discount percentage
  String get discountPercentage {
    if (!hasDiscount) return '';
    return '20% OFF';
  }

  @override
  String toString() {
    return 'Course(id: $id, title: $title, level: $level, targetCollege: $targetCollege, rating: $rating)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Course && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

// Extension for list operations
extension CourseListExtensions on List<Course> {
  List<Course> get featuredCourses => where((course) => course.isFeatured).toList();

  List<Course> get popularCourses => where((course) => course.isPopular).toList();

  List<Course> get newCourses => where((course) => course.isNew).toList();

  List<Course> get freeCourses => where((course) => course.price == 0).toList();

  List<Course> getByCategory(String category) =>
      where((course) => course.category == category).toList();

  List<Course> getByLevel(String level) =>
      where((course) => course.level.toLowerCase() == level.toLowerCase()).toList();

  List<Course> getByTargetCollege(String college) =>
      where((course) => course.targetCollege.toLowerCase().contains(college.toLowerCase())).toList();

  List<Course> search(String query) {
    if (query.isEmpty) return this;
    final lowerQuery = query.toLowerCase();
    return where((course) =>
    course.title.toLowerCase().contains(lowerQuery) ||
        course.description.toLowerCase().contains(lowerQuery) ||
        course.instructorName?.toLowerCase().contains(lowerQuery) == true ||
        course.subjects.any((subject) => subject.toLowerCase().contains(lowerQuery)) ||
        course.targetCollege.toLowerCase().contains(lowerQuery) ||
        course.level.toLowerCase().contains(lowerQuery)
    ).toList();
  }

  List<Course> sortedByRating({bool descending = true}) {
    final sortedList = List<Course>.from(this);
    sortedList.sort((a, b) => descending
        ? b.rating.compareTo(a.rating)
        : a.rating.compareTo(b.rating));
    return sortedList;
  }

  List<Course> sortedByEnrollment({bool descending = true}) {
    final sortedList = List<Course>.from(this);
    sortedList.sort((a, b) => descending
        ? b.studentsEnrolled.compareTo(a.studentsEnrolled)
        : a.studentsEnrolled.compareTo(b.studentsEnrolled));
    return sortedList;
  }

  List<Course> sortedByPrice({bool descending = true}) {
    final sortedList = List<Course>.from(this);
    sortedList.sort((a, b) => descending
        ? b.price.compareTo(a.price)
        : a.price.compareTo(b.price));
    return sortedList;
  }

  List<Course> sortedByDate({bool descending = true}) {
    final sortedList = List<Course>.from(this);
    sortedList.sort((a, b) {
      final aDate = a.createdAt ?? DateTime(0);
      final bDate = b.createdAt ?? DateTime(0);
      return descending
          ? bDate.compareTo(aDate)
          : aDate.compareTo(bDate);
    });
    return sortedList;
  }
}

// Sample courses data for development
List<Course> get sampleCourses {
  return [
    Course(
      id: '1',
      title: 'Cadet College Entry Test Complete Preparation',
      description: 'Comprehensive preparation for all major cadet college entry tests including CCH, MCJ, and MCM. Covers English, Mathematics, Science, and Intelligence topics with mock tests and interview preparation.',
      level: 'Cadet Prep',
      durationWeeks: 16,
      rating: 4.8,
      studentsEnrolled: 234,
      targetCollege: 'All Cadet Colleges',
      price: 15000,
      isFeatured: true,
      isPopular: true,
      subjects: ['Mathematics', 'English', 'Science', 'Intelligence', 'General Knowledge'],
      learningOutcomes: [
        'Master entry test pattern and strategies',
        'Develop strong problem-solving skills',
        'Improve time management during tests',
        'Build confidence for interview rounds',
        'Achieve top scores in entry tests',
      ],
      prerequisites: ['Matriculation', 'Basic English and Math'],
      thumbnailUrl: 'https://images.unsplash.com/photo-1546410531-bb4caa6b424d?w=400&h=200&fit=crop',
      instructorName: 'Col. (R) Usman Malik',
      instructorImageUrl: 'https://randomuser.me/api/portraits/men/32.jpg',
      createdAt: DateTime.now().subtract(const Duration(days: 15)),
      totalLessons: 48,
      completedLessons: 12,
    ),
    Course(
      id: '2',
      title: 'FSC Part 1 Physics - Complete Course',
      description: 'Detailed coverage of FSC Part 1 Physics syllabus with practical examples, numerical problem-solving techniques, and exam preparation strategies.',
      level: 'FSC Part 1',
      durationWeeks: 24,
      rating: 4.6,
      studentsEnrolled: 189,
      targetCollege: 'Medical & Engineering Colleges',
      price: 8000,
      isFeatured: true,
      subjects: ['Mechanics', 'Heat', 'Waves', 'Optics', 'Modern Physics'],
      learningOutcomes: [
        'Understand fundamental physics concepts',
        'Solve complex numerical problems',
        'Prepare for board exams effectively',
        'Apply physics principles in real-world scenarios',
      ],
      prerequisites: ['Matriculation Science'],
      thumbnailUrl: 'https://images.unsplash.com/photo-1636466497217-26a8cbeaf0aa?w=400&h=200&fit=crop',
      instructorName: 'Prof. Ahmed Hassan',
      instructorImageUrl: 'https://randomuser.me/api/portraits/men/45.jpg',
      createdAt: DateTime.now().subtract(const Duration(days: 60)),
      totalLessons: 72,
      completedLessons: 0,
    ),
    Course(
      id: '3',
      title: 'Mathematics for Engineering Entry Tests',
      description: 'Essential mathematics concepts, formulas, and problem-solving techniques for engineering entry tests including NUST, FAST, and GIKI.',
      level: 'Entry Test',
      durationWeeks: 12,
      rating: 4.7,
      studentsEnrolled: 312,
      targetCollege: 'Engineering Colleges',
      price: 6000,
      isFeatured: true,
      isPopular: true,
      subjects: ['Algebra', 'Trigonometry', 'Geometry', 'Calculus', 'Statistics'],
      learningOutcomes: [
        'Master mathematics concepts for entry tests',
        'Improve problem-solving speed and accuracy',
        'Learn test-taking strategies',
        'Build confidence for competitive exams',
      ],
      prerequisites: ['FSC Part 1 Mathematics'],
      thumbnailUrl: 'https://images.unsplash.com/photo-1635070041078-e363dbe005cb?w=400&h=200&fit=crop',
      instructorName: 'Dr. Sarah Khan',
      instructorImageUrl: 'https://randomuser.me/api/portraits/women/65.jpg',
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
      totalLessons: 36,
      completedLessons: 36,
    ),
    Course(
      id: '4',
      title: 'English Excellence for Academic Success',
      description: 'Comprehensive English language course covering grammar, vocabulary, comprehension, and essay writing for academic and competitive exams.',
      level: 'Intermediate',
      durationWeeks: 10,
      rating: 4.5,
      studentsEnrolled: 156,
      targetCollege: 'All Colleges',
      price: 5000,
      subjects: ['Grammar', 'Vocabulary', 'Comprehension', 'Essay Writing', 'Speaking'],
      learningOutcomes: [
        'Improve English language proficiency',
        'Master essay and paragraph writing',
        'Enhance reading comprehension skills',
        'Build academic vocabulary',
      ],
      prerequisites: ['Basic English Knowledge'],
      thumbnailUrl: 'https://images.unsplash.com/photo-1434030216411-0b793f4b4173?w=400&h=200&fit=crop',
      instructorName: 'Ms. Fatima Noor',
      instructorImageUrl: 'https://randomuser.me/api/portraits/women/32.jpg',
      createdAt: DateTime.now().subtract(const Duration(days: 90)),
      totalLessons: 30,
      completedLessons: 15,
    ),
    Course(
      id: '5',
      title: 'Study Skills & Time Management',
      description: 'Learn effective study techniques, time management strategies, and productivity hacks for academic success.',
      level: 'Beginner',
      durationWeeks: 6,
      rating: 4.9,
      studentsEnrolled: 420,
      targetCollege: 'All Students',
      price: 0,
      isFeatured: true,
      isPopular: true,
      subjects: ['Study Techniques', 'Time Management', 'Goal Setting', 'Exam Preparation'],
      learningOutcomes: [
        'Develop effective study habits',
        'Master time management skills',
        'Set and achieve academic goals',
        'Reduce stress and improve focus',
      ],
      thumbnailUrl: 'https://images.unsplash.com/photo-1503676260728-1c00da094a0b?w=400&h=200&fit=crop',
      instructorName: 'Ms. Ayesha Ahmed',
      instructorImageUrl: 'https://randomuser.me/api/portraits/women/28.jpg',
      createdAt: DateTime.now().subtract(const Duration(days: 120)),
      totalLessons: 18,
      completedLessons: 0,
    ),
  ];
}