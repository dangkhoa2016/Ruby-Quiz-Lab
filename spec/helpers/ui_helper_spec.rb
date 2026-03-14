require 'rails_helper'

RSpec.describe UiHelper, type: :helper do
  describe '#ui_class' do
    it 'returns base class when no extra class is provided' do
      expect(helper.ui_class('base')).to eq('base')
    end

    it 'combines base class with extra class' do
      expect(helper.ui_class('base', extra: 'extra')).to eq('base extra')
    end
  end

  describe 'field class helpers' do
    it 'returns expected class names for each helper' do
      expect(helper.ui_label_class).to eq('ui-label')
      expect(helper.ui_help_text_class).to eq('ui-help-text')
      expect(helper.ui_error_text_class).to eq('ui-error-text')
      expect(helper.ui_input_class).to eq('ui-input')
      expect(helper.ui_textarea_class).to eq('ui-textarea')
      expect(helper.ui_select_class).to eq('ui-select')
      expect(helper.ui_checkbox_class).to eq('ui-checkbox')
      expect(helper.ui_radio_class).to eq('ui-radio')
    end

    it 'appends extra classes for each helper' do
      expect(helper.ui_label_class('mb-1')).to eq('ui-label mb-1')
      expect(helper.ui_help_text_class('mt-1')).to eq('ui-help-text mt-1')
      expect(helper.ui_error_text_class('mt-2')).to eq('ui-error-text mt-2')
      expect(helper.ui_input_class('w-full')).to eq('ui-input w-full')
      expect(helper.ui_textarea_class('min-h-40')).to eq('ui-textarea min-h-40')
      expect(helper.ui_select_class('w-60')).to eq('ui-select w-60')
      expect(helper.ui_checkbox_class('rounded')).to eq('ui-checkbox rounded')
      expect(helper.ui_radio_class('accent-red-500')).to eq('ui-radio accent-red-500')
    end
  end

  describe '#ui_input_underline_class' do
    it 'returns the expected base class list' do
      result = helper.ui_input_underline_class

      expect(result).to include('mt-1')
      expect(result).to include('block')
      expect(result).to include('w-full')
      expect(result).to include('focus:ring-indigo-500')
    end

    it 'appends extra classes' do
      expect(helper.ui_input_underline_class('bg-white')).to include('bg-white')
    end
  end

  describe '#ui_button_class' do
    it 'returns primary button classes by default' do
      expect(helper.ui_button_class).to eq('ui-btn ui-btn-primary')
    end

    it 'returns classes for allowed variants' do
      expect(helper.ui_button_class(:primary)).to eq('ui-btn ui-btn-primary')
      expect(helper.ui_button_class(:secondary)).to eq('ui-btn ui-btn-secondary')
      expect(helper.ui_button_class(:danger)).to eq('ui-btn ui-btn-danger')
      expect(helper.ui_button_class(:ghost)).to eq('ui-btn ui-btn-ghost')
    end

    it 'accepts string variant names' do
      expect(helper.ui_button_class('secondary')).to eq('ui-btn ui-btn-secondary')
    end

    it 'appends extra classes' do
      expect(helper.ui_button_class(:danger, extra: 'w-full')).to eq('ui-btn ui-btn-danger w-full')
    end

    it 'raises ArgumentError for unknown variants' do
      expect { helper.ui_button_class(:invalid) }
        .to raise_error(ArgumentError, 'Unknown button variant: invalid. Allowed: primary, secondary, danger, ghost')
    end
  end
end
