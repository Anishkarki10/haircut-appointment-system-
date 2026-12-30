import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:haircut_appointment_booking_system/model/user_model.dart';
import 'package:haircut_appointment_booking_system/repo/user_repo.dart';
import 'package:haircut_appointment_booking_system/screens/admin_review_registrations_screen.dart';
import 'package:haircut_appointment_booking_system/viewmodel/registration_review_view_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/user_view_model.dart';
import 'package:haircut_appointment_booking_system/widgets/shared/app_message.dart';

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

    test('rejected barber sees the admin\'s reason', () async {
      repo.users['r'] = barber('r', 'Gita', status: 'rejected')
          .copyWith(rejectionReason: 'Salon address is missing.');
      expect(await vm.login('r@test.com', 'pw', role: 'barber'), isFalse);
      expect(AppMessage.friendlyError(vm.error),
          'Your salon was not approved. Reason: Salon address is missing.');
    });

    test('a rejection saved before reasons existed keeps the old message', () async {
      repo.users['r'] = barber('r', 'Gita', status: 'rejected');
      await vm.login('r@test.com', 'pw', role: 'barber');
      expect(AppMessage.friendlyError(vm.error), contains('Contact support'));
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

    test('US83: the salon that applied first comes first', () async {
      DateTime day(int d) => DateTime.utc(2026, 12, d);
      final repo = FakeUserRepo()
        ..users['a'] = (barber('a', 'Anil')..appliedAt = day(20))
        ..users['b'] = (barber('b', 'Bina')..appliedAt = day(18))
        ..users['c'] = barber('c', 'Chandra'); // signed up before dates were saved
      final vm = RegistrationReviewViewModel(userRepo: repo);
      await vm.loadPending();
      expect(vm.pending.map((u) => u.id), ['c', 'b', 'a']);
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
      expect(repo.users['b']!.rejectionReason, 'Missing salon address');
      expect(vm.pending, isEmpty);
    });

    test('rejection reason survives a load, but is never saved by the owner', () {
      final map = barber('a', 'Ram', status: 'rejected').toMap()
        ..['rejectionReason'] = 'No photo';
      expect(UserModel.fromMap(map).rejectionReason, 'No photo');
      expect(barber('a', 'Ram').copyWith(rejectionReason: 'x').toMap().containsKey('rejectionReason'),
          isFalse);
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

    testWidgets('all caught up shows when it last checked (US #84)', (tester) async {
      await pumpScreen(tester, []);
      expect(find.textContaining('Last checked at'), findsOneWidget);
      expect(find.text('Check again'), findsOneWidget);
    });

    testWidgets('pending count summary and card details (US #83)', (tester) async {
      await pumpScreen(tester, [
        barber('a', 'Anil').copyWith(services: ['haircut', 'beard'], prices: {'beard': 300}),
        barber('b', 'Bina'),
      ]);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('salons waiting for review'), findsOneWidget);
      expect(find.text('2 services · from Rs. 300'), findsOneWidget);
      // Bina chose no services and neither uploaded a photo.
      expect(find.text('Missing: services, photo'), findsOneWidget);
      expect(find.text('Missing: photo'), findsOneWidget);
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

    testWidgets('rejecting needs a reason, then saves it', (tester) async {
      final repo = await pumpScreen(tester, [barber('a', 'Anil')]);
      await tester.tap(find.text('Reject'));
      await tester.pumpAndSettle();
      expect(find.text('Reject Anil Cuts?'), findsOneWidget);

      await tester.tap(find.text('Reject salon'));
      await tester.pumpAndSettle();
      expect(find.text('Tell the salon owner why it was rejected'), findsOneWidget);
      expect(repo.users['a']!.isPending, isTrue);

      await tester.enterText(find.byKey(const Key('rejection-reason')), '  Address is missing.  ');
      await tester.tap(find.text('Reject salon'));
      await tester.pumpAndSettle();
      expect(repo.users['a']!.isRejected, isTrue);
      expect(repo.users['a']!.rejectionReason, 'Address is missing.');
      expect(find.text('Anil Cuts'), findsNothing);
    });

    testWidgets('a quick reason fills in the reason field', (tester) async {
      final repo = await pumpScreen(tester, [barber('a', 'Anil')]);
      await tester.tap(find.text('Reject'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Contact number could not be verified.'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reject salon'));
      await tester.pumpAndSettle();
      expect(repo.users['a']!.rejectionReason, 'Contact number could not be verified.');
    });

    testWidgets('view application shows the details and can approve', (tester) async {
      final repo = await pumpScreen(tester, [
        barber('a', 'Anil').copyWith(services: ['haircut'], prices: {'haircut': 800}),
      ]);
      await tester.tap(find.text('View application'));
      await tester.pumpAndSettle();
      expect(find.text('Application'), findsOneWidget);
      expect(find.text('Owned by Anil Shrestha'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Haircut'), 200);
      expect(find.text('Haircut'), findsOneWidget);
      expect(find.text('Rs. 800'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Approve'));
      await tester.pumpAndSettle();
      expect(find.text('Approve salon?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Approve'));
      await tester.pumpAndSettle();
      expect(repo.users['a']!.isApproved, isTrue);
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
