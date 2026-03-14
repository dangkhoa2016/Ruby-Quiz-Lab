require 'rails_helper'

RSpec.describe User, type: :model do
  describe "associations" do
    it { is_expected.to have_many(:quizzes) }
    it { is_expected.to have_many(:user_answers).through(:quizzes) }
    it { is_expected.to have_many(:activity_logs).dependent(:destroy) }
    it { is_expected.to have_one(:user_stat).dependent(:destroy) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:name) }
    
    it "validates inclusion of preferred_locale" do
      user = User.new(preferred_locale: 'fr')
      user.valid?
      expect(user.errors[:preferred_locale]).to include(I18n.t('errors.messages.inclusion'))
      
      valid_locales = %w[vi en ja]
      valid_locales.each do |locale|
        user.preferred_locale = locale
        user.valid?
        expect(user.errors[:preferred_locale]).not_to include(I18n.t('errors.messages.inclusion'))
      end
    end
    
    it "allows nil for preferred_locale" do
       user = User.new(preferred_locale: nil)
       user.valid?
       expect(user.errors[:preferred_locale]).not_to include(I18n.t('errors.messages.inclusion'))
    end
  end

  describe "enums" do
    it { is_expected.to define_enum_for(:role).with_values(admin: 0, content_editor: 1, student: 2) }
    it { is_expected.to define_enum_for(:status).with_values(active: 0, inactive: 1, banned: 2) }
  end
end
