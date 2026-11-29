# frozen_string_literal: true

require 'active_support/core_ext/integer/time'

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Code is not reloaded between requests.
  config.enable_reloading = false

  # Eager load code on boot for better performance and memory savings (ignored by Rake tasks).
  config.eager_load = true

  # Full error reports are disabled.
  config.consider_all_requests_local = false

  # Turn on fragment caching in view templates.
  config.action_controller.perform_caching = true

  # Cache assets for far-future expiry since they are all digest stamped.
  config.public_file_server.headers = { 'cache-control' => "public, max-age=#{1.year.to_i}" }

  # Never compile assets at runtime
  config.assets.compile = false

  # Enable serving of images, stylesheets, and JavaScripts from an asset server.
  # config.asset_host = "http://assets.example.com"

  # Assume all access to the app is happening through a SSL-terminating reverse proxy.
  # config.assume_ssl = true

  # Force all access to the app over SSL, use Strict-Transport-Security, and use secure cookies.
  config.force_ssl = true

  # Skip http-to-https redirect for the default health check endpoint.
  # config.ssl_options = { redirect: { exclude: ->(request) { request.path == "/up" } } }

  # Log to STDOUT with the current request id as a default log tag.
  config.log_tags = [:request_id]
  config.logger   = ActiveSupport::TaggedLogging.logger($stdout)

  # Change to "debug" to log everything (including potentially personally-identifiable information!).
  config.log_level = ENV.fetch('RAILS_LOG_LEVEL', 'info')

  # Prevent health checks from clogging up the logs.
  config.silence_healthcheck_path = '/up'

  # Don't log any deprecations.
  config.active_support.report_deprecations = false

  # No cache store is configured, so Rails uses the file store in tmp/cache. That
  # lives on the local disk of the server: it is not shared between servers and may be
  # emptied on every restart or deploy. The login and password reset rate limits
  # (Users::SessionsController, Users::PasswordsController) count in it, which is fine
  # with one server and one Puma process, as deployed. With several servers each one
  # counts on its own and the limits multiply: switch to a shared store (e.g. Solid
  # Cache) before scaling out.

  # Replace the default in-process and non-durable queuing backend for Active Job.
  # config.active_job.queue_adapter = :resque

  # Ignore bad email addresses and do not raise email delivery errors.
  # Set this to true and configure the email server for immediate delivery to raise delivery errors.
  # config.action_mailer.raise_delivery_errors = false

  if ENV.fetch('MAILGUN_SMTP_LOGIN', nil) && ENV.fetch('MAILGUN_SMTP_PASSWORD', nil) && ENV['APP_DOMAIN']
    ActionMailer::Base.smtp_settings = {
      port: ENV.fetch('MAILGUN_SMTP_PORT', nil),
      address: ENV.fetch('MAILGUN_SMTP_SERVER', nil),
      user_name: ENV.fetch('MAILGUN_SMTP_LOGIN', nil),
      password: ENV.fetch('MAILGUN_SMTP_PASSWORD', nil),
      domain: ENV['APP_DOMAIN'],
      authentication: :plain,
      # mails are sent inside the web request (deliver_now), so a hanging
      # mail server must fail fast instead of running into Heroku's 30s
      # router timeout (Net::SMTP defaults: 30s open, 60s read)
      open_timeout: 5,
      read_timeout: 10
    }
    ActionMailer::Base.delivery_method = :smtp
  else
    # probably required for old hostings
    ActionMailer::Base.delivery_method = :sendmail
  end

  # the domain of the links in mails; required, so a deployment without it
  # fails at boot instead of linking to another installation
  config.action_mailer.default_url_options = {
    host: ENV.fetch('APP_DOMAIN'),
    protocol: 'https'
  }

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation cannot be found).
  config.i18n.fallbacks = true

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Only use :id for inspections in production.
  config.active_record.attributes_for_inspect = [:id]

  # Enable DNS rebinding protection and other `Host` header attacks.
  # config.hosts = [
  #   "example.com",     # Allow requests from example.com
  #   /.*\.example\.com/ # Allow requests from subdomains like `www.example.com`
  # ]
  #
  # Skip DNS rebinding protection for the default health check endpoint.
  # config.host_authorization = { exclude: ->(request) { request.path == "/up" } }

  # Store uploaded files in Google Cloud Storage when configured, otherwise on
  # the local file system (see config/storage.yml).
  config.active_storage.service = if ENV.fetch('GOOGLE_PROJECT_ID', '').present?
                                    :google
                                  else
                                    :local
                                  end
end
