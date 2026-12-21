# frozen_string_literal: true

# The timetable of kids/show_kid_mentors_schedules
module MentorSchedulesHelper
  def number_of_kids_collection
    [['keinem Schüler zugewiesen', 'no-kid'],
     ['nur primärem Schüler zugewiesen', 'primary-only'],
     ['nur sekundärem Schüler', 'secondary-only'],
     ['primärem und sekundärem Schüler', 'primary-and-secondary']]
  end

  def mentor_sex_collection
    [%w[Männlich male], %w[Weiblich female], %w[Divers diverse]]
  end

  # Rows of the timetable, each with one unsaved Schedule per weekday. Ends
  # with the hour in which the last slot (Schedule.build_week) is over.
  def timetable_rows
    closing_row = (1..5).map { |day| Schedule.new(day: day, hour: Schedule::MAX_HOUR + 1, minute: 0) }
    Schedule.build_week.transpose + [closing_row]
  end

  def slot_time(slot)
    format('%<hour>02d:%<minute>02d', hour: slot.hour, minute: slot.minute)
  end

  # classes that draw consecutive available slots as one block; +previous+ and
  # +following+ are the slots above and below, nil at the edge of the timetable
  def slot_classes(person, slot, previous, following)
    { 'time-available': available?(person, slot),
      'time-first': !available?(person, previous),
      'time-last': !available?(person, following) }
  end

  # to_a, as the association's own include? doesn't find unsaved schedules
  def available?(person, slot)
    person.schedules.to_a.include?(slot)
  end

  # the kid's meeting, no longer marked once there is a secondary mentor too
  def meeting_slot?(kid, slot)
    kid.secondary_mentor_id.nil? && kid.meeting_day == slot.day && kid.human_meeting_start_at == slot_time(slot)
  end

  # why the mentor can't be booked for the slot, nil if they can
  def booking_obstacle(kid, mentor, slot)
    if [kid.mentor_id, kid.secondary_mentor_id].include?(mentor.id)
      'Dieser Mentor ist diesem Kind bereits zugeteilt.'
    elsif kid.mentor_id && kid.secondary_mentor_id
      'Diesem Kind sind bereits Mentor*in und Ersatzmentor*in zugewiesen'
    elsif slot.after_last_meeting?
      "Letztmöglicher Beginn Mentoring: #{Schedule::LAST_MEETING_HOUR}:#{Schedule::LAST_MEETING_MIN}"
    end
  end

  # the kid's attributes to update when the slot is booked: the mentor becomes
  # the secondary mentor if the kid already has a primary one
  def booking_params(kid, mentor, slot)
    { kid: { (kid.mentor_id ? :secondary_mentor_id : :mentor_id) => mentor.id,
             meeting_day: slot.day, meeting_start_at: slot_time(slot) } }
  end

  def booking_label(mentor, slot)
    "Termin mit #{full_name(mentor)} am #{slot_day(slot)} um #{slot_time(slot)} buchen"
  end

  def booking_confirmation(kid, mentor, slot)
    <<~TEXT
      Treffen vereinbaren?

      #{booking_consequence(kid, mentor)}

      Schüler: #{full_name(kid)}
      Mentor: #{full_name(mentor)}
      Zeitpunkt: #{slot_day(slot)} um #{slot_time(slot)}
    TEXT
  end

  def slot_day(slot)
    I18n.t('date.day_names')[slot.day]
  end

  def full_name(person)
    "#{person.name} #{person.prename}"
  end

  private

  def booking_consequence(kid, mentor)
    role = kid.mentor_id ? 'Ersatzmentor*in' : 'primärer Mentor'
    other_kid = (kid.mentor_id ? mentor.secondary_kids : mentor.kids).first
    return "Der Mentor wird dem Schüler als #{role} zugewiesen." unless other_kid

    "Achtung:\nDieser Mentor ist bereits für den Schüler '#{full_name(other_kid)}' als #{role} im Einsatz. " \
      "Trotzdem dem Schüler zuweisen?\n(der Mentor bleibt beiden Schülern zugewiesen)"
  end
end
