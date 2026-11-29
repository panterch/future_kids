# frozen_string_literal: true

# every installation needs the sender of its mails (Site#notifications_default_email)
RSpec.configure do |config|
  config.before do
    Site.load.update!(notifications_default_email: 'Future Kids <futurekids@example.com>')
  end
end
