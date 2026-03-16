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
      expect(helper.ui_label_class).to include('font-semibold', 'text-gray-800', 'dark:text-gray-200')
      expect(helper.ui_help_text_class).to include('text-sm', 'text-gray-500', 'dark:text-gray-400')
      expect(helper.ui_error_text_class).to include('text-sm', 'text-red-600', 'dark:text-red-400')
      expect(helper.ui_input_class).to include('rounded-xl', 'border-gray-300', 'dark:bg-gray-800')
      expect(helper.ui_textarea_class).to include('rounded-xl', 'border-gray-300', 'dark:bg-gray-800')
      expect(helper.ui_select_class).to include('appearance-none', 'pr-10', 'dark:bg-gray-800')
      expect(helper.ui_checkbox_class).to include('h-4', 'w-4', 'dark:checked:bg-indigo-500')
      expect(helper.ui_radio_class).to include('h-4', 'w-4', 'rounded-full')
    end

    it 'appends extra classes for each helper' do
      expect(helper.ui_label_class('mb-1')).to include('mb-1')
      expect(helper.ui_help_text_class('mt-1')).to include('mt-1')
      expect(helper.ui_error_text_class('mt-2')).to include('mt-2')
      expect(helper.ui_input_class('w-full')).to include('w-full')
      expect(helper.ui_textarea_class('min-h-40')).to include('min-h-40')
      expect(helper.ui_select_class('w-60')).to include('w-60')
      expect(helper.ui_checkbox_class('rounded')).to include('rounded')
      expect(helper.ui_radio_class('accent-red-500')).to include('accent-red-500')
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
      result = helper.ui_button_class

      expect(result).to include('inline-flex', 'cursor-pointer')
      expect(result).to include('bg-indigo-600', 'hover:bg-indigo-700', 'text-white')
    end

    it 'returns classes for allowed variants' do
      expect(helper.ui_button_class(:primary)).to include('bg-indigo-600', 'text-white')
      expect(helper.ui_button_class(:secondary)).to include('bg-white', 'border-gray-300', 'text-gray-700')
      expect(helper.ui_button_class(:danger)).to include('bg-red-600', 'hover:bg-red-700', 'text-white')
      expect(helper.ui_button_class(:ghost)).to include('bg-transparent', 'shadow-none', 'border-none')
    end

    it 'accepts string variant names' do
      expect(helper.ui_button_class('secondary')).to include('bg-white', 'text-gray-700')
    end

    it 'appends extra classes' do
      expect(helper.ui_button_class(:danger, extra: 'w-full')).to include('w-full')
    end

    it 'raises ArgumentError for unknown variants' do
      expect { helper.ui_button_class(:invalid) }
        .to raise_error(ArgumentError, 'Unknown button variant: invalid. Allowed: primary, secondary, danger, ghost')
    end
  end
end
