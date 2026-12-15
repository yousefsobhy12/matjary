# Email confirmation OTP

Matjary is a mobile app, so sign-up confirmation is a 6-digit code,
not a link: sign up -> enter the emailed code -> sign in.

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

## Hosted Supabase configuration

Required live settings:

- `mailer_autoconfirm: false` (email confirmation on)
- `mailer_otp_length: 6`
- Confirmation subject:
  `رمز تأكيد حسابك في متجري | Your Matjary verification code`
- Confirmation template: `supabase/templates/confirmation.html`
  (contains `{{ .Token }}` and no confirmation link)

`supabase/config.toml` carries the same template for local
development.

The template is a designed, table-based HTML email (Matjary indigo /
amber identity, Arabic RTL with a short English summary, inline CSS
for Gmail/Outlook/Apple Mail, dark-mode aware). It deliberately uses
no external images yet: the header shows a text wordmark
(«متجري Matjary») with a monogram tile. When the app logo exists,
replace that header block with a hosted logo image — the exact spot
and a ready `<img>` snippet are marked by the `LOGO PLACEHOLDER`
comment in `supabase/templates/confirmation.html` — then re-apply the
template live.

### Free-plan blocker (checked live 2026-12-15)

This project is on the Supabase free plan with the default email
provider, and Supabase rejects template edits there:
`Email template modification is not available for free tier projects
using the default email provider`. The OTP length and confirmation
settings above are applied, but the hosted template still contains
the default link until a custom SMTP provider is configured. Do not
retest sign-up expecting a code before that step.

Free no-domain option: Gmail SMTP with an app password. The project
owner does this in the dashboards directly; the app password is
never shared in chat or stored in this repo.

1. In the Google account that will send the mail, enable 2-Step
   Verification, then create an App Password named `Supabase`.
2. In Supabase: Authentication -> Emails -> SMTP Settings -> Enable
   custom SMTP:
   - Sender email: that same Gmail address
   - Sender name: `Matjary`
   - Host: `smtp.gmail.com`
   - Port: `587`
   - Username: that same Gmail address
   - Password: the Google App Password
3. Save, then apply the confirmation subject/template above
   (Authentication -> Emails -> Templates -> Confirm sign up, or the
   Management API `mailer_subjects_confirmation` /
   `mailer_templates_confirmation_content` fields).
4. Sign up in the app with a real inbox and confirm the email
   contains a 6-digit code and no confirmation link.

Custom SMTP also lifts the default sender's very low email rate
limit. A verified custom domain with a transactional provider is
the production upgrade when the store gets a domain; it is not
needed for this demo.
