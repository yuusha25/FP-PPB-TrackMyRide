import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService{

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference get users => _db.collection('users');
  CollectionReference get activities => _db.collection('activities');

  // save user info
  Future<void> saveUserInfo(String userId, String email, String name, String vehicleName) {
    return users.doc(userId).set({
      'email': email,
      'name': name,
      'vehicleName': vehicleName,
      'createdAt': Timestamp.now(),
    });
  }

  //create new activity
  Future<String> addActivity({
    required String userId, 
    required String name,
    required double distance, 
    required int duration, 
    required double avgSpeed, 
    required String polyline, 
    required double startLat, 
    required double startLng, 
    required double endLat, 
    required double endLng}) async{
    final docRef = activities.doc();
    await docRef.set({
      'userId': userId,
      'name': name,
      'distance': distance,
      'duration': duration,
      'avgSpeed': avgSpeed,
      'polyline': polyline,
      'startLat': startLat,
      'startLng': startLng,
      'endLat': endLat,
      'endLng': endLng,
      'createdAt': Timestamp.now(),
    });
    return docRef.id;
  }

  // // dummy data
  // Future<void> seedDummyActivities() async {
  //   final List<Map<String, dynamic>> dummyData = [
  //     {
  //       'userId': 'N2neoCwSF1W2UkzSMkBLHh33HN73',
  //       'distance': 12.4,
  //       'duration': 1800,
  //       'avgSpeed': 24.8,
  //       'polyline': '''
  //       [
  //         [-7.2575,112.7521],
  //         [-7.2580,112.7530],
  //         [-7.2590,112.7540],
  //         [-7.2600,112.7550]
  //       ]
  //       ''',
  //       'startLat': -7.2575,
  //       'startLng': 112.7521,
  //       'endLat': -7.2600,
  //       'endLng': 112.7550,
  //       'createdAt': Timestamp.now(),
  //     },
  //     {
  //       'userId': 'USER_ID_HERE',
  //       'distance': 8.7,
  //       'duration': 1200,
  //       'avgSpeed': 26.1,
  //       'polyline': '''
  //       [
  //         [-7.2610,112.7560],
  //         [-7.2620,112.7570],
  //         [-7.2630,112.7580],
  //         [-7.2640,112.7590]
  //       ]
  //       ''',
  //       'startLat': -7.2610,
  //       'startLng': 112.7560,
  //       'endLat': -7.2640,
  //       'endLng': 112.7590,
  //       'createdAt': Timestamp.now(),
  //     },
  //     {
  //       'userId': 'USER_ID_HERE',
  //       'distance': 21.3,
  //       'duration': 3600,
  //       'avgSpeed': 21.3,
  //       'polyline': '''
  //       [
  //         [-7.2650,112.7600],
  //         [-7.2660,112.7610],
  //         [-7.2670,112.7620],
  //         [-7.2680,112.7630]
  //       ]
  //       ''',
  //       'startLat': -7.2650,
  //       'startLng': 112.7600,
  //       'endLat': -7.2680,
  //       'endLng': 112.7630,
  //       'createdAt': Timestamp.now(),
  //     },
  //   ];

  //   for (final activity in dummyData) {
  //     final docRef = activities.doc();

  //     await docRef.set({
  //       'id': docRef.id,
  //       ...activity,
  //     });
  //   }
  // }



  //fetch all activities
  Stream<QuerySnapshot> getActivities(String userId) {
    return activities.where('userId', isEqualTo: userId).orderBy('createdAt', descending: true).snapshots();
  }

  //update activities
  Future<void> updateActivity(String id, String pace, String distance, String speed) {
    return activities.doc(id).update({
      'pace': pace,
      'distance': distance,
      'speed': speed,
      'createdAt': Timestamp.now(),
    });
  }

  //update activity name
  Future<void> updateActivityName(String id, String newName) {
    return activities.doc(id).update({
      'name': newName,
    });
  }

  //delete activities
  Future<void> deleteActivity(String id) {
    return activities.doc(id).delete();
  }

  // Stop Subcolection
  Future<void> addStop(String activityId, DateTime startTime, DateTime endTime, double lat, double lng, String note) async {
    final stopRef = activities.doc(activityId).collection('stops').doc();
    await stopRef.set({
      'id': stopRef.id,
      'startTime': startTime,
      'endTime': endTime,
      'duration': endTime.difference(startTime).inSeconds,
      'lat': lat,
      'lng': lng,
      'note': note,
    });
  }
}