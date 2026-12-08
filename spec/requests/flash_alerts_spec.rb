# frozen_string_literal: true

require 'requests/acceptance_helper'

# Flash messages close themselves after 3 seconds (close_flash_alerts in
# global.js). A flash the user is already closing by hand must be left alone:
# a second Alert#close queues a second removal, which fails on the disposed
# alert once the fade is over.
feature 'flash alerts', :js do
  scenario 'a flash closes itself' do
    log_in(create(:admin))
    expect(page).to have_no_css('#flash .alert', wait: 5)
  end

  scenario 'closing a flash by hand while it closes itself raises no error' do
    log_in(create(:admin))
    # a fade that outlasts the 3 second timer, so the timer fires while the
    # hand-closed alert is still fading out
    page.execute_script("document.querySelector('#flash .alert').style.transitionDuration = '4s'")
    find('#flash .btn-close').click
    expect(page).to have_no_css('#flash .alert', wait: 10)
    # gives an exception thrown after the removal the time to reach the driver
    expect(page).to have_css('#flash')
  end
end
