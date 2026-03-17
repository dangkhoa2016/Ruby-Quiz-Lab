require 'rails_helper'

RSpec.describe ApplicationHelper, type: :helper do
  describe '#admin_current_heading' do
    before do
      allow(helper).to receive(:controller_name).and_return('topics')
      allow(helper).to receive(:action_name).and_return('show')
    end

    it 'prefers page_heading when present' do
      helper.content_for(:page_heading, 'Custom Heading')
      helper.content_for(:page_title, 'Page Title')

      expect(helper.admin_current_heading).to eq('Custom Heading')
    end

    it 'falls back to page_title when page_heading is absent' do
      helper.content_for(:page_title, 'Topic Details')

      expect(helper.admin_current_heading).to eq('Topic Details')
    end

    it 'falls back to admin_page_heading when content blocks are absent' do
      expect(helper.admin_current_heading).to eq(helper.admin_page_heading)
    end
  end

  describe '#admin_breadcrumbs' do
    before do
      allow(helper).to receive(:controller_name).and_return('topics')
      allow(helper).to receive(:action_name).and_return('show')
    end

    it 'uses page_title as current breadcrumb label when provided' do
      helper.content_for(:page_title, 'Topic Details')

      crumbs = helper.admin_breadcrumbs

      expect(crumbs.size).to eq(3)
      expect(crumbs.last[:label]).to eq('Topic Details')
      expect(crumbs.last[:path]).to be_nil
    end

    it 'returns dashboard-only breadcrumb for dashboard index' do
      allow(helper).to receive(:controller_name).and_return('dashboard')
      allow(helper).to receive(:action_name).and_return('index')

      crumbs = helper.admin_breadcrumbs

      expect(crumbs.size).to eq(1)
      expect(crumbs.first[:path]).to be_nil
    end
  end
end
