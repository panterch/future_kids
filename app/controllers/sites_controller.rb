# frozen_string_literal: true

class SitesController < ApplicationController
  authorize_resource

  # in xlsx format show is a full dump of the site, a normal call redirects to
  # the site wide features
  def show
    return redirect_to edit_site_url unless params[:format] == 'xlsx'

    @kids = Kid.includes(:school, :teacher, :mentor, :secondary_mentor, :admin)
    @mentors = Mentor.includes(:school, :schools, :kids, :secondary_kids)
    @durations_last_month = Mentor.total_durations_last_month_with_coaching
    @kid_mentor_relations = KidMentorRelation.includes(:kid, :mentor, :school)
    @journals = Journal.includes(:kid, :mentor)
    @reviews = Review.includes(:kid)
    @assessments = FirstYearAssessment.includes(:kid, :mentor, :teacher)
    render xlsx: 'show', filename: "futurekids-#{Time.current.strftime('%Y-%m-%d-%H-%M')}.xlsx"
  end

  def edit; end

  def update
    if @site.update(site_params)
      respond_with @site, location: edit_site_url
    else
      render action: :edit
    end
  end

  private

  # the API token field is rendered blank (never pre-filled with the existing
  # value, see the form), so an untouched field must not overwrite the stored
  # token with a blank one
  def site_params
    permitted = params.expect(
      site: %i[footer_address footer_email logo feature_coach
               term_collection_start term_collection_end
               comment_bcc notifications_default_email teachers_can_access_reviews
               kids_schedule_hourly terms_of_use_content
               title school_districts school_subdistricts ai_features_enabled ai_api_base_url ai_api_token ai_model]
    )
    permitted.delete(:ai_api_token) if permitted[:ai_api_token].blank?
    permitted
  end
end
