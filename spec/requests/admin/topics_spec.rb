require 'rails_helper'

RSpec.describe "Admin::Topics", type: :request do
  let(:admin) { create(:user, role: :admin) }
  let(:student) { create(:user, role: :student) }

  describe "Access Control" do
    it "redirects students to root" do
      sign_in student
      get admin_topics_path
      expect(response).to redirect_to(root_path)
    end

    it "allows admins to view topics" do
      sign_in admin
      get admin_topics_path
      expect(response).to have_http_status(:success)
    end
  end

  describe "CRUD" do
    before { sign_in admin }

    it "shows topic details" do
      topic = create(:topic, slug: "ruby-topic", name_vi: "Ruby cơ bản")

      get admin_topic_path(topic)

      expect(response).to have_http_status(:success)
      expect(response.body).to include("ruby-topic")
    end

    it "creates a topic with translations" do
      expect {
        post admin_topics_path, params: {
          topic: { slug: "new-topic", name_vi: "Cơ bản", name_en: "Basic", name_ja: "基本" }
        }
      }.to change(Topic, :count).by(1)
      
      topic = Topic.last
      expect(topic.slug).to eq("new-topic")
      expect(topic.name_vi).to eq("Cơ bản")
      expect(topic.name_en).to eq("Basic")
      expect(topic.name_ja).to eq("基本")
      
      expect(response).to redirect_to(admin_topics_path)
    end

    it "updates a topic" do
      topic = create(:topic, slug: "old", name_vi: "Cũ")
      patch admin_topic_path(topic), params: {
        topic: { slug: "new-slug", name_vi: "Mới" }
      }
      topic.reload
      expect(topic.slug).to eq("new-slug")
      expect(topic.name_vi).to eq("Mới")
    end

    it "deletes a topic without questions" do
      topic = create(:topic)
      expect {
        delete admin_topic_path(topic)
      }.to change(Topic, :count).by(-1)
    end

    it "prevents deleting a topic with questions" do
      topic = create(:topic)
      create(:question, topic: topic)
      
      expect {
        delete admin_topic_path(topic)
      }.not_to change(Topic, :count)
      
      expect(flash[:alert]).to be_present
    end
  end

  describe "GET /admin/topics/options" do
    context "when current user is not admin" do
      it "redirects student to root" do
        sign_in student

        get options_admin_topics_path, params: { q: "ruby" }

        expect(response).to redirect_to(root_path)
      end
    end

    context "when current user is admin" do
      before { sign_in admin }

      it "returns paginated JSON payload" do
        create_list(:topic, 25)

        get options_admin_topics_path, params: { page: 1 }

        expect(response).to have_http_status(:success)
        payload = JSON.parse(response.body)
        expect(payload).to include("items", "pagination")
        expect(payload["items"].size).to eq(20)
        expect(payload.dig("pagination", "has_next")).to eq(true)
        expect(payload.dig("pagination", "next_page")).to eq(2)
      end

      it "filters by slug or translation name with case-insensitive matching" do
        topic_slug_match = create(:topic, slug: "ruby-arrays", name_en: "Ruby Arrays")
        topic_name_match = create(:topic, slug: "collections", name_en: "Array Collections")
        topic_non_match = create(:topic, slug: "sql-basics", name_en: "SQL Basics")

        get options_admin_topics_path, params: { q: "ArRaY" }

        expect(response).to have_http_status(:success)
        payload = JSON.parse(response.body)
        returned_ids = payload.fetch("items").map { |item| item.fetch("id") }

        expect(returned_ids).to include(topic_slug_match.id, topic_name_match.id)
        expect(returned_ids).not_to include(topic_non_match.id)
      end
    end
  end
end
