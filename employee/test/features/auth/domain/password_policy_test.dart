import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/features/auth/domain/password_policy.dart';

void main() {
  test('a strong password meets every rule', () {
    expect(PasswordPolicy.unmetRules('Kapsons#2026'), isEmpty);
  });

  test('reports each unmet rule', () {
    expect(PasswordPolicy.unmetRules('abcdefghij'), [
      PasswordRule.upper,
      PasswordRule.digit,
      PasswordRule.symbol,
    ]);
    expect(PasswordPolicy.unmetRules('Ab1!'), [PasswordRule.minLength]);
  });
}
