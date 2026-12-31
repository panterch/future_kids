# frozen_string_literal: true

# No requests to the service with the leaked passwords (devise-pwned_password):
# no password is leaked, unless an example says so
RSpec.configure do |config|
  config.before do
    allow(Pwned::Password).to receive(:new).and_return(instance_double(Pwned::Password, pwned_count: 0))
  end
end
