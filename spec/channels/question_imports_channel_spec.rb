require 'rails_helper'

RSpec.describe QuestionImportsChannel, type: :channel do
  let(:admin) { create(:user, :admin) }

  before do
    stub_connection current_user: admin
  end

  it 'streams import updates for the current user' do
    subscribe

    expect(subscription).to be_confirmed
    expect(subscription).to have_stream_for(admin)
  end
end