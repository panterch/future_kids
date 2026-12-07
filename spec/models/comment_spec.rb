# frozen_string_literal: true

require 'spec_helper'

describe Comment do
  it 'addresses no teacher by default, the third one like the others' do
    expect(described_class.new.attributes.values_at('to_teacher', 'to_secondary_teacher', 'to_third_teacher'))
      .to eq([false, false, false])
  end

  context 'default values from last journal comment' do
    before do
      @previous = create(:comment)
      @journal = @previous.journal
      @comment = @journal.comments.build
    end

    it 'determines the previous entry' do
      expect(@comment.previous_comment).to eq(@previous)
    end

    it 'does not set recipients when not present on previous' do
      @comment.initialize_default_values(@journal.mentor)
      expect(@comment.to_teacher).to be(false)
      expect(@comment.to_secondary_teacher).to be(false)
    end

    it 'does set recipients from previous' do
      @previous.update(to_teacher: true,
                       to_secondary_teacher: true,
                       to_third_teacher: true)
      @comment.initialize_default_values(@journal.mentor)
      expect(@comment.to_teacher).to be(true)
      expect(@comment.to_secondary_teacher).to be(true)
      expect(@comment.to_third_teacher).to be(true)
    end

    it 'does set teacher as recipient when creator' do
      @journal.kid.update!(teacher: create(:teacher))
      @comment.initialize_default_values(@journal.kid.teacher)
      expect(@comment.to_teacher).to be(true)
      expect(@comment.to_secondary_teacher).to be(false)
    end

    it 'does set third teacher as recipient when creator' do
      @journal.kid.update!(third_teacher: create(:teacher))
      @comment.initialize_default_values(@journal.kid.third_teacher)
      expect(@comment.to_third_teacher).to be(true)
      expect(@comment.to_teacher).to be(false)
      expect(@comment.to_secondary_teacher).to be(false)
    end
  end

  context 'recipients' do
    before do
      @comment = create(:comment)
      @kid = @comment.journal.kid
      @kid.update!(mentor: @comment.journal.mentor)
    end

    it 'is the mentor' do
      expect(@comment.recipients).to eq([@kid.mentor.email])
    end

    it 'is not the mentor when he is the sender' do
      @comment.created_by = @kid.mentor
      expect(@comment.recipients).not_to include(@kid.mentor.email)
    end

    it 'add the coach when present' do
      @coach = create(:admin)
      @kid.update!(admin: @coach)
      expect(@comment.recipients).to eq([@kid.mentor.email, @coach.email])
    end

    it 'adds the teachers if requested' do
      @kid.update!(teacher: @teacher1 = create(:teacher))
      @kid.update!(secondary_teacher: @teacher2 = create(:teacher))
      @kid.update!(third_teacher: @teacher3 = create(:teacher))
      @comment.update(to_teacher: true,
                      to_secondary_teacher: true,
                      to_third_teacher: true)
      expect(@comment.recipients).to eq([@kid.mentor.email,
                                         @teacher1.email, @teacher2.email, @teacher3.email])
    end

    it 'does not add present teacher if not requested' do
      @kid.update!(teacher: create(:teacher))
      @kid.update!(secondary_teacher: create(:teacher))
      @kid.update!(third_teacher: create(:teacher))
      expect(@comment.recipients).to eq([@kid.mentor.email])
    end

    it 'adds the active principals of the kid school if requested' do
      principal = create(:principal)
      create(:principal, schools: principal.schools, inactive: true)
      @kid.update!(school: principal.schools.first)
      expect(@comment.recipients).to eq([@kid.mentor.email])

      @comment.update(to_principal: true)
      expect(@comment.recipients).to eq([@kid.mentor.email, principal.email])
    end

    it 'skips principals if requested but the kid has no school' do
      @kid.update!(school: nil)
      @comment.update(to_principal: true)
      expect(@comment.recipients).to eq([@kid.mentor.email])
    end

    it 'falls back to the comment bcc when nobody else is left' do
      @comment.created_by = @kid.mentor
      Site.load.update!(comment_bcc: 'bcc@example.com', notifications_default_email: 'default@example.com')
      expect(@comment.recipients).to eq(['bcc@example.com'])
    end
  end

  context 'notification' do
    it 'sends a mail when a comment is created and when it is updated' do
      comment = nil
      expect { comment = create(:comment) }.to change(ActionMailer::Base.deliveries, :size).by(1)
      expect { comment.update!(body: 'changed') }.to change(ActionMailer::Base.deliveries, :size).by(1)
    end

    it 'sends no mail when the save is rolled back' do
      journal = create(:journal)

      expect do
        described_class.transaction(requires_new: true) do
          create(:comment, journal: journal)
          raise ActiveRecord::Rollback
        end
      end.not_to change(ActionMailer::Base.deliveries, :size)
    end
  end
end
