import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:haircut_appointment_booking_system/model/user_model.dart';
import 'package:haircut_appointment_booking_system/repo/user_repo.dart';
import 'package:haircut_appointment_booking_system/screens/admin_review_registrations_screen.dart';
import 'package:haircut_appointment_booking_system/viewmodel/registration_review_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/user_view_model.dart';

UserModel barber(String id, String first, {String? status}) => UserModel(
      id: id,
      firstName: first,
      lastName: 'Shrestha',
      contact: '+9779800000000',
      email: '$id@test.com',
      address: 'Kathmandu',
      role: 'barber',
      shopName: '$first Cuts',
      approvalStatus: status,
    );

// Simple in-memory repo so the tests don't touch Firebase.
class FakeUserRepo implements UserRepo {
  final Map<String, UserModel> users = {};
  final Set<String> admins = {};
  String? signedIn;
  bool failUpdates = false;

  @override
  Future<String> login(String email, String password) async {
    final user = users.values.where((u) => u.email == email).firstOrNull;
    final id = user?.id ?? email.split('@').first;
    signedIn = id;
    return id;
  }

  @override
  Future<void> signOut() async => signedIn = null;

  @override
  Future<UserModel> getUserByID(String id) async =>
      users[id] ?? (throw Exception('unable to fetch'));

  @override
  Future<UserModel?> findUserByID(String id) async => users[id];

  @override
  Future<bool> isAdmin(String id) async => admins.contains(id);

  @override
  Future<List<UserModel>> getPendingBarbers() async =>
      users.values.where((u) => u.isBarber && u.isPending).toList();

  @override
  Future<void> setApprovalStatus(String id, String status, {String reason = ''}) async {
    if (failUpdates) throw Exception('permission-denied');
    users[id] = users[id]!.copyWith(approvalStatus: status, rejectionReason: reason);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('UserModel approval status', () {
    test('new barbers start pending, customers approved', () {
      expect(barber('a', 'Ram').isPending, isTrue);
      final customer = UserModel(
          id: 'c', firstName: 'Sita', lastName: 'K', contact: '', email: 'c@test.com');
      expect(customer.isApproved, isTrue);
    });

    test('older barber accounts without a status count as approved', () {
      final map = barber('a', 'Ram').toMap()..remove('approvalStatus');
      map['profilePhoto'] = null;
      expect(UserModel.fromMap(map).isApproved, isTrue);
    });

    test('status survives a save and load', () {
      final map = barber('a', 'Ram', status: 'rejected').toMap();
      expect(UserModel.fromMap(map).isRejected, isTrue);
      expect(barber('a', 'Ram').copyWith(title: 'Owner').isPending, isTrue);
    });
  });

  group('barber login', () {
    late FakeUserRepo repo;
    late UserViewModel vm;

    setUp(() {
      repo = FakeUserRepo();
      vm = UserViewModel(userRepo: repo);
    });

    test('pending barber is blocked and signed out', () async {
      repo.users['p'] = barber('p', 'Hari');
      expect(await vm.login('p@test.com', 'pw', role: 'barber'), isFalse);
      expect(vm.error, contains('barber-pending'));
      expect(repo.signedIn, isNull);
    });

    test('rejected barber is blocked', () async {
      repo.users['r'] = barber('r', 'Gita', status: 'rejected');
      expect(await vm.login('r@test.com', 'pw', role: 'barber'), isFalse);
      expect(vm.error, contains('barber-rejected'));
    });

    test('approved barber can log in', () async {
      repo.users['ok'] = barber('ok', 'Bikash', status: 'approved');
      expect(await vm.login('ok@test.com', 'pw', role: 'barber'), isTrue);
    });
  });

  group('admin login', () {
    test('only accounts on the admin list get in', () async {
      final repo = FakeUserRepo()..admins.add('boss');
      final vm = UserViewModel(userRepo: repo);
      expect(await vm.adminLogin('someone@test.com', 'pw'), isFalse);
      expect(vm.error, contains('not-admin'));
      expect(repo.signedIn, isNull);
      expect(await vm.adminLogin('boss@test.com', 'pw'), isTrue);
      expect(vm.userId, 'boss');
    });
  });

  group('RegistrationReviewViewModel', () {
    late FakeUserRepo repo;
    late RegistrationReviewViewModel vm;

    setUp(() {
      repo = FakeUserRepo()
        ..users['b'] = barber('b', 'Suman')
        ..users['a'] = barber('a', 'Anil')
        ..users['done'] = barber('done', 'Old', status: 'approved');
      vm = RegistrationReviewViewModel(userRepo: repo);
    });

    test('loads only pending barbers, sorted by name', () async {
      expect(await vm.loadPending(), isTrue);
      expect(vm.pending.map((u) => u.id), ['a', 'b']);
    });

    test('approve and reject save the status and leave the list', () async {
      await vm.loadPending();
      expect(await vm.approve('a'), isTrue);
      expect(await vm.reject('b', 'Missing salon address'), isTrue);
      expect(repo.users['a']!.isApproved, isTrue);
      expect(repo.users['b']!.isRejected, isTrue);
      expect(vm.pending, isEmpty);
    });

    test('a failed save keeps the barber in the list', () async {
      await vm.loadPending();
      repo.failUpdates = true;
      expect(await vm.approve('a'), isFalse);
      expect(vm.pending.length, 2);
      expect(vm.error, contains('permission-denied'));
    });
  });

  group('review screen', () {
    Future<FakeUserRepo> pumpScreen(WidgetTester tester, List<UserModel> barbers) async {
      final repo = FakeUserRepo();
      for (final b in barbers) {
        repo.users[b.id] = b;
      }
      await tester.pumpWidget(ChangeNotifierProvider(
        create: (_) => RegistrationReviewViewModel(userRepo: repo),
        child: const MaterialApp(home: AdminReviewRegistrationsScreen()),
      ));
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('shows an empty state when nobody is waiting', (tester) async {
      await pumpScreen(tester, []);
      expect(find.text('All caught up'), findsOneWidget);
    });

    testWidgets('approving a barber asks first, then removes the card', (tester) async {
      final repo = await pumpScreen(tester, [barber('a', 'Anil')]);
      expect(find.text('Anil Cuts'), findsOneWidget);
      expect(find.text('a@test.com'), findsOneWidget);

      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();
      expect(find.text('Approve salon?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Approve'));
      await tester.pumpAndSettle();

      expect(repo.users['a']!.isApproved, isTrue);
      expect(find.text('Anil Cuts'), findsNothing);
      expect(find.text('All caught up'), findsOneWidget);
    });

    testWidgets('cancelling a reject changes nothing', (tester) async {
      final repo = await pumpScreen(tester, [barber('a', 'Anil')]);
      await tester.tap(find.text('Reject'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repo.users['a']!.isPending, isTrue);
      expect(find.text('Anil Cuts'), findsOneWidget);
    });
  });
}
