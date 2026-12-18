import 'package:flutter_test/flutter_test.dart';
import 'package:projectcarsells/data/password_hasher.dart';

void main() {
  test('password hashes are salted and reproducible', () {
    final first = PasswordHasher.hash('Passphrase123!', 'first-salt');
    final same = PasswordHasher.hash('Passphrase123!', 'first-salt');
    final differentSalt = PasswordHasher.hash('Passphrase123!', 'second-salt');

    expect(first, same);
    expect(first, isNot(differentSalt));
    expect(first, isNot(PasswordHasher.hash('different', 'first-salt')));
  });
}
