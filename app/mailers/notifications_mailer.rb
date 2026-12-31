# frozen_string_literal: true

class NotificationsMailer < ApplicationMailer
  def self.default_email
    Site.load.notifications_default_email
  end

  # a lambda, so the sender follows the site setting per mail - a plain value
  # is read once when the class loads (a database query at boot) and kept
  # until the next restart
  default from: -> { NotificationsMailer.default_email }

  # Subject can be set in your I18n file at config/locales/en.yml
  # with the following lookup:
  #
  #   en.notifications_mailer.remind.subject
  #
  def remind(reminder)
    @reminder = reminder
    mail to: @reminder.recipient, bcc: Site.load.comment_bcc
  end

  def reminders_created(count)
    @count = count
    mail to: NotificationsMailer.default_email
  end

  def comment_created(comment)
    @site = Site.load
    @comment = comment
    @journal = comment.journal
    @kid = @journal.kid
    mail to: @comment.recipients, bcc: @site.comment_bcc
  end

  def journals_created(to, journals)
    @journals = journals
    mail to: to.email
  end

  def important_journal_created(journal)
    @journal = journal
    recipients = []
    recipients << NotificationsMailer.default_email
    recipients << @journal.kid.admin&.email if @journal.kid.admin
    mail subject: I18n.t('notifications_mailer.important_subject'),
         to: recipients
  end

  def first_year_assessment_created(assessment)
    @assessment = assessment
    mail to: NotificationsMailer.default_email
  end

  def termination_assessment_created(assessment)
    @assessment = assessment
    mail to: NotificationsMailer.default_email
  end

  # tells the user, in case someone else with their password has set it up
  def two_factor_enabled(user)
    @user = user
    mail to: user.email
  end

  # sends out a simple test email
  # NotificationsMailer.test('futurekids@example.com').deliver_later
  def test(to = ENV.fetch('TEST_EMAIL_TO', nil))
    Rails.logger.info "Sending test email from #{NotificationsMailer.default_email} to #{to}"
    mail to: to
  end
end
