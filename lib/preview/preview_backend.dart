// Review branch only. In-memory synthetic data; never initialize real Firebase.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class PreviewBackend {
  static const enabled = bool.fromEnvironment('ATOM_FULL_PREVIEW');
  static const uid = 'atom-preview-local';
  static FakeFirebaseFirestore? _localDb;
  static MockFirebaseAuth? _localAuth;
  static FirebaseFirestore get db => enabled ? (_localDb ?? (throw StateError('Preview not seeded'))) : FirebaseFirestore.instance;
  static FirebaseAuth get auth => enabled ? (_localAuth ?? (throw StateError('Preview not seeded'))) : FirebaseAuth.instance;

  static void unavailable(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('External services are disconnected in this local preview.')));
  }
  static Future<void> seed() async {
    if (!enabled || !kDebugMode) throw StateError('Isolated debug preview only');
    _localDb = FakeFirebaseFirestore();
    _localAuth = MockFirebaseAuth(signedIn:true, mockUser: MockUser(uid: uid, displayName:'Alex Morgan', email:'alex@example.invalid', isAnonymous:false));
    final u = db.collection('users').doc(uid);
    await u.set({'uid':uid,'displayName':'Alex Morgan','email':'alex@example.invalid',
      'username':'alex-morgan','publicBaseUrl':'https://portfolio.example.invalid'});
    final projects = [
      ('portfolio','Portfolio website','Web design','React','https://portfolio.example.invalid'),
      ('dashboard','Workspace dashboard','Product design','Flutter','https://workspace.example.invalid'),
      ('planner','Task planner','Mobile app','Flutter','https://planner.example.invalid'),
      ('journal','Travel journal','Web application','Next.js',''),
      ('library','Design system','UI toolkit','TypeScript',''),
    ];
    for (var i=0;i<projects.length;i++) {
      final v=projects[i];
      await u.collection('projects').doc(v.$1).set({'title':v.$2,'category':v.$3,
        'description':'Illustrative project for the local portfolio preview.',
        'fullDescription':'A sample project demonstrating the Atom portfolio editor.',
        'role':'Designer & developer','techStack':[v.$4],
        'imageUrl':'assets/preview/${v.$1}.png','liveLink':v.$5,'githubLink':'',
        'userId':uid,'createdAt':Timestamp.fromDate(DateTime.utc(2026,12,20-i))});
    }
    await u.collection('content').doc('hero').set({'title':'Design and build useful things','subtitle':'Front-end developer & designer','description':'A portfolio of thoughtful digital experiences.'});
    await u.collection('content').doc('about').set({'title':'About me','description':'I design and develop thoughtful digital experiences.'});
  }
}
