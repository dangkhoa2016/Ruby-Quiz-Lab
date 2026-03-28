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

    it 'returns only hierarchy breadcrumbs without current page label' do
      helper.content_for(:page_title, 'Topic Details')

      crumbs = helper.admin_breadcrumbs

      expect(crumbs.size).to eq(2)
      expect(crumbs.first[:path]).to eq(helper.admin_root_path)
      expect(crumbs.last[:label]).to eq(helper.admin_section_label)
    end

    it 'returns no breadcrumbs for dashboard index' do
      allow(helper).to receive(:controller_name).and_return('dashboard')
      allow(helper).to receive(:action_name).and_return('index')

      crumbs = helper.admin_breadcrumbs

      expect(crumbs).to eq([])
    end
  end

  describe '#quiz_locale_tab_state' do
    it 'uses the current locale when it is available in the quiz tabs' do
      quiz = build_stubbed(:quiz, locale: 'ja')

      I18n.with_locale(:en) do
        state = helper.quiz_locale_tab_state(quiz)

        expect(state[:locales]).to include('vi', 'en', 'ja')
        expect(state[:active_locale]).to eq('en')
        expect(state[:active_tab_index]).to eq(state[:locales].index('en'))
      end
    end

    it 'falls back to the quiz locale when the current locale is unavailable' do
      quiz = build_stubbed(:quiz, locale: 'ja')

      allow(I18n).to receive(:available_locales).and_return(%i[vi ja])
      allow(I18n).to receive(:locale).and_return(:en)

      state = helper.quiz_locale_tab_state(quiz)

      expect(state).to eq(
        locales: %w[vi ja],
        active_locale: 'ja',
        active_tab_index: 1
      )
    end
  end
end
