# Deployment

## Required settings

- `APP_DOMAIN` (environment variable): the domain of the links in mails, e.g.
  `futurekids.example.org`. Production doesn't start without it.
- `SMTP_ADDRESS`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD` (environment
  variables): the SMTP server mails are sent through, any provider.
  Production doesn't start without them.
- "E-Mail-Adresse der Programmleitung" (site settings): the sender of all
  mails and the recipient of the notifications for the programme management
  (new reminders, important journals, assessments). A new installation
  starts without it; it has to be entered on the first save of the site
  settings, and mails can't be sent before.
- `ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY`,
  `ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY`,
  `ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT` (environment variables): the
  keys that encrypt the secrets of the two-factor authentication and the
  AI token in the database. Generate a set per deployment with
  `bin/rails db:encryption:init`. The app starts without them, but the
  two-factor setup fails, and new users can't get past it. Keep them apart
  from the database backups and never replace them: the stored secrets would
  be unreadable. To check them, run
  `ActiveRecord::Encryption.encryptor.encrypt('test')` in the production
  console; it raises an error when they are missing.

## Two-factor authentication

Mandatory for users created since its introduction, optional for the older
ones. Admins see on a user's page whether it is active (of the admins also on their
list), and make it mandatory on the user's form.

- **Lost phone and recovery codes**: an admin resets it on the user's page. If
  the only admin is locked out, reset it in the console:
  `Admin.find_by(email: '...').reset_two_factor`.
- **Copy of a production database** (e.g. for development): the secrets can't
  be decrypted with other keys, so turn it off for all users of the copy:
  `User.update_all(otp_required_for_login: false, otp_secret: nil,
  otp_backup_codes: [], two_factor_mandatory: false)`.

## Error reporting and monitoring (Sentry)

The app reports to Sentry, configured in `config/initializers/sentry.rb`:

- **Errors** of web requests, rake tasks and `bin/rails runner` commands (so
  also the scheduled jobs), exceptions passed to `Rails.error.report`, and
  JavaScript errors in the browser (`app/javascript/sentry.js`).
- **Tracing** of every request, continued in the browser for the page
  load (Web Vitals, load times of images and other resources).
- **Logs**: everything written to `Rails.logger`, at the configured log level.

Set on each host:

| Variable | Value |
|---|---|
| `SENTRY_DSN` | The DSN of the Sentry project (Project Settings > Client Keys). Never committed. Without it nothing is reported |
| `SENTRY_ENVIRONMENT` | A name for this deployment, e.g. `staging`. Defaults to the Rails environment, so set it whenever several deployments with `RAILS_ENV=production` report to the same project |

Errors and traces carry no request bodies, query strings, cookies or IP
addresses. Of the signed-in user they carry only the id and the role (tag
`role`: Admin, Mentor, Teacher, Principal), so Sentry counts the affected
users of an issue. The logs carry what Rails logs (paths and parameters, with
`filter_parameters` applied), without client IPs.

To check the setup, raise a test error on the host:
`bin/rails runner 'raise "Sentry test"'`.

## Scheduled jobs

Three jobs are part of the business logic. They are **not** triggered
by anything in this repository: each deployment has to schedule them itself,
e.g. with the hosting platform's scheduler or a crontab.

| Rake task | What it does | Suggested time (UTC) | Zurich time |
|---|---|---|---|
| `schedule:send_journals` | Emails each teacher (with `receive_journals`) the journals written in the last 24 hours | 05:00 | 07:00 summer / 06:00 winter |
| `schedule:create_reminders` | Creates missing-journal reminders for mentors and notifies the admins | 22:00 | 00:00 summer / 23:00 winter |
| `schedule:monthly_kid_review` | AI review (summary + signals) of every active kid with a mentor and a new journal since its last review, shown to admins on the kid page. Does nothing unless "KI Nutzung erlauben" is set on the site | 02:00 on the 1st of the month (or daily, see below) | 04:00 summer / 03:00 winter |

The tasks are defined in `lib/tasks/schedule.rake`. `schedule:send_journals`
looks back 24 hours, so it must run exactly once a day; running it twice
sends journals twice, skipping a day loses them.

`schedule:monthly_kid_review` checks itself that it is the 1st of the month
(in Bern time) and does nothing otherwise, so it can also be scheduled daily
by a platform scheduler that has no monthly option, e.g. Heroku Scheduler
daily at 02:00 UTC. A run takes a few hours (about one to two minutes per
kid); a daily Heroku Scheduler job may run up to its interval, so that fits.
Heroku Scheduler doesn't guarantee that a job runs: if a run was missed or
cut off, run it by hand - kids already reviewed are skipped, so running it
again is harmless: `heroku run:detached bin/rails runner
'KidAiReviewer.review_due_kids'` (or `bin/rails runner ...` with cron).

For a host with cron, `config/crontab.example` can be installed as the app
user's crontab. Cron doesn't read shell profiles, so set `SENTRY_DSN` and
`SENTRY_ENVIRONMENT` at the top of the crontab, as in the example. To check
that the jobs report, add a one-off entry running the Sentry test error with
`cd /path/to/future_kids && RAILS_ENV=production bin/rails runner 'raise
"Sentry test from cron"'` and remove it once the error arrived.

### Moving to other hosting

1. Recreate all jobs on the new host.
2. Run each task once by hand and check the logs / emails.
3. Only then remove the jobs from the old host, so that no day is skipped
   or run twice.
