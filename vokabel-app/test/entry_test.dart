import 'package:epc_vokabeln/store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('display and lenient matching', () {
    final a = Entry(1, '(to) accomplish', 'x', 'y');
    expect(a.display, 'to accomplish');
    expect(a.matches('accomplish'), isTrue);
    expect(a.matches('To Accomplish '), isTrue);
    expect(a.matches('align'), isFalse);
    expect(Entry(3, '(to assess)', 'x', 'y').display, 'to assess');
    expect(Entry(3, '(to assess)', 'x', 'y').matches('assess'), isTrue);
    expect(Entry(3, 'Lofty (goals)', 'x', 'y').matches('lofty'), isTrue);
    expect(Entry(1, 'time(-)bound', 'x', 'y').display, 'time-bound');
    expect(Entry(1, 'time(-)bound', 'x', 'y').matches('time-bound'), isTrue);
    expect(Entry(2, '(to) wear one’s heart on one’s sleeve', 'x', 'y')
        .matches("wear one's heart on one's sleeve"), isTrue);
  });
}
