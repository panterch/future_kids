# frozen_string_literal: true

require 'spec_helper'

describe KidMentorSchedulesSelection do
  let!(:mentors) { create_list(:mentor, 10) + create_list(:mentor, 2) }
  let(:ids) { mentors.map(&:id) }

  def shown_ids(**)
    described_class.new(**).shown.map(&:id)
  end

  describe 'shown' do
    it 'starts with the first ten matching mentors' do
      expect(shown_ids).to eq(ids.first(10))
    end

    it 'is empty when all were removed' do
      expect(shown_ids(mentor_ids: [''])).to eq([])
    end

    it 'keeps the given mentors' do
      expect(shown_ids(mentor_ids: ids.first(10).map(&:to_s))).to eq(ids.first(10))
    end

    it 'adds and removes a mentor' do
      expect(shown_ids(mentor_ids: [ids[0]], add_id: ids[4].to_s)).to eq([ids[0], ids[4]])
      expect(shown_ids(mentor_ids: [ids[0], ids[4]], remove_id: ids[0].to_s)).to eq([ids[4]])
    end

    it 'replaces the first mentor beyond the maximum' do
      expect(shown_ids(mentor_ids: ids.first(10), add_id: ids[11])).to eq(ids[1..9] + [ids[11]])
    end

    it 'ignores inactive and unknown mentors' do
      mentors.first.update!(inactive: true)
      expect(shown_ids(mentor_ids: [ids[0], ids[1], 0])).to eq([ids[1]])
    end
  end

  describe 'options' do
    it 'lists the mentors not shown, those already seen last' do
      selection = described_class.new(mentor_ids: ids[1..9], seen_ids: ids.first(10))
      expect(selection.options.map(&:id)).to eq([ids[10], ids[11], ids[0]])
      expect(selection).to be_seen(mentors.first)
      expect(selection).not_to be_seen(mentors.last)
    end
  end

  describe 'number_of_kids' do
    let(:primary) { mentors[0] }
    let(:secondary) { mentors[1] }
    let(:both) { mentors[2] }

    before do
      create(:kid, mentor: primary)
      create(:kid, secondary_mentor: secondary)
      create(:kid, mentor: both, secondary_mentor: both)
    end

    it 'tells the mentors apart by their assignments' do
      expect(shown_ids(number_of_kids: 'primary-only')).to eq([primary.id])
      expect(shown_ids(number_of_kids: 'secondary-only')).to eq([secondary.id])
      expect(shown_ids(number_of_kids: 'primary-and-secondary')).to eq([both.id])
      expect(shown_ids(number_of_kids: 'no-kid')).to eq(ids[3..])
    end

    it 'combines with the school of the kids and the sex' do
      school = create(:school)
      create(:kid, mentor: primary, school: school)
      create(:kid, mentor: mentors[5])
      filters = { number_of_kids: 'primary-only', school_id: school.id }
      expect(shown_ids(**filters)).to eq([primary.id])
      expect(shown_ids(**filters, sex: 'female')).to eq([])
    end
  end

  describe 'hue_index' do
    it 'gives each mentor a color of its own, whatever the filters' do
      hues = mentors.map { |mentor| described_class.new.hue_index(mentor) }
      expect(hues.uniq.size).to eq(12)
      expect(hues).to all(be_between(0, KidMentorSchedulesSelection::HUES - 1))
      expect(described_class.new(sex: 'female').hue_index(mentors[7])).to eq(hues[7])
    end

    it 'copes with a mentor set inactive in the meantime' do
      selection = described_class.new
      selection.matching
      mentors.first.update!(inactive: true)
      expect { selection.hue_index(mentors.first) }.not_to raise_error
    end
  end
end
