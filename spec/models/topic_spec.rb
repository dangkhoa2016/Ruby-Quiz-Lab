require 'rails_helper'

RSpec.describe Topic, type: :model do
  describe "associations" do
    it { is_expected.to have_many(:topic_translations).dependent(:destroy) }
  end

  describe "validations" do
    subject { create(:topic) } # Needed for uniqueness validation test
    
    it { is_expected.to validate_presence_of(:slug) }
    it { is_expected.to validate_uniqueness_of(:slug) }
    
    it { is_expected.to allow_value("valid_slug").for(:slug) }
    it { is_expected.to allow_value("slug-123").for(:slug) }
    it { is_expected.not_to allow_value("Invalid Slug").for(:slug).with_message(I18n.t("activerecord.errors.models.topic.attributes.slug.invalid_slug_format")) }
    it { is_expected.not_to allow_value("slug_with_!").for(:slug).with_message(I18n.t("activerecord.errors.models.topic.attributes.slug.invalid_slug_format")) }
  end

  describe "nested attributes" do
    it { is_expected.to accept_nested_attributes_for(:topic_translations).allow_destroy(true) }
  end

  describe "#name_for" do
    let(:topic) { create(:topic) }

    context "when translation exists" do
      before do
        create(:topic_translation, topic: topic, locale: "vi", name: "Toán học")
        create(:topic_translation, topic: topic, locale: "en", name: "Math")
      end

      it "returns the correctly translated name" do
        expect(topic.name_for(:vi)).to eq("Toán học")
        expect(topic.name_for("en")).to eq("Math")
      end
    end

    context "when translation does not exist" do
      it "returns the slug as fallback" do
        expect(topic.name_for(:ja)).to eq(topic.slug)
      end
    end
  end
end
