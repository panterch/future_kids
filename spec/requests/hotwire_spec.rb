# frozen_string_literal: true

require 'requests/acceptance_helper'

feature 'Turbo on every page', :js do
  scenario 'leaves the page alone when going back over an in-page link' do
    journal = create(:journal)
    log_in(create(:admin))
    visit kid_path(journal.kid)
    # a mark that a copy of the page would not have
    page.execute_script('document.body.original = true')

    click_button 'Lernjournale'
    find("a[href='#journal_#{journal.id}']").click
    expect(page).to have_current_path(/#journal_#{journal.id}\z/, url: true)
    page.go_back
    expect(page).to have_no_current_path(/#/, url: true)
    # Turbo replaces the page a moment after the address has changed
    sleep 0.5

    expect(page.evaluate_script('document.body.original')).to be true
  end
end
