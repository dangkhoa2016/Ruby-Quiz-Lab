require 'rails_helper'
require 'tmpdir'

RSpec.describe IconHelper, type: :helper do
  before do
    IconHelper::ICON_FILE_CACHE.clear
    IconHelper::ICON_RENDER_CACHE.clear
  end

  describe '#ui_icon' do
    it 'returns empty string when icon markup is blank' do
      allow(helper).to receive(:ui_icon_markup).and_return(nil)

      expect(helper.ui_icon('home')).to eq('')
    end

    it 'uses render cache outside development' do
      allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new('test'))
      allow(helper).to receive(:ui_icon_markup).and_return('<svg></svg>')
      expect(helper).to receive(:ui_render_icon_markup).once.and_return('<svg class="x"></svg>')

      first = helper.ui_icon('home', classes: 'w-5')
      second = helper.ui_icon('home', classes: 'w-5')

      expect(first).to eq('<svg class="x"></svg>')
      expect(second).to eq('<svg class="x"></svg>')
    end

    it 'does not use render cache in development' do
      allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new('development'))
      allow(helper).to receive(:ui_icon_markup).and_return('<svg></svg>')
      expect(helper).to receive(:ui_render_icon_markup).twice.and_return('<svg class="x"></svg>')

      helper.ui_icon('home', classes: 'w-5')
      helper.ui_icon('home', classes: 'w-5')
    end

    it 'logs warning and returns empty string on error' do
      allow(helper).to receive(:ui_icon_markup).and_raise(StandardError.new('boom'))
      allow(Rails.logger).to receive(:warn)

      expect(helper.ui_icon('home')).to eq('')
      expect(Rails.logger).to have_received(:warn).with(/ui_icon failed for home: boom/)
    end
  end

  describe '#ui_icon_markup' do
    it 'returns nil when svg file does not exist' do
      Dir.mktmpdir do |dir|
        stub_const('IconHelper::ICONS_DIR', Pathname.new(dir))
        allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new('test'))

        expect(helper.send(:ui_icon_markup, 'missing')).to be_nil
      end
    end

    it 'caches file reads outside development' do
      Dir.mktmpdir do |dir|
        stub_const('IconHelper::ICONS_DIR', Pathname.new(dir))
        allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new('test'))

        icon_path = Pathname.new(dir).join('home.svg')
        File.write(icon_path, '<svg>one</svg>')

        expect(File).to receive(:read).with(icon_path).once.and_call_original

        first = helper.send(:ui_icon_markup, 'home')
        second = helper.send(:ui_icon_markup, 'home')

        expect(first).to eq('<svg>one</svg>')
        expect(second).to eq('<svg>one</svg>')
      end
    end

    it 'refreshes cached file when mtime changes in development' do
      Dir.mktmpdir do |dir|
        stub_const('IconHelper::ICONS_DIR', Pathname.new(dir))
        allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new('development'))

        icon_path = Pathname.new(dir).join('home.svg')
        File.write(icon_path, '<svg>one</svg>')

        first = helper.send(:ui_icon_markup, 'home')

        sleep 1
        File.write(icon_path, '<svg>two</svg>')
        updated_time = Time.now + 2
        File.utime(updated_time, updated_time, icon_path)

        second = helper.send(:ui_icon_markup, 'home')

        expect(first).to eq('<svg>one</svg>')
        expect(second).to eq('<svg>two</svg>')
      end
    end

    it 'logs warning and returns nil when read fails' do
      Dir.mktmpdir do |dir|
        stub_const('IconHelper::ICONS_DIR', Pathname.new(dir))
        allow(Rails).to receive(:env).and_return(ActiveSupport::StringInquirer.new('test'))

        icon_path = Pathname.new(dir).join('home.svg')
        File.write(icon_path, '<svg>one</svg>')

        allow(File).to receive(:read).with(icon_path).and_raise(StandardError.new('read error'))
        allow(Rails.logger).to receive(:warn)

        expect(helper.send(:ui_icon_markup, 'home')).to be_nil
        expect(Rails.logger).to have_received(:warn).with(/ui_icon_markup failed for home: read error/)
      end
    end
  end

  describe '#ui_render_icon_markup' do
    it 'returns original markup when no classes and no options' do
      markup = '<svg viewBox="0 0 24 24"></svg>'

      result = helper.send(:ui_render_icon_markup, markup)

      expect(result).to eq(markup)
    end

    it 'returns empty string when svg is missing' do
      result = helper.send(:ui_render_icon_markup, '<span></span>', classes: 'w-5')

      expect(result).to eq('')
    end

    it 'appends classes and transforms option keys to html attributes' do
      markup = '<svg class="base"></svg>'

      result = helper.send(:ui_render_icon_markup, markup, classes: 'w-5 h-5', aria_hidden: true, data_testid: 'home-icon')

      expect(result).to include('class="base w-5 h-5"')
      expect(result).to include('aria-hidden="true"')
      expect(result).to include('data-testid="home-icon"')
    end
  end
end
