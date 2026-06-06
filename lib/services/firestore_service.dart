import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/schedule_model.dart';
import '../models/revenue_model.dart';

class FirestoreService {
  final FirebaseFirestore _db;

  FirestoreService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  // Collection references
  CollectionReference<UserModel> get _users => 
      _db.collection('users').withConverter(
        fromFirestore: (snap, _) => UserModel.fromFirestore(snap),
        toFirestore: (user, _) => user.toFirestore(),
      );

  CollectionReference<ScheduleModel> get _schedules => 
      _db.collection('schedules').withConverter(
        fromFirestore: (snap, _) => ScheduleModel.fromFirestore(snap),
        toFirestore: (schedule, _) => schedule.toFirestore(),
      );

  CollectionReference<RevenueModel> get _revenue => 
      _db.collection('revenue').withConverter(
        fromFirestore: (snap, _) => RevenueModel.fromFirestore(snap),
        toFirestore: (revenue, _) => revenue.toFirestore(),
      );

  // User operations
  Stream<UserModel?> getUserStream(String uid) {
    return _users.doc(uid).snapshots().map((snap) => snap.data());
  }

  Future<void> createUser(UserModel user) async {
    await _users.doc(user.uid).set(user);
  }

  Future<void> updateUserBalance(String uid, double newBalance) async {
    await _users.doc(uid).update({'balance': newBalance});
  }

  // Schedule operations
  Stream<List<ScheduleModel>> getSchedulesForUserStream(
    String userId, 
    DateTime startDate, 
    DateTime endDate,
  ) {
    return _schedules
        .where('userId', isEqualTo: userId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }

  Stream<List<ScheduleModel>> getSchedulesForDayStream(
    String userId, 
    DateTime day,
  ) {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    
    return _schedules
        .where('userId', isEqualTo: userId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('date', isLessThan: Timestamp.fromDate(end))
        .orderBy('startTime')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }

  Future<ScheduleModel?> getScheduleById(String id) async {
    final doc = await _schedules.doc(id).get();
    return doc.data();
  }

  Future<void> createSchedule(ScheduleModel schedule) async {
    await _schedules.doc(schedule.id).set(schedule);
  }

  // Revenue operations
  Stream<RevenueModel?> getRevenueForBranchAndDateStream(
    String branchId, 
    DateTime date,
  ) {
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    
    return _revenue
        .where('branchId', isEqualTo: branchId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('date', isLessThan: Timestamp.fromDate(end))
        .limit(1)
        .snapshots()
        .map((snapshot) => snapshot.docs.firstOrNull?.data());
  }

  Stream<List<RevenueModel>> getRevenueForBranchStream(
    String branchId,
    DateTime startDate,
    DateTime endDate,
  ) {
    return _revenue
        .where('branchId', isEqualTo: branchId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }

  Future<void> createRevenue(RevenueModel revenue) async {
    await _revenue.doc(revenue.id).set(revenue);
  }
}