# frozen_string_literal: true

require 'requests/acceptance_helper'

feature 'Kid Mentor planning', :js do
  let(:school_zhaw) do
    create(:school, name: 'ZHAW')
  end
  let(:school_primary_school) do
    create(:school, name: 'Primary School X')
  end
  let(:kid) do
    kid = create(:kid)

    kid.schedules.create(day: 1, hour: 16, minute: 0)
    kid.schedules.create(day: 1, hour: 16, minute: 30)
    kid.schedules.create(day: 1, hour: 17, minute: 0)
    kid.schedules.create(day: 1, hour: 17, minute: 30)
    kid.schedules.create(day: 1, hour: 18, minute: 0)
    kid.schedules.create(day: 1, hour: 18, minute: 30)

    kid.schedules.create(day: 2, hour: 15, minute: 0)
    kid.schedules.create(day: 2, hour: 15, minute: 30)
    kid.schedules.create(day: 2, hour: 16, minute: 0)
    kid.schedules.create(day: 2, hour: 16, minute: 30)
    kid.schedules.create(day: 2, hour: 17, minute: 0)
    kid.schedules.create(day: 2, hour: 17, minute: 30)

    kid.schedules.create(day: 3, hour: 15, minute: 30)
    kid.schedules.create(day: 3, hour: 16, minute: 0)
    kid.schedules.create(day: 3, hour: 16, minute: 30)
    kid.schedules.create(day: 3, hour: 17, minute: 0)
    kid.schedules.create(day: 3, hour: 17, minute: 30)
    kid.schedules.create(day: 3, hour: 18, minute: 0)
    kid
  end
  let!(:admin) { create(:admin) }
  let!(:mentor_frederik) do
    mentor = create(:mentor, prename: 'Frederik', name: 'Haller', sex: 'male')
    mentor.schedules.create(day: 1, hour: 14, minute: 0)
    mentor.schedules.create(day: 1, hour: 14, minute: 30)
    mentor.schedules.create(day: 1, hour: 15, minute: 0)
    mentor.schedules.create(day: 1, hour: 15, minute: 30)
    mentor.schedules.create(day: 1, hour: 16, minute: 0)
    mentor.schedules.create(day: 1, hour: 16, minute: 30)
    mentor.schedules.create(day: 2, hour: 14, minute: 0)
    mentor.schedules.create(day: 2, hour: 14, minute: 30)
    mentor.schedules.create(day: 2, hour: 15, minute: 0)
    mentor.schedules.create(day: 2, hour: 15, minute: 30)
    mentor.schedules.create(day: 2, hour: 16, minute: 0)
    mentor.schedules.create(day: 2, hour: 16, minute: 30)
    mentor
  end
  let!(:mentor_melanie) do
    mentor = create(:mentor, prename: 'Melanie', name: 'Rohner', sex: 'female')
    mentor.schedules.create(day: 3, hour: 14, minute: 0)
    mentor.schedules.create(day: 3, hour: 14, minute: 30)
    mentor.schedules.create(day: 3, hour: 15, minute: 0)
    mentor.schedules.create(day: 3, hour: 15, minute: 30)
    mentor.schedules.create(day: 3, hour: 16, minute: 0)
    mentor.schedules.create(day: 3, hour: 16, minute: 30)
    mentor.schedules.create(day: 5, hour: 14, minute: 0)
    mentor.schedules.create(day: 5, hour: 14, minute: 30)
    mentor.schedules.create(day: 5, hour: 15, minute: 0)
    mentor.schedules.create(day: 5, hour: 15, minute: 30)
    mentor.schedules.create(day: 5, hour: 16, minute: 0)
    mentor.schedules.create(day: 5, hour: 16, minute: 30)
    mentor
  end
  let!(:mentor_max) do
    mentor = create(:mentor, prename: 'Max', name: 'Steiner', sex: 'male')
    mentor.schedules.create(day: 1, hour: 17, minute: 0)
    mentor.schedules.create(day: 1, hour: 17, minute: 30)
    mentor.schedules.create(day: 1, hour: 18, minute: 0)
    mentor.schedules.create(day: 1, hour: 18, minute: 30)
    mentor.schedules.create(day: 1, hour: 19, minute: 0)
    mentor.schedules.create(day: 2, hour: 14, minute: 30)
    mentor.schedules.create(day: 2, hour: 15, minute: 0)
    mentor.schedules.create(day: 2, hour: 15, minute: 30)
    mentor.schedules.create(day: 2, hour: 16, minute: 0)
    mentor.schedules.create(day: 2, hour: 16, minute: 30)
    mentor.schedules.create(day: 2, hour: 17, minute: 0)
    mentor.schedules.create(day: 2, hour: 17, minute: 30)
    mentor
  end

  let!(:mentor_sarah) do
    mentor = create(:mentor, prename: 'Sarah', name: 'Koller', sex: 'female')
    mentor.schedules.create(day: 1, hour: 17, minute: 0)
    mentor.schedules.create(day: 1, hour: 17, minute: 30)
    mentor.schedules.create(day: 1, hour: 18, minute: 0)
    mentor.schedules.create(day: 1, hour: 18, minute: 30)
    mentor.schedules.create(day: 1, hour: 19, minute: 0)
    mentor.schedules.create(day: 2, hour: 14, minute: 30)
    mentor.schedules.create(day: 2, hour: 15, minute: 0)
    mentor.schedules.create(day: 2, hour: 15, minute: 30)
    mentor.schedules.create(day: 2, hour: 16, minute: 0)
    mentor.schedules.create(day: 2, hour: 16, minute: 30)
    mentor.schedules.create(day: 2, hour: 17, minute: 0)
    mentor.schedules.create(day: 2, hour: 17, minute: 30)
    mentor
  end

  before { 9.times { |i| create(:mentor, prename: "Filler #{i + 5}", name: 'Other') } }

  background do
    log_in(admin)
    visit show_kid_mentors_schedules_kid_path(id: kid.id)
  end

  describe 'kid-mentor-schedules component' do
    scenario 'has a filter compoment' do
      within('.kid-mentor-schedules') do
        expect(page).to have_css('.filters')
      end
    end

    describe 'filter' do
      describe 'number-of-kids-filter' do
        # frederik has no kid assigned
        # melanie has one primary kid
        let(:mentor_melanie) { super().kids.push create(:kid) }
        # max has one secondary kid
        let(:mentor_max) { super().secondary_kids.push create(:kid) }
        # sarah has both
        let(:mentor_sarah) do
          super().kids.push create(:kid)
          super().secondary_kids.push create(:kid)
        end

        scenario 'initially is set to show only mentors with no kid assigned' do
          val = find(:css, '.filters [name="number_of_kids"]').value
          expect(val).to eq('no-kid')
        end

        scenario 'select only mentors with no kid' do
          select 'keinem Schüler zugewiesen', from: 'number_of_kids'
          within('.kid-mentor-schedules') do
            expect(page).to have_text 'Haller Frederik'
            expect(page).to have_no_text 'Rohner Melanie'
            expect(page).to have_no_text 'Steiner Max'
            expect(page).to have_no_text 'Koller Sarah'
          end
        end

        scenario 'select only mentors with 1 primary kid assigned' do
          select 'nur primärem Schüler zugewiesen', from: 'number_of_kids'
          within('.kid-mentor-schedules') do
            expect(page).to have_no_text 'Haller Frederik'
            expect(page).to have_text 'Rohner Melanie'
            expect(page).to have_no_text 'Steiner Max'
            expect(page).to have_no_text 'Koller Sarah'
          end
        end

        scenario 'select mentors with only one secondary kid assigned' do
          select 'nur sekundärem Schüler', from: 'number_of_kids'
          within('.kid-mentor-schedules') do
            expect(page).to have_no_text 'Haller Frederik'
            expect(page).to have_no_text 'Rohner Melanie'
            expect(page).to have_text 'Steiner Max'
            expect(page).to have_no_text 'Koller Sarah'
          end
        end

        scenario 'show mentors with primary and secondary kid assigned' do
          select 'primärem und sekundärem Schüler', from: 'number_of_kids'
          within('.kid-mentor-schedules') do
            expect(page).to have_no_text 'Haller Frederik'
            expect(page).to have_no_text 'Steiner Max'
            expect(page).to have_no_text 'Rohner Melanie'
            expect(page).to have_text 'Koller Sarah'
          end
        end
      end

      describe 'sex-filter' do
        scenario 'initially is set to show both gender' do
          val = find(:css, '.filters [name="sex"]').value
          expect(val).to eq('')
        end

        scenario 'select only male mentors' do
          select 'Männlich', from: 'sex'
          within('.kid-mentor-schedules') do
            expect(page).to have_text 'Haller Frederik'
            expect(page).to have_no_text 'Rohner Melanie'
            expect(page).to have_text 'Steiner Max'
            expect(page).to have_no_text 'Koller Sarah'
          end
        end

        scenario 'select only female mentors' do
          select 'Weiblich', from: 'sex'
          within('.kid-mentor-schedules') do
            expect(page).to have_no_text 'Haller Frederik'
            expect(page).to have_text 'Rohner Melanie'
            expect(page).to have_no_text 'Steiner Max'
            expect(page).to have_text 'Koller Sarah'
          end
        end
      end

      describe 'mentors-display-filter' do
        it 'shows all the mentors initially' do
          within('.mentors-display-filter') do
            expect(page).to have_text 'Haller Frederik'
            expect(page).to have_text 'Rohner Melanie'
            expect(page).to have_text 'Steiner Max'
            expect(page).to have_text 'Koller Sarah'
          end
        end

        it 'has a button to clear the selection' do
          within('.mentors-display-filter') do
            find('.mentor-picker-clear').click
            expect(page).to have_no_css('.mentor-chip')
          end
          expect(page).to have_no_css('.cell-mentor')
        end

        it 'allows to type in the beginning of a name to select it' do
          within('.mentors-display-filter') do
            find('.mentor-picker-clear').click
            expect(page).to have_no_css('.mentor-chip')
            find('.mentor-picker-search').send_keys('Hall')
            expect(find('.mentor-picker-menu')).to have_text 'Haller Frederik'
            expect(find('.mentor-picker-menu')).to have_no_text 'Steiner Max'
          end
        end

        it 'allows to type in the middle part of a name and picks it with enter' do
          within('.mentors-display-filter') do
            find('.mentor-picker-clear').click
            expect(page).to have_no_css('.mentor-chip')
            find('.mentor-picker-search').send_keys('lanie', :enter)
            expect(page).to have_css('.mentor-chip', count: 1, text: 'Rohner Melanie')
          end
        end

        it 'finds a name with accents without typing them' do
          create(:mentor, prename: 'Zoé', name: 'Müller')
          visit show_kid_mentors_schedules_kid_path(kid)
          find('.mentor-picker-search').send_keys('muller zoe')
          expect(find('.mentor-picker-menu')).to have_text 'Müller Zoé'
        end

        it 'offers a removed mentor last and marks it as seen' do
          within('.mentors-display-filter') do
            find('button[aria-label="Haller Frederik entfernen"]').click
            expect(page).to have_no_css('.mentor-chip', text: 'Haller Frederik')
            find('.mentor-picker-search').click
            option = all('.mentor-picker-menu button').last
            expect(option).to have_text 'Haller Frederik'
            expect(option).to have_css('svg')
            option.click
            expect(page).to have_css('.mentor-chip', text: 'Haller Frederik')
          end
        end

        it 'replaces the first mentor when a further one is picked at the maximum' do
          within('.mentors-display-filter') do
            expect(page).to have_css('.mentor-chip', count: 10)
            find('.mentor-picker-search').click
            all('.mentor-picker-menu button').last.click
            expect(page).to have_no_css('.mentor-chip', text: 'Haller Frederik')
            expect(page).to have_css('.mentor-chip', count: 10)
          end
        end

        it 'closes when the focus moves to a filter' do
          find('.mentor-picker-search').click
          expect(page).to have_css('.mentor-picker-menu')
          find('.filters select', match: :first).send_keys(:tab)
          expect(page).to have_no_css('.mentor-picker-menu')
        end

        it 'opens with the arrow keys and closes with escape' do
          search = find('.mentor-picker-search')
          search.send_keys(:down)
          expect(page).to have_css('.mentor-picker-menu button:focus')
          find('.mentor-picker-menu button:focus').send_keys(:escape)
          expect(page).to have_no_css('.mentor-picker-menu')
        end

        it 'keeps the selection on reload and shows all again on demand' do
          find('button[aria-label="Haller Frederik entfernen"]').click
          expect(page).to have_no_css('.mentor-chip', text: 'Haller Frederik')
          page.refresh
          expect(page).to have_no_css('.mentor-chip', text: 'Haller Frederik')
          click_link 'Alle wählen'
          expect(page).to have_css('.mentor-chip', text: 'Haller Frederik')
        end
      end

      describe 'school-filter' do
        # frederik's kids go to zhaw and to the primary school
        let(:mentor_frederik) do
          kid = create(:kid, school: school_zhaw)
          super().kids.push kid
          kid = create(:kid, school: school_primary_school)
          super().kids.push kid
        end
        # melanie's kids go to the primary school
        let(:mentor_melanie) do
          kid = create(:kid, school: school_primary_school)
          super().kids.push kid
        end
        # max's kid goes to zhaw
        let(:mentor_max) do
          kid = create(:kid, school: school_zhaw)
          super().kids.push kid
        end

        background do
          # we need to select the filter with mentors with primary kids
          select 'nur primärem Schüler zugewiesen', from: 'number_of_kids'
          # sarah has no kid in this spec. Wait until she is gone: the response
          # replaces the filters, and a school selected before that gets lost
          within('.kid-mentor-schedules') { expect(page).to have_no_text 'Koller Sarah' }
        end

        scenario 'initially is set to show mentors of all schools' do
          val = find(:css, '.filters [name="school_id"]').value
          expect(val).to eq('')
        end

        scenario 'select only mentors from zhaw' do
          select school_zhaw.name, from: 'school_id'
          within('.kid-mentor-schedules') do
            expect(page).to have_text 'Haller Frederik'
            expect(page).to have_no_text 'Rohner Melanie'
            expect(page).to have_text 'Steiner Max'
            expect(page).to have_no_text 'Koller Sarah'
          end
        end

        scenario 'select only mentors from the primary school' do
          select school_primary_school.name, from: 'school_id'
          within('.kid-mentor-schedules') do
            expect(page).to have_text 'Haller Frederik'
            expect(page).to have_text 'Rohner Melanie'
            expect(page).to have_no_text 'Steiner Max'
            expect(page).to have_no_text 'Koller Sarah'
          end
          select 'Weiblich', from: 'sex'
          within('.kid-mentor-schedules') do
            expect(page).to have_no_text 'Haller Frederik'
            expect(page).to have_text 'Rohner Melanie'
            expect(page).to have_no_text 'Steiner Max'
            expect(page).to have_no_text 'Koller Sarah'
          end
        end
      end
    end

    it 'follows the chosen color scheme' do
      background = lambda do
        page.evaluate_script("getComputedStyle(document.querySelector('.mentor-chip')).backgroundColor")
      end
      page.execute_script("localStorage.setItem('theme', 'light')")
      page.refresh
      light = background.call
      page.execute_script("localStorage.setItem('theme', 'dark')")
      page.refresh
      expect(page).to have_css('html[data-bs-theme="dark"] .mentor-chip')
      expect(background.call).not_to eq(light)
    end

    it 'leads to the login page when the session has expired' do
      page.driver.browser.cookies.clear
      select 'Weiblich', from: 'sex'
      expect(page).to have_current_path(new_user_session_path)
      expect(page).to have_css('#flash .alert')
      expect(page).to have_button 'Anmelden'
    end

    describe 'timetable' do
      it 'shows all weekdays' do
        within('.timetable') do
          expect(page).to have_text 'Montag'
          expect(page).to have_text 'Dienstag'
          expect(page).to have_text 'Mittwoch'
          expect(page).to have_text 'Donnerstag'
          expect(page).to have_text 'Freitag'
        end
      end

      it 'shows times from 13:00 to 19:00 with 30min intervals' do
        within('.timetable') do
          expect(page).to have_no_text '12:30'
          expect(page).to have_text '13:00'
          expect(page).to have_text '13:30'
          expect(page).to have_text '14:00'
          expect(page).to have_text '18:00'
          expect(page).to have_text '18:30'
          expect(page).to have_text '19:00'
          expect(page).to have_no_text '19:30'
        end
      end

      # monday from 17:00: kid, Max and Sarah are available until 19:00
      it 'offers no booking after the last possible beginning of a meeting' do
        rows = all('.timetable tbody tr').index_by { |row| row.find('th').text }
        expect(rows['17:30']).to have_css('td:first-of-type button.btn-set-date')
        expect(rows['18:00']).to have_css('td.kid-available:first-of-type .cell-mentor')
        expect(rows['18:00']).to have_no_button(class: 'btn-set-date')
        expect(rows['18:00']).to have_css('td:first-of-type .btn-set-date[title*="17:30"]')
      end

      it 'shows a column box per mentor per time if active' do
        within('.timetable') do
          expect(page).to have_css('.cell-mentor', count: 12 * 4)
        end
      end

      scenario 'select female mentors' do
        select 'Weiblich', from: 'sex'
        within('.timetable') do
          expect(page).to have_css('.cell-mentor', count: 24)
        end
      end

      it 'shows maximum 10 mentors' do
        within first('.timetable .time-cell.kid-available') do
          expect(page).to have_css('.column', count: 10)
        end
      end

      scenario 'a set meeting is visually indicated', :modal do
        # TOOD: did not know how to assign the mentor to the kid directly
        # so it just klicks through it

        within('.timetable') do
          message = accept_alert do
            first('.kid-available .cell-mentor .btn-set-date').click
          end
          expect(message).to include('primärer Mentor')
        end
        find('a', text: 'Mentor finden').click

        # Check if meeting is visually indicated
        within('.timetable') do
          expect(page).to have_css('.kid-booked', count: 1)
        end
      end

      describe 'selection of mentors' do
        scenario 'if the kid has no mentor assigned, it will be assign as primary mentor', :modal do
          within('.timetable') do
            message = accept_alert do
              first('.kid-available .cell-mentor .btn-set-date').click
            end
            expect(message).to include('primärer Mentor')
          end
          within('.kid_meeting_day') do
            expect(page).to have_text 'Dienstag'
          end
          within('.kid_meeting_start_at') do
            expect(page).to have_text '15:00'
          end
          within('.kid_meeting_start_at') do
            expect(page).to have_text '15:00'
          end
          within('.kid_mentor') do
            expect(page).to have_text 'Haller, Frederik'
          end
          within('.kid_secondary_mentor') do
            expect(page).to have_text ''
          end
        end

        scenario 'if the kid has already a mentor assigned, it will be assign as secondary mentor', :modal do
          # TOOD: did not know how to assign the mentor to the kid directly
          # so it just klicks through it

          within('.timetable') do
            message = accept_alert do
              first('.kid-available .cell-mentor .btn-set-date').click
            end
            expect(message).to include('primärer Mentor')
          end
          find('a', text: 'Mentor finden').click

          within('.timetable') do
            message = accept_alert do
              first('.kid-available .cell-mentor .btn-set-date').click
            end
            expect(message).to include('Ersatzmentor*in')
          end

          within('.kid_mentor') do
            expect(page).to have_text 'Haller, Frederik'
          end
          within('.kid_secondary_mentor') do
            expect(page).to have_text 'Steiner, Max'
          end
        end

        describe 'if a selected mentor is already in that role for another kid, show an alert' do
          # melanie has primary kid
          let(:mentor_melanie) { super().kids.push create(:kid, name: 'Ende', prename: 'Momo') }
          # max has secondary kid
          let(:mentor_max) { super().secondary_kids.push create(:kid, name: 'Tolkien', prename: 'Pippin') }

          scenario 'the selected mentor is primary mentor for another kid', :modal do
            select 'nur primärem Schüler zugewiesen', from: 'number_of_kids'
            expect(page).to have_css('.mentor-chip', count: 1, text: 'Rohner Melanie')

            within('.timetable') do
              message = accept_alert do
                first('.kid-available .cell-mentor .btn-set-date').click
              end
              expect(message).to include('primärer Mentor')
              expect(message).to include('Ende Momo')
            end
          end

          scenario 'the selected mentor is secondary mentor for another kid', :modal do
            # TOOD: did not know how to assign the mentor to the kid directly
            # so it just klicks through it

            within('.timetable') do
              message = accept_alert do
                first('.kid-available .cell-mentor .btn-set-date').click
              end
              expect(message).to include('primärer Mentor')
            end
            find('a', text: 'Mentor finden').click

            select 'nur sekundärem Schüler', from: 'number_of_kids'
            expect(page).to have_css('.mentor-chip', count: 1, text: 'Steiner Max')

            within('.timetable') do
              message = accept_alert do
                first('.kid-available .cell-mentor .btn-set-date').click
              end
              expect(message).to include('Ersatzmentor*in')
              expect(message).to include('Tolkien Pippin')
            end
          end
        end
      end
    end
  end

  describe 'saving the form above the timetable' do
    scenario 'replaces and clears the mentors of a kid that has both' do
      kid.update!(mentor: mentor_frederik, secondary_mentor: mentor_max)
      visit show_kid_mentors_schedules_kid_path(id: kid.id)

      select 'Koller, Sarah', from: 'kid_mentor_id'
      select '', from: 'kid_secondary_mentor_id'
      click_button 'Speichern'

      expect(page).to have_current_path(kid_path(kid))
      expect(kid.reload).to have_attributes(mentor: mentor_sarah, secondary_mentor: nil)
    end
  end

  describe 'meeting time outside the 30 minute grid' do
    background do
      kid.update!(meeting_day: 2, meeting_start_at: '18:00')
      visit show_kid_mentors_schedules_kid_path(id: kid.id)
    end

    scenario 'is shown and kept when the form is submitted' do
      within('.kid_meeting_start_at') do
        expect(page).to have_select('kid_meeting_start_at', selected: '18:00')
      end

      click_button 'Speichern'

      expect(page).to have_current_path(kid_path(kid))
      expect(kid.reload.meeting_start_at.strftime('%H:%M')).to eq('18:00')
    end
  end
end
