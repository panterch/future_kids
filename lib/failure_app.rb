# frozen_string_literal: true

# Devise remembers the requested page in the session, to return to it after
# signing in. The session is a cookie of at most 4 KB: with a longer address
# (crawlers and scanners send those) the request failed with CookieOverflow.
class FailureApp < Devise::FailureApp
  MAX_RETURN_TO_BYTES = 2.kilobytes

  protected

  def store_location!
    return super if attempted_path.to_s.bytesize <= MAX_RETURN_TO_BYTES

    # reading the location removes it: an earlier one must not take over
    stored_location_for(scope)
  end
end
