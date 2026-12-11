---
name: user-notifications
title: User notifications
area: practices
version: 1.0.0
target: skill
description: "User-facing notifications by e-mail, SMS, push and in-app: preferences and opt-out, localized templates, safe content, deduplication, rate limits, asynchronous idempotent sending and delivery tracking. Use when adding or changing a notification, its template, channel or sending pipeline."
requires: []
conflicts: []
stages: [story, tech-spec, plan, implement, code-review, tests]
detect: ["SendGrid", "Twilio", "FirebaseAdmin", "Microsoft.Azure.NotificationHubs", "MailKit", "Notifications"]
---

# User notifications

How messages reach users without spamming them, leaking data or sending twice.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `quiet_hours` | Hold non-critical notifications during quiet hours? | yes / no | yes (respects users; critical ones still go out) |
| `quiet_window` | Default quiet window in the user's time zone | 22:00-08:00 / other | 22:00-08:00 |
| `channel_fallback` | Use another channel when delivery fails? | none / critical-only / all | critical-only (important messages arrive, no spam) |
| `max_per_day` | Most non-critical notifications per user per day | 5 / 10 / other | 10 |

## Rules

- Register every notification type with its category (transactional, operational or marketing), urgency (critical or normal), channels and preference key.
- Check the user's preferences and opt-outs at send time, not when queuing. Mandatory types (security, legal) are marked as such.
- In marketing e-mail, include a visible unsubscribe link and one-click unsubscribe headers (`List-Unsubscribe` with an HTTPS URI and `List-Unsubscribe-Post: List-Unsubscribe=One-Click`, RFC 8058), and honour opt-outs promptly. Consent and unsubscribe laws differ by country; have legal confirm them.
- Authenticate sending domains with SPF, DKIM and DMARC.
- Render from localized, versioned templates in the user's language and time zone (see `localization`); encode user-supplied values.
- Keep secrets and sensitive data out of content (passwords, full account or card numbers, health data); link to the app instead. Access links are signed, short-lived and single-use.
- Send asynchronously: the business transaction records the request through the outbox or a queue (see `outbox`, `messaging`), and a worker sends it. Never call a provider inside a request or database transaction.
- Make sending idempotent with a deterministic notification ID (event, type, recipient, channel), checked before sending and passed to providers that accept an idempotency key (see `idempotency`).
- Deduplicate repeats and send at most {{max_per_day}} non-critical notifications per user per day; collapse the rest into a digest.
- (quiet_hours=yes) Hold non-critical notifications during {{quiet_window}} in the user's time zone; send critical ones immediately.
- Track status per notification and channel (queued, sent, delivered, failed, bounced) from provider webhooks, verifying their signatures.
- Suppress addresses after hard bounces or complaints and delete push tokens reported as invalid.
- Retry transient provider failures with backoff; never retry permanent failures.
- (channel_fallback=none) Record a failed delivery; never resend on another channel.
- (channel_fallback=critical-only) Resend a failed critical notification on the user's next enabled channel.
- (channel_fallback=all) Resend any failed notification on the user's next enabled channel.
- Route non-production sending to a test sink or a recipient allow-list.

## Spec inputs

- Notification catalog entries: type, category, urgency, channels, template keys and languages, recipients, preference key and deduplication key.

## Review checklist

- [ ] Preferences and opt-outs are checked at send time.
- [ ] Content is localized and contains no secrets or sensitive data.
- [ ] Sending is asynchronous and idempotent.
- [ ] Rate limits, quiet hours and fallback follow the configuration.
- [ ] Marketing e-mail has a visible unsubscribe link and one-click headers.
- [ ] Delivery status, bounces and invalid tokens are recorded.

## Verification

- Unit tests for preferences, opt-out, rate limits and quiet hours with `FakeTimeProvider` (`Microsoft.Extensions.TimeProvider.Testing`).
- A test handles the same event twice and sends one notification.
- Snapshot tests render every template in every supported language without missing values.
