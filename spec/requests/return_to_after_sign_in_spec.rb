# frozen_string_literal: true

require 'requests/acceptance_helper'

# Devise remembers the requested page in the session cookie, which holds 4 KB
feature 'Returning to the requested page after signing in' do
  let!(:admin) { create(:admin) }

  def sign_in
    fill_in 'user_email', with: admin.email
    fill_in 'user_password', with: admin.password
    click_button 'Anmelden'
  end

  scenario 'goes back to the requested page' do
    visit kids_path(order_by: 'name')
    sign_in

    expect(page).to have_current_path(kids_path(order_by: 'name'))
  end

  scenario 'forgets a page whose address does not fit the session cookie' do
    visit "#{kids_path}?#{'a&' * 3000}"

    expect(page).to have_current_path(new_user_session_path)
    sign_in
    expect(page).to have_text('Erfolgreich angemeldet')
    expect(page).to have_current_path(root_path)
  end

  scenario 'does not return to an earlier page after a too long address' do
    visit kids_path(order_by: 'name')
    visit "#{kids_path}?#{'a&' * 3000}"
    sign_in

    expect(page).to have_current_path(root_path)
  end

  # '&' takes the most room in the cookie, the JSON serializer escapes it
  scenario 'keeps the longest address it accepts' do
    path = "#{kids_path}?#{'a&' * 1000}"
    visit path
    sign_in

    expect(page).to have_text('Erfolgreich angemeldet')
    expect(page).to have_current_path(path)
  end
end
