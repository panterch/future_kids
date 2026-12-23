# frozen_string_literal: true

# The mentors shown in the timetable of kids/show_kid_mentors_schedules: the
# filters narrow down which mentors match, and up to MAX_SHOWN of those are
# shown. Built from the page's query params, which hold its whole state.
class KidMentorSchedulesSelection
  include ActiveModel::Model
  include ActiveModel::Attributes

  MAX_SHOWN = 10
  # number of distinct mentor colors, see .mentor-hue-* in application.scss
  HUES = 36

  attribute :number_of_kids, :string, default: 'no-kid'
  attribute :sex, :string
  attribute :school_id, :integer
  # the mentor just picked from or removed in the picker
  attribute :add_id, :integer
  attribute :remove_id, :integer

  # mentor_ids: the mentors shown so far, nil until something was picked
  # seen_ids: all mentors that were shown since the filters last changed
  attr_reader :mentor_ids, :seen_ids

  def mentor_ids=(ids)
    @mentor_ids = ids&.compact_blank&.map(&:to_i)
  end

  def seen_ids=(ids)
    @seen_ids = ids&.compact_blank&.map(&:to_i)
  end

  def filters
    { number_of_kids:, sex:, school_id: }.compact_blank
  end

  def matching
    @matching ||= filtered_mentors.reorder(:id).to_a
  end

  def shown
    @shown ||= (mentor_ids ? picked : matching.first(MAX_SHOWN)).tap { |mentors| preload_timetable(mentors) }
  end

  # the mentors that can be picked, those already looked at come last
  def options
    (matching - shown).partition { |mentor| !seen?(mentor) }.flatten
  end

  def seen?(mentor)
    seen_ids.to_a.include?(mentor.id)
  end

  # seen_ids of the next request
  def next_seen_ids
    seen_ids.to_a | shown.map(&:id)
  end

  # Index of the mentor's color. Counts all active mentors, so that a mentor
  # keeps the color whatever the filters are, and alternates between the
  # halves of the color wheel to set neighbours apart.
  def hue_index(mentor)
    @positions ||= Mentor.active.reorder(:id).ids.each_with_index.to_h
    total = @positions.size
    # 0 for a mentor set inactive by someone else since matching was loaded
    position = @positions.fetch(mentor.id, 0)
    position += total if position.odd?
    (position / 2 * HUES / total.to_f).round % HUES
  end

  private

  # a further mentor beyond MAX_SHOWN replaces the first one
  def picked
    ids = (mentor_ids + [add_id].compact).last(MAX_SHOWN) - [remove_id]
    matching.select { |mentor| ids.include?(mentor.id) }
  end

  def filtered_mentors
    mentors = filter_by_number_of_kids(Mentor.active)
    mentors = mentors.where(sex: sex) if sex.present?
    mentors = mentors.filter_by_school_id(school_id) if school_id
    mentors
  end

  def filter_by_number_of_kids(mentors)
    case number_of_kids
    when 'primary-only' then mentors.with_primary_kid.without_secondary_kid
    when 'secondary-only' then mentors.without_primary_kid.with_secondary_kid
    when 'primary-and-secondary' then mentors.with_primary_kid.with_secondary_kid
    else mentors.without_primary_kid.without_secondary_kid
    end
  end

  def preload_timetable(mentors)
    ActiveRecord::Associations::Preloader.new(records: mentors, associations: %i[schedules kids secondary_kids]).call
  end
end
