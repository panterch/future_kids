# frozen_string_literal: true

require 'spec_helper'

describe SchoolsController do
  before do
    sign_in @admin = create(:admin)
  end

  context 'new' do
    it 'renders' do
      get :new
      expect(response).to be_successful
    end

    context 'with rendered views' do
      render_views

      it 'suggests the listed and the used values' do
        Site.load.update!(school_subdistricts: "Uto\nLetzi\n")
        create(:school, subdistrict: 'Waidberg', district: 'Schlieren')
        get :new
        options = ->(id) { response.parsed_body.css("datalist##{id} option").pluck(:value) }
        expect(options.call('districts')).to eq(%w[Schlieren])
        expect(options.call('subdistricts')).to eq(%w[Letzi Uto Waidberg])
      end
    end
  end

  context 'create' do
    it 'redirects on success' do
      post :create, params: { school: { name: 'test school' } }
      expect(School.count).to eq(1)
      expect(response).to be_redirect
    end

    it 'renders again on failure' do
      post :create, params: { school: { name: '' } }
      expect(School.count).to eq(0)
      expect(response).to be_successful
    end
  end

  context 'index' do
    before do
      @school = create(:school)
    end

    it 'renders' do
      get :index
      expect(assigns(:schools)).to eq([@school])
      expect(response).to be_successful
    end

    it 'excludes inactive schools by default' do
      create(:school, inactive: true)
      get :index
      expect(assigns(:schools)).to eq([@school])
    end

    it 'shows only inactive schools when filtered' do
      inactive = create(:school, inactive: true)
      get :index, params: { school: { inactive: '1' } }
      expect(assigns(:schools)).to eq([inactive])
    end

    context 'with rendered views' do
      render_views

      it 'loads the principals of all schools with one query' do
        create(:principal, name: 'Active', schools: [@school])
        create(:principal, name: 'Gone', schools: [create(:school)], inactive: true)
        principal_queries = []
        record_query = lambda do |*, payload|
          principal_queries << payload[:sql] if payload[:sql].include?('principal_school_relations')
        end

        ActiveSupport::Notifications.subscribed(record_query, 'sql.active_record') do
          get :index
        end

        # the join records of all schools; the principals then come by id
        expect(principal_queries.size).to eq(1)
        expect(response.body).to include('Active')
        expect(response.body).not_to include('Gone')
      end
    end
  end

  context 'index filtered by subdistrict' do
    it 'shows only the schools of the subdistrict' do
      uto = create(:school, subdistrict: 'Uto')
      create(:school, subdistrict: 'Letzi')
      create(:school)
      get :index, params: { school: { subdistrict: 'Uto' } }
      expect(assigns(:schools)).to eq([uto])
    end

    context 'with rendered views' do
      render_views

      it 'always offers the subdistrict filter' do
        create(:school)
        get :index
        expect(response.body).to include('Schulkreis')
      end

      it 'keeps a filtered value no school has any more selectable and resettable' do
        create(:school, subdistrict: 'Letzi')
        get :index, params: { school: { subdistrict: 'Uto', district: 'Altstadt' } }
        expect(assigns(:schools)).to be_empty
        expect(response.body).to include('Schulkreis: Uto', 'Schulgemeinde: Altstadt', 'Filter zurücksetzen')
        options = response.parsed_body.css('.filter-menu a').map(&:text)
        expect(options).to include('Letzi', 'Uto', 'Altstadt')
      end
    end
  end

  context 'inactivate via update' do
    before do
      @school = create(:school)
    end

    it 'inactivates a school with no active dependents' do
      put :update, params: { id: @school.id, school: { inactive: '1' } }
      expect(@school.reload.inactive).to be(true)
    end

    it 'blocks inactivation when active kids are present' do
      create(:kid, school: @school)
      put :update, params: { id: @school.id, school: { inactive: '1' } }
      expect(@school.reload.inactive).to be(false)
    end

    it 'blocks inactivation when active teachers are present' do
      create(:teacher, school: @school)
      put :update, params: { id: @school.id, school: { inactive: '1' } }
      expect(@school.reload.inactive).to be(false)
    end
  end

  context 'edit' do
    before do
      @school = create(:school)
    end

    it 'renders' do
      get :edit, params: { id: @school.id }
      expect(assigns(:school)).to eq(@school)
      expect(response).to be_successful
    end
  end

  context 'update' do
    before do
      @school = create(:school)
    end

    it 'redirects on success' do
      put :create, params: { id: @school.id, school: { name: 'updated' } }
      expect(assigns(:school).name).to eq('updated')
      expect(response).to be_redirect
    end

    it 'saves the subdistrict' do
      put :update, params: { id: @school.id, school: { subdistrict: 'Uto' } }
      expect(@school.reload.subdistrict).to eq('Uto')
    end
  end
end
