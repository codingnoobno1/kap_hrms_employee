/// One rule a new password must meet.
enum PasswordRule {
  minLength('At least 10 characters'),
  upper('An uppercase letter'),
  lower('A lowercase letter'),
  digit('A number'),
  symbol('A symbol');

  const PasswordRule(this.label);

  final String label;

  bool isMetBy(String password) => switch (this) {
        PasswordRule.minLength => password.length >= PasswordPolicy.minLength,
        PasswordRule.upper => password.contains(RegExp('[A-Z]')),
        PasswordRule.lower => password.contains(RegExp('[a-z]')),
        PasswordRule.digit => password.contains(RegExp('[0-9]')),
        PasswordRule.symbol => password.contains(RegExp(r'[^A-Za-z0-9\s]')),
      };
}

/// The server's password rules, checked on the device so mistakes show before submit.
/// The server still has the final say.
abstract final class PasswordPolicy {
  static const minLength = 10;

  static List<PasswordRule> unmetRules(String password) =>
      PasswordRule.values.where((rule) => !rule.isMetBy(password)).toList();
}
