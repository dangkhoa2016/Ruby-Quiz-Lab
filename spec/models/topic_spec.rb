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

    it "rejects duplicate English names" do
      create(:topic, name_en: "Ruby Basics")
      duplicate_topic = build(:topic, slug: nil, name_en: "Ruby Basics")

      expect(duplicate_topic).not_to be_valid
      expect(duplicate_topic.errors.of_kind?(:name_en, :taken)).to be(true)
      expect(duplicate_topic.errors.full_messages_for(:name_en)).to include(
        duplicate_topic.errors.full_message(:name_en, duplicate_topic.errors.generate_message(:name_en, :taken))
      )
    end

    it "rejects duplicate Vietnamese names" do
      create(:topic, name_en: "Ruby Basics", name_vi: "Ruby co ban")
      duplicate_topic = build(:topic, name_en: "Ruby Advanced", name_vi: "Ruby co ban")

      expect(duplicate_topic).not_to be_valid
      expect(duplicate_topic.errors.of_kind?(:name_vi, :taken)).to be(true)
      expect(duplicate_topic.errors.full_messages_for(:name_vi)).to include(
        duplicate_topic.errors.full_message(:name_vi, duplicate_topic.errors.generate_message(:name_vi, :taken))
      )
    end

    it "rejects duplicate Japanese names" do
      create(:topic, name_en: "Ruby Basics", name_ja: "Ruby 入門")
      duplicate_topic = build(:topic, name_en: "Ruby Advanced", name_ja: "Ruby 入門")

      expect(duplicate_topic).not_to be_valid
      expect(duplicate_topic.errors.of_kind?(:name_ja, :taken)).to be(true)
      expect(duplicate_topic.errors.full_messages_for(:name_ja)).to include(
        duplicate_topic.errors.full_message(:name_ja, duplicate_topic.errors.generate_message(:name_ja, :taken))
      )
    end

    it "localizes duplicate messages in Vietnamese" do
      I18n.with_locale(:vi) do
        create(:topic, name_en: "Ruby Basics", name_vi: "Ruby co ban", name_ja: "Ruby 入門")

        duplicate_topic = build(:topic, name_en: "Ruby Basics", name_vi: "Ruby co ban", name_ja: "Ruby 入門 2")
        duplicate_topic.validate
        expect(duplicate_topic.errors.full_messages_for(:name_en)).to include(
          duplicate_topic.errors.full_message(:name_en, duplicate_topic.errors.generate_message(:name_en, :taken))
        )

        duplicate_topic = build(:topic, name_en: "Ruby Advanced", name_vi: "Ruby co ban", name_ja: "Ruby 入門 2")
        duplicate_topic.validate
        expect(duplicate_topic.errors.full_messages_for(:name_vi)).to include(
          duplicate_topic.errors.full_message(:name_vi, duplicate_topic.errors.generate_message(:name_vi, :taken))
        )

        duplicate_topic = build(:topic, name_en: "Ruby Advanced 2", name_vi: "Ruby co ban 2", name_ja: "Ruby 入門")
        duplicate_topic.validate
        expect(duplicate_topic.errors.full_messages_for(:name_ja)).to include(
          duplicate_topic.errors.full_message(:name_ja, duplicate_topic.errors.generate_message(:name_ja, :taken))
        )
      end
    end

    it "localizes duplicate messages in Japanese" do
      I18n.with_locale(:ja) do
        create(:topic, name_en: "Ruby Basics", name_vi: "Ruby co ban", name_ja: "Ruby 入門")

        duplicate_topic = build(:topic, name_en: "Ruby Basics", name_vi: "Ruby co ban 2", name_ja: "Ruby 応用")
        duplicate_topic.validate
        expect(duplicate_topic.errors.full_messages_for(:name_en)).to include(
          duplicate_topic.errors.full_message(:name_en, duplicate_topic.errors.generate_message(:name_en, :taken))
        )
        expect(duplicate_topic.errors.full_messages_for(:name_en)).to include("トピック名（英語）はすでに登録されています")

        duplicate_topic = build(:topic, name_en: "Ruby Advanced", name_vi: "Ruby co ban", name_ja: "Ruby 応用")
        duplicate_topic.validate
        expect(duplicate_topic.errors.full_messages_for(:name_vi)).to include(
          duplicate_topic.errors.full_message(:name_vi, duplicate_topic.errors.generate_message(:name_vi, :taken))
        )
        expect(duplicate_topic.errors.full_messages_for(:name_vi)).to include("トピック名（ベトナム語）はすでに登録されています")

        duplicate_topic = build(:topic, name_en: "Ruby Advanced 2", name_vi: "Ruby co ban 3", name_ja: "Ruby 入門")
        duplicate_topic.validate
        expect(duplicate_topic.errors.full_messages_for(:name_ja)).to include(
          duplicate_topic.errors.full_message(:name_ja, duplicate_topic.errors.generate_message(:name_ja, :taken))
        )
        expect(duplicate_topic.errors.full_messages_for(:name_ja)).to include("トピック名（日本語）はすでに登録されています")
      end
    end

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
      topic = build(:topic, slug: nil, name_en: "Ruby Basics!")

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
