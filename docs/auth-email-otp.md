# Email confirmation and password-reset OTP

Matjary is a mobile app, so sign-up confirmation and password
recovery are 6-digit codes, not links: sign up -> enter the emailed
code -> sign in; forgot password -> enter the emailed code + new
password -> sign in with the new password.

## App flow

- `signUp` with email confirmation on returns no session; the app
  opens `/verify-email` for that address.
- The code is verified with Supabase `verifyOTP` (`type: signup`),
  with a 60-second resend cooldown (`resend`, `type: signup`).
- Verification creates a session, which the app signs out again so
  the user lands on sign-in and signs in explicitly.
- If a backend ever returns a session immediately from sign-up
  (confirmation off), the app signs it out and goes to sign-in
  without pretending a code was sent.
- Password recovery uses the same shape: `resetPasswordForEmail`
  (no redirect URL) sends the code, `/reset-password` collects the
  code + new password (60-second resend cooldown), the code is
  verified with `verifyOTP` (`type: recovery`), `updateUser` sets
  the password, and the recovery session is signed out so the user
  lands on sign-in. If saving fails (weak/same password) the
  verified session is kept for the retry, so the consumed code is
  never asked for twice; leaving the screen drops the session.

## Hosted Supabase configuration

Required live settings:

- `mailer_autoconfirm: false` (email confirmation on)
- `mailer_otp_length: 6`
- Confirmation subject:
  `رمز تأكيد حسابك في متجري | Your Matjary verification code`
- Confirmation template: `supabase/templates/confirmation.html`
  (contains `{{ .Token }}` and no confirmation link)
- Recovery subject:
  `رمز إعادة تعيين كلمة المرور في متجري | Your Matjary password reset code`
- Recovery template: `supabase/templates/recovery.html` (same
  design, `{{ .Token }}` once, no recovery link; applied live
  2026-12-16 via `mailer_subjects_recovery` /
  `mailer_templates_recovery_content` and verified byte-for-byte)

`supabase/config.toml` carries the same template for local
development.

The template is a designed, table-based HTML email (Matjary indigo /
amber identity, Arabic RTL with a short English summary, inline CSS
for Gmail/Outlook/Apple Mail, dark-mode aware). The header shows
the Matjary logo (white Fredoka-style M under an amber bag handle
on indigo) beside the «متجري Matjary» wordmark. The logo image is
hosted in the public `product-images` Storage bucket at
`brand/matjary-logo.png` so inboxes can load it; if the logo ever
changes, replace that object and re-apply the template live.

### Live sender: Brevo free SMTP (applied 2026-12-15)

The hosted project sends auth email through Brevo's free SMTP relay
(300 emails/day, no card): host `smtp-relay.brevo.com`, port `587`,
sender name `Matjary`. The SMTP key lives only in Supabase's SMTP
settings — never in this repo or chat. With custom SMTP enabled,
Supabase accepted the designed OTP template above; it was applied
live via the Management API (`mailer_subjects_confirmation` /
`mailer_templates_confirmation_content`) and verified byte-for-byte
against `supabase/templates/confirmation.html` (contains
`{{ .Token }}`, no confirmation link).

`rate_limit_email_sent` is set to 100 emails/hour, comfortably
inside Brevo's 300/day free allowance while still bounding abuse.
The default provider's 2-emails/hour cap no longer applies.

Honest limit: without a custom domain, Brevo sends from its shared
relay identity with the verified Gmail address as the sender, so
deliverability/branding is interim. A verified custom domain with
SPF/DKIM is the production upgrade when the store gets a domain.
The logo header was applied live on 2026-12-15 with the branding
round.
