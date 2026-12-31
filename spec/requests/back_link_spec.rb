# frozen_string_literal: true

require 'requests/acceptance_helper'

feature 'Link back to the list' do
  let(:school) { create(:school) }
  let(:mentor) { create(:mentor) }
  let(:teacher) { create(:teacher, school: school) }
  let(:principal) { create(:principal, schools: [school]) }
  let!(:kid) { create(:kid, school: school, mentor: mentor, teacher: teacher) }

  scenario 'is shown to admins' do
    log_in(create(:admin))
    [mentor_path(mentor), edit_teacher_path(teacher), kid_path(kid), new_kid_journal_path(kid)].each do |path|
      visit path
      expect(page).to have_link('Zurück zur Liste')
    end
  end

  scenario 'is not shown to mentors, teachers and principals' do
    { mentor => [mentor_path(mentor), teacher_path(teacher), kid_path(kid), new_kid_journal_path(kid)],
      teacher => [edit_teacher_path(teacher), mentor_path(mentor), kid_path(kid),
                  new_kid_termination_assessment_path(kid)],
      principal => [principal_path(principal), teacher_path(teacher), edit_kid_path(kid)] }.each do |user, paths|
      Capybara.reset_sessions!
      log_in(user)
      paths.each do |path|
        visit path
        expect(page).to have_current_path(path)
        expect(page).to have_css('h1')
        expect(page).to have_no_link('Zurück zur Liste')
      end
    end
  end
end
