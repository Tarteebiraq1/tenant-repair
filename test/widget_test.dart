import 'package:flutter_test/flutter_test.dart';
import 'package:tenant_repair/core/format.dart';
import 'package:tenant_repair/data/models.dart';
import 'package:tenant_repair/data/seed.dart';
import 'package:tenant_repair/data/store.dart';

void main() {
  test('number formatting', () {
    expect(fmtNum(140000), '140,000');
    expect(fmtNum(500), '500');
  });

  test('iraqi phone validation', () {
    expect(AppStore.validPhone('0770 412 8835'), isTrue);
    expect(AppStore.validPhone('+964 770 412 8835'), isTrue);
    expect(AppStore.validPhone('123'), isFalse);
  });

  test('password hashing', () {
    final s = newSalt();
    expect(hashPass('123456', s), hashPass('123456', s));
    expect(hashPass('123456', s) == hashPass('654321', s), isFalse);
  });

  test('seed data is consistent', () {
    final seed = Seed(DateTime(2026, 12, 6, 18));
    final reqs = seed.requests();
    final review = reqs.firstWhere((r) => r.id == 1045);
    expect(review.status, 'review');
    expect(review.total, 140000);
    expect(reqs.where((r) => r.status == 'pending').length, 2);
    expect(seed.users().where((u) => u.role == Role.tech).length, 4);
  });
}
