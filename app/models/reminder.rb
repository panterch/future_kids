# frozen_string_literal: true

class Reminder < ApplicationRecord
  default_scope { order(held_at: :desc, id: :asc) }

  # filters of the reminders index: by the kid's school and the mentor's ects
  filter_scope :filter_by_school_id, ->(id) { joins(kid: [:school]).where(kids: { school_id: id.to_i }) }
  # an unknown ects would be cast to nil and match mentors without ects
  filter_scope :filter_by_ects, lambda { |ects|
    Mentor.ects.key?(ects.to_s) ? joins(:mentor).where(mentor: { ects: }) : none
  }
  scope :active, -> { where(reminders: { acknowledged_at: nil }) }

  belongs_to :mentor
  belongs_to :secondary_mentor, class_name: 'Mentor', optional: true
  belongs_to :kid

  # sends the reminder to the appropriate recipient
  def deliver_mail
    NotificationsMailer.remind(self).deliver_now
    update!(sent_at: Time.zone.now)
  end

  # create a reminder for the given kid and the given time
  #
  # this method does no condition checks if the reminder is really needed from
  # the business point of view.
  #
  # method looks up when the meeting should have been held for the given kid
  # in the week of time and creates a reminder according to these settings
  def self.create_for(kid, time)
    held_at = kid.calculate_meeting_time(time)
    create!(kid:, mentor: kid.mentor, secondary_mentor: kid.secondary_mentor,
            held_at:, week: held_at.strftime('%U'), year: held_at.year,
            recipient: recipient_for(kid))
  end

  # the recipient of the reminder should be the active mentor
  def self.recipient_for(kid)
    active = kid.secondary_active? && kid.secondary_mentor ? kid.secondary_mentor : kid.mentor
    active&.email
  end

  # scans all kids and creates reminders for kids that meet the conditions
  #
  # typically called via cron once a day
  #
  # There are different rules which decide if reminders are created or not.
  # When you have to create reminders for development make sure that you
  # - have mentors assigned to kids
  # - kids have meeting days (best at start of week) and meeting time set
  # - not all journal entries or reminders are there
  # - you pass a parameter time that is a few days after the kids meeting day
  def self.conditionally_create_reminders(time = Time.zone.now)
    logger.info("Beginning reminder run, reference Date #{time}")
    logger.flush

    reminders_created_count =
      Kid.reorder(nil).find_each.count { |kid| create_reminder_reporting_errors(time, kid) }

    # send out admin notification when reminders were created
    # (run async from cron, so delivery can run instantly)
    NotificationsMailer.reminders_created(reminders_created_count).deliver_now if reminders_created_count.positive?

    logger.info(
      "Created #{reminders_created_count} reminders, reference Date #{time}"
    )
    logger.flush

    reminders_created_count
  end

  # a kid that fails is logged and reported (Rails.error, i.e. Sentry), and
  # the run goes on with the others; the next run tries the kid again
  def self.create_reminder_reporting_errors(time, kid)
    conditionally_create_reminder_for_kid(time, kid)
  rescue StandardError => e
    logger.error("[#{kid.id}] reminder failed: #{e.class}: #{e.message}")
    Rails.error.report(e, severity: :error, context: { kid_id: kid.id })
    false
  end

  def self.conditionally_create_reminder_for_kid(time, kid)
    log_preamble = "[#{kid.id}] #{kid.display_name}: "

    logger.info("#{log_preamble} checking journal entries")
    logger.flush

    reason = skip_reason(time, kid)
    reminder = create_for(kid, time) unless reason

    logger.info(log_preamble + (reason || "created reminder [#{reminder.id}]"))
    logger.flush

    reminder
  end

  # why no reminder is needed (or possible) for the kid, nil if one is due
  def self.skip_reason(time, kid)
    if !kid.journal_entry_due?(time)
      'no entry due'
    elsif kid.journal_entry_for_week(time)
      'journal entry present'
    elsif kid.reminder_entry_for_week(time)
      'reminder entry present'
    elsif kid.mentor.nil?
      # a reminder belongs to the kid's mentor (reminders.mentor_id is NOT
      # NULL): for a kid with only a secondary mentor creating one raises,
      # which used to abort the whole run
      'no mentor set'
    end
  end
end
