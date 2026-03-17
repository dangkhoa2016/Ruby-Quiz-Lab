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
end
