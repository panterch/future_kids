# frozen_string_literal: true

class Comment < ApplicationRecord
  # one callback for both: separate after_create_commit/after_update_commit
  # with the same method name would silently keep only the last one
  after_commit :send_notification, on: %i[create update]

  belongs_to :journal
  belongs_to :created_by, class_name: 'User'

  default_scope { order(:id) }
  validates :body, :by, presence: true

  def initialize_default_values(current_user)
    self.created_by = current_user
    self.by ||= current_user.display_name
    copy_recipients_from_previous_comment
    address_writing_teacher(current_user) if current_user.is_a?(Teacher)
  end

  def display_name
    return 'Neuer Kommentar' if new_record?

    if updated_at == created_at
      "Kommentar von #{by} am #{I18n.l(created_at.to_date)} "
    else
      "Kommentar von #{by} zuletzt geändert am #{I18n.l(updated_at.to_date)} "
    end
  end

  # tries to find the last comment on the same journal
  def previous_comment
    return nil unless journal

    journal.reload
    journal.comments.last
  end

  def recipients
    to = [journal.mentor.email, journal.kid.admin&.email, *addressed_teacher_emails, *addressed_principal_emails]

    # do not send emails out to the original creator
    to = to.compact - [created_by&.email]

    # guard against the edge case where no receiver at all for the email
    # is left at all
    to.presence || [fallback_recipient]
  end

  human_text_attributes :body

  protected

  def send_notification
    NotificationsMailer.comment_created(self).deliver_now
  end

  private

  # a new comment goes to the same people as the last one on the journal
  def copy_recipients_from_previous_comment
    previous = previous_comment
    return unless previous

    self.to_teacher = previous.to_teacher
    self.to_secondary_teacher = previous.to_secondary_teacher
    self.to_third_teacher = previous.to_third_teacher
    self.to_principal = previous.to_principal
  end

  # a teacher writing a comment is addressed in their own role, so they get
  # the notifications of later comments too
  def address_writing_teacher(teacher)
    kid = journal.kid
    self.to_teacher ||= (kid.teacher == teacher)
    self.to_secondary_teacher ||= (kid.secondary_teacher == teacher)
    self.to_third_teacher ||= (kid.third_teacher == teacher)
  end

  def addressed_teacher_emails
    kid = journal.kid
    teachers = []
    teachers << kid.teacher if to_teacher?
    teachers << kid.secondary_teacher if to_secondary_teacher?
    teachers << kid.third_teacher if to_third_teacher?
    teachers.compact.map(&:email)
  end

  def addressed_principal_emails
    school = journal.kid.school
    return [] unless to_principal? && school

    school.active_principals.map(&:email)
  end

  def fallback_recipient
    Site.load.comment_bcc.presence || NotificationsMailer.default_email
  end
end
