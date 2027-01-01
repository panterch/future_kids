# frozen_string_literal: true

require 'spec_helper'

describe ApplicationHelper do
  describe 'can_link_to' do
    it 'asks once per record and keeps the answers of the records apart' do
      readable = create(:mentor)
      hidden = create(:mentor)
      allow(helper).to receive(:can?).with(:read, readable).and_return(true)
      allow(helper).to receive(:can?).with(:read, hidden).and_return(false)

      markup = Array.new(2) { [helper.can_link_to(readable), helper.can_link_to(hidden)] }

      expect(markup).to all(eq([helper.link_to(readable.display_name, readable), hidden.display_name]))
      expect(helper).to have_received(:can?).twice
    end
  end

  describe 'boolean_collection' do
    it 'includes true' do
      expect(helper.boolean_collection).to include('Ja' => true)
    end
  end

  describe 'human date' do
    it 'formats dates' do
      expect(helper.human_date(Date.parse('1980-01-30'))).to eq('30.01.1980')
    end

    it 'guards nil' do
      expect(helper.human_date(nil)).to be_nil
    end
  end

  describe 'nav link' do
    it 'renders on explicit link entry' do
      markup = nav_link('text', '/link')
      expect(markup).to eq('<li class="nav-item"><a class="nav-link" href="/link">text</a></li>')
    end

    it 'renders on convenience link entry' do
      markup = nav_link(:principal)
      expect(markup).to eq('<li class="nav-item"><a class="nav-link" href="/principals">SL/QUIMS</a></li>')
    end

    it 'fallbacks on model name translation if no nav translation set' do
      markup = nav_link(:teacher)
      expect(markup).to eq('<li class="nav-item"><a class="nav-link" href="/teachers">Lehrperson</a></li>')
    end
  end

  describe 'term collection' do
    it 'renders terms' do
      Site.load.update!(term_collection_start: 2011, term_collection_end: 2015)
      expect(term_collection.first).to eq('2011 Frühling')
      expect(term_collection.last).to eq('2015 Herbst')
    end
  end

  describe 'meeting_time_collection' do
    it 'lists the half-hour slots' do
      expect(helper.meeting_time_collection.first).to eq('13:00')
      expect(helper.meeting_time_collection.last).to eq('17:30')
    end

    it 'includes an off-grid current time in sorted position' do
      expect(helper.meeting_time_collection('15:20')).to include('15:20')
      expect(helper.meeting_time_collection('18:00').last).to eq('18:00')
    end

    it 'does not duplicate a time that is already in the list' do
      expect(helper.meeting_time_collection('15:00').count('15:00')).to eq(1)
    end
  end

  describe 'availability badges' do
    it 'covers exactly the statuses a Schedule can have' do
      expect(ApplicationHelper::AVAILABILITY_BADGE_CLASSES.keys.map(&:to_s)).to match_array(Schedule::AVAILABILITY_STATUSES)
    end

    it 'offers a filter option with the translated label per status' do
      expect(helper.availability_collection).to eq(
        [['Noch keine Verfügbarkeit erfasst', 'none'],
         ['Wenig Verfügbarkeit erfasst', 'partial'],
         ['Verfügbarkeit erfasst', 'full']]
      )
    end
  end
end
