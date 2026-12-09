# frozen_string_literal: true

class Teacher < User
  has_many :kids, dependent: :nullify
  has_many :secondary_kids, class_name: 'Kid',
                            foreign_key: 'secondary_teacher_id', inverse_of: :secondary_teacher,
                            dependent: :nullify
  has_many :third_kids, class_name: 'Kid',
                        foreign_key: 'third_teacher_id', inverse_of: :third_teacher,
                        dependent: :nullify
  has_many :first_year_assessments, dependent: :nullify
  has_many :termination_assessments, dependent: :nullify
  belongs_to :school, optional: true

  before_destroy :release_relations
  after_save :release_relations, if: :inactive?

  def todays_journals(not_before = 1.day.ago)
    journals = (kids.active + secondary_kids.active + third_kids.active).map do |kid|
      kid.journals.where('journals.created_at > ?', not_before)
    end
    journals.flatten.compact
  end

  def self.conditionally_send_journals
    not_before = 1.day.ago
    logger.info "Beginning journal deliver run, reference time #{not_before}"
    Teacher.active.where(receive_journals: true).reorder(nil).find_each do |teacher|
      teacher.deliver_todays_journals(not_before)
    end
  end

  def deliver_todays_journals(not_before)
    log_prefix = "[#{id}] #{display_name}:"
    logger.info "#{log_prefix} checking journals"
    journals = todays_journals(not_before)
    if journals.empty?
      logger.info "#{log_prefix} no new journals"
      return
    end
    logger.info "#{log_prefix} sending #{journals.size} journals"
    # since this is run async from cron delivery can run instantly
    NotificationsMailer.journals_created(self, journals).deliver_now
  end

  protected

  # inactive teachers should not be connected to other persons
  def release_relations
    kids.clear
    secondary_kids.clear
    third_kids.clear
  end
end
