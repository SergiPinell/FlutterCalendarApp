import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/event.dart';

class EventService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<List<CalendarEvent>> getEvents(String userId, DateTime start, DateTime end) {
    return _db
        .collection('events')
        .where('userId', isEqualTo: userId)
        .where('startAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('startAt', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .orderBy('startAt')
        .snapshots()
        .map((snap) => snap.docs.map((d) => CalendarEvent.fromFirestore(d)).toList());
  }

  Future<void> addEvent(String userId, Map<String, dynamic> event) async {
    final now = Timestamp.now();
    await _db.collection('events').add({
      ...event,
      'userId': userId,
      'createdAt': now,
      'updatedAt': now,
    });
  }

  Future<void> updateEvent(String eventId, Map<String, dynamic> changes) async {
    await _db.collection('events').doc(eventId).update({
      ...changes,
      'updatedAt': Timestamp.now(),
    });
  }

  Future<void> deleteEvent(String eventId) async {
    await _db.collection('events').doc(eventId).delete();
  }
}
