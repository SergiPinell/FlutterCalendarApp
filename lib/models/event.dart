import 'package:cloud_firestore/cloud_firestore.dart';

class CalendarEvent {
  final String id;
  final String title;
  final String notes;
  final String location;
  final Timestamp startAt;
  final Timestamp endAt;
  final bool allDay;
  final String? categoryId;

  CalendarEvent({
    required this.id,
    required this.title,
    required this.notes,
    required this.location,
    required this.startAt,
    required this.endAt,
    required this.allDay,
    this.categoryId,
  });

  factory CalendarEvent.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return CalendarEvent(
      id: doc.id,
      title: d['title'] ?? '',
      notes: d['notes'] ?? '',
      location: d['location'] ?? '',
      startAt: d['startAt'] as Timestamp,
      endAt: d['endAt'] as Timestamp,
      allDay: d['allDay'] ?? false,
      categoryId: d['categoryId'],
    );
  }

  Map<String, dynamic> toMap() => {
    'title': title,
    'notes': notes,
    'location': location,
    'startAt': startAt,
    'endAt': endAt,
    'allDay': allDay,
    'categoryId': categoryId,
  };
}
