/// The public demo account a client can enter with one tap from the
/// login screen, so trying the store never starts with a sign-up form.
///
/// These credentials are intentionally public (they are also in the
/// README): the account holds no real data and row level security
/// limits it to its own rows like any other customer. It is created
/// and email-confirmed by the project owner on the Supabase project;
/// if it ever stops working, recreate it there with these values.
abstract final class DemoAccount {
  static const String email = 'demo@matjary.app';
  static const String password = 'MatjaryDemo123!';
}
