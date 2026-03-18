require 'rails_helper'

RSpec.describe Topic, type: :model do
  describe "associations" do
    it { is_expected.to have_many(:topic_translations).dependent(:destroy) }
    it { is_expected.to accept_nested_attributes_for(:topic_translations).allow_destroy(true) }
    it { is_expected.to have_many(:questions) }
    it { is_expected.to have_many(:quizzes) }
  end

  describe "validations" do
    subject { build(:topic) }

    it { is_expected.to validate_presence_of(:name_en) }
    it "validates slug uniqueness" do
      create(:topic, slug: "ruby-basics", name_en: "Ruby Basics")
      duplicate_topic = build(:topic, slug: "ruby-basics", name_en: "Another Name")

      expect(duplicate_topic).not_to be_valid
      expect(duplicate_topic.errors.of_kind?(:slug, :taken)).to be(true)
    end

    it { is_expected.to allow_value("valid_slug").for(:slug) }
    it { is_expected.to allow_value("slug-123").for(:slug) }
    it { is_expected.not_to allow_value("Invalid Slug").for(:slug).with_message(I18n.t("activerecord.errors.models.topic.attributes.slug.invalid_slug_format")) }
    it { is_expected.not_to allow_value("slug_with_!").for(:slug).with_message(I18n.t("activerecord.errors.models.topic.attributes.slug.invalid_slug_format")) }

    it "auto-generates slug from English name when slug is blank" do
      topic = build(:topic, slug: nil, name_en: "Ruby Basics")

      topic.validate

      expect(topic.slug).to eq("ruby-basics")
    end

    it "appends numeric suffix when generated slug already exists" do
      create(:topic, slug: "ruby-basics", name_en: "Ruby Basics")
      topic = build(:topic, slug: nil, name_en: "Ruby Basics")

      topic.validate

      expect(topic.slug).to eq("ruby-basics-2")
    end
  end

  describe "#name_for" do
    let(:topic) { create(:topic) }

    context "when translation exists" do
      before do
        Mobility.with_locale(:vi) { topic.update(name: "Toán học") }
        Mobility.with_locale(:en) { topic.update(name: "Math") }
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

    context "when translations are preloaded" do
      it "uses preloaded translations without calling Mobility lookup" do
        Mobility.with_locale(:vi) { topic.update!(name: "Chu de preload") }
        preloaded_topic = Topic.includes(:translations).find(topic.id)

        expect(Mobility).not_to receive(:with_locale)
        expect(preloaded_topic.name_for(:vi)).to eq("Chu de preload")
      end
    end
  end
end
