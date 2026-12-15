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
When the app logo exists, swap it in at the template's
`LOGO PLACEHOLDER` marker and re-apply the template live.
