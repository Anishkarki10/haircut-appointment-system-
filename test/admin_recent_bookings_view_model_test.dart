import 'package:flutter_test/flutter_test.dart';

import 'package:haircut_appointment_booking_system/model/admin_booking.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_recent_bookings_view_model.dart';

import 'admin_dashboard_test.dart' show FakeAdminRepo;

// Booking n was made n minutes before the newest one.
AdminBooking recentBooking(int n, {String status = 'confirmed', String customer = 'Sita', String? id, DateTime? createdAt}) =>
    AdminBooking(
      id: id ?? 'id${n.toString().padLeft(4, '0')}aaaaaaaaaaaaaa',
      shopName: 'Fade Lab',
      customerName: customer,
      service: 'Haircut',
      price: 500,
      date: '2026-12-31',
      startMinute: 600,
      status: status,
      createdAt: createdAt ?? DateTime.utc(2026, 12, 30, 12).subtract(Duration(minutes: n)),
    );

void main() {
  test('loads the newest page, then older ones without repeats', () async {
    final repo = FakeAdminRepo()..recent = [for (var i = 0; i < 70; i++) recentBooking(i)];
    final vm = AdminRecentBookingsViewModel(adminRepo: repo);
    expect(await vm.load(), isTrue);
    expect(vm.bookings.length, AdminRecentBookingsViewModel.pageSize);
    expect(vm.hasMore, isTrue);
    while (vm.hasMore) {
      expect(await vm.loadMore(), isTrue);
    }
    expect(vm.bookings.map((b) => b.id), repo.recent.map((b) => b.id));
  });

  test('two bookings made at the same moment are both shown', () async {
    final same = DateTime.utc(2026, 12, 30, 11);
    final repo = FakeAdminRepo()
      ..recent = [
        for (var i = 0; i < 29; i++) recentBooking(i),
        recentBooking(29, createdAt: same),
        recentBooking(30, createdAt: same),
      ];
    final vm = AdminRecentBookingsViewModel(adminRepo: repo);
    await vm.load();
    await vm.loadMore();
    expect(vm.bookings.length, 31);
    expect(vm.hasMore, isFalse);
  });

  test('narrows by status and search together', () async {
    final repo = FakeAdminRepo()
      ..recent = [
        recentBooking(0, status: 'cancelled'),
        recentBooking(1, status: 'cancelled', customer: 'Hari'),
        recentBooking(2, customer: 'Hari'),
      ];
    final vm = AdminRecentBookingsViewModel(adminRepo: repo);
    await vm.load();
    vm.setStatus('cancelled');
    expect(vm.visible.length, 2);
    vm.search('hari');
    expect(vm.visible.single.id, repo.recent[1].id);
    vm.setStatus(null);
    expect(vm.visible.length, 2);
  });

  test('finds an older booking only from its full reference', () async {
    final old = recentBooking(9999, id: 'aB3dE9xxxxxxxxxxxxxx');
    final repo = FakeAdminRepo()
      ..recent = [recentBooking(0)]
      ..archived = [old];
    final vm = AdminRecentBookingsViewModel(adminRepo: repo);
    await vm.load();
    vm.search('KT-AB3DE9');
    expect(vm.canFind, isFalse);
    vm.search(old.id);
    expect(vm.canFind, isTrue);
    expect((await vm.find())?.id, old.id);
    vm.search('zzzzzzzzzzzzzzzzzzzz');
    expect(await vm.find(), isNull);
    expect(vm.error, isNull);
  });

  test('a failed load keeps the error, and clear forgets everything', () async {
    final repo = FakeAdminRepo()..recent = [recentBooking(0)];
    final vm = AdminRecentBookingsViewModel(adminRepo: repo);
    await vm.load();
    vm.search('x');
    repo.fail = true;
    expect(await vm.load(), isFalse);
    expect(vm.error, contains('permission-denied'));
    expect(vm.bookings.length, 1);
    vm.clear();
    expect(vm.bookings, isEmpty);
    expect(vm.query, '');
    expect(vm.loaded, isFalse);
  });
}
