# frozen_string_literal: true

# Error reporting to Sentry, for web requests, rake tasks and runner commands
# (the scheduled jobs, see DEPLOYMENT.md). The DSN is read from the SENTRY_DSN
# environment variable and never committed: without it nothing is sent, so
# development and tests report only when it is set explicitly. Events are
# tagged with SENTRY_ENVIRONMENT, or else the Rails environment.
#
# The data collection defaults are kept on purpose: no request bodies, query
# strings, cookies, IP addresses, SQL or breadcrumbs, as those may contain
# personal data about the kids. No performance tracing.
Sentry.init do |config|
  # the Referer header carries the previous page's full URL, query string
  # included (e.g. index filter values), which the defaults don't strip
  config.data_collection.http_headers.request.terms += ['referer']
end
