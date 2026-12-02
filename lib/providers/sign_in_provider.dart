import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/member_accounts.dart';
import '../models/owner.dart';

/// The account being signed in to: found by phone number on the Phone
/// step, used by the Code step and the arrival scene. Kept in memory only.
///
/// It is NOT the signed-in owner yet ([ownerProvider] is). Saving it there
/// too early would make the router jump to Home before the code is entered.
final signInProvider = NotifierProvider<SignInNotifier, Owner?>(
  SignInNotifier.new,
);

class SignInNotifier extends Notifier<Owner?> {
  @override
  Owner? build() => null; // nobody yet

  /// Looks up the account for [phone]. Returns false if our team hasn't
  /// created one (then nothing changes).
  bool findAccount(String phone) {
    final account = MemberAccounts.byPhone(phone);
    if (account == null) return false;
    state = account;
    return true;
  }
}
