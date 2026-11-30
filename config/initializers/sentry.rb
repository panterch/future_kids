# frozen_string_literal: true

# Sentry: errors, performance tracing and logs of web requests, rake tasks and
# runner commands (so also the scheduled jobs). The browser side is set up by the layout and app/javascript/sentry.js.
#
# The DSN is read from the SENTRY_DSN environment variable and never committed:
# without it nothing is sent, so development and tests report only when it is
# set explicitly. Events are tagged with SENTRY_ENVIRONMENT, or else the Rails
# environment. See DEPLOYMENT.md.
#
# The data collection defaults are kept: errors and traces carry no request
# bodies, query strings, cookies or IP addresses; of the signed-in user only
# the id and role (ApplicationController#set_sentry_user). The logs carry what Rails
# logs (paths and parameters, filter_parameters applied), without client IPs.
Sentry.init do |config|
  # the Referer header carries the previous page's full URL, query string
  # included (e.g. index filter values), which the defaults don't strip
  config.data_collection.http_headers.request.terms += ['referer']

  # trace every request; lower it if the volume exceeds the Sentry plan. The
  # browser's page loads follow the decision of the request that rendered
  # the page (app/javascript/sentry.js)
  config.traces_sample_rate = 1.0

  # logs: everything written to Rails.logger, at the configured log level,
  # without the client IP of the "Started GET "/path" for <IP> at ..." line
  # Rails writes for every request
  config.enabled_patches << :logger
  config.before_send_log = lambda do |log|
    log.body = log.body.sub(/\A(Started \S+ ".*" for )\S+/, '\1[Filtered]') if log.body.is_a?(String)
    log
  end

  # exceptions the code catches and reports with Rails.error.report/handle to
  # carry on, e.g. a kid the AI review fails on (KidAiReviewer)
  config.rails.register_error_subscriber = true
end
